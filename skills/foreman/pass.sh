#!/usr/bin/env bash
# One pass of the foreman: keeps its watcher running, cleans up merged issues,
# dispatches ready issues into the free slots and prints the report.
#
# Usage: pass.sh [ready-label]
#   ready-label  the label that marks an issue as ready for an agent
#                (default: ready-for-agent)
#
# Run from the repository's main checkout, in the foreman's OpenCode session.
#
# A step whose target is already gone counts as done. A step that fails is
# tried once more, unless a second try could start a second agent. One that
# still fails goes into the report's notes: what it created stays in place,
# the rest of that issue's steps are skipped, and the pass goes on with the
# next issue.
#
# After the report comes one line of JSON per stopped agent of this
# repository, for the attention list (ATTENTION.md):
#   {"terminal": "t17k", "title": "#196 ...", "turn": 3, "state": "live",
#    "listed": false, "need": ""}
set -uo pipefail

slots=4

skill_dir=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib.sh
. "$skill_dir/lib.sh"

ready_label=${1:-ready-for-agent}

closed=()
dispatched=()
queued=()
notes=()
waiting=()
running=

err=$(mktemp)
trap 'rm -f "$err"' EXIT

# try <what> <step> <command...>
# Runs the command, once more when it fails, and leaves its output in $out.
# A second failure adds a note with the first error.
try() {
  local what=$1 step=$2 message
  shift 2
  out=$("$@" 2>"$err") && return
  message=$(grep -v '^$' "$err" | tail -n 1)
  out=$("$@" 2>"$err") && return
  notes+=("failed: $what · $step · ${message:-no error message}")
  return 1
}

# once <what> <step> <command...>
# The same without the second try, for a command that may have taken effect
# although it failed.
once() {
  local what=$1 step=$2 message
  shift 2
  out=$("$@" 2>"$err") && return
  message=$(grep -v '^$' "$err" | tail -n 1)
  notes+=("failed: $what · $step · ${message:-no error message}")
  return 1
}

report() {
  local need=${#waiting[@]} line
  echo "🕒 $(date +%H:%M) · ✅ ${#closed[@]} closed · 🚀 ${#dispatched[@]} dispatched · ⚙️ $(wc -w <<<"$running") running · ⏳ ${#queued[@]} queued · 🙋 $need need you"

  # A pass that changed nothing reports the summary line alone.
  if ((${#closed[@]} + ${#dispatched[@]} + ${#notes[@]} > 0)); then
    if ((${#closed[@]} > 0)); then
      printf '\n✅ Closed\n'
      printf -- '- %s\n' "${closed[@]}"
    fi
    if ((${#dispatched[@]} > 0)); then
      printf '\n🚀 Dispatched\n'
      printf -- '- %s\n' "${dispatched[@]}"
    fi
    if [[ -n $running ]]; then
      printf '\n⚙️ Running\n- %s\n' "$(sed 's/ / · /g; s/=/ /g' <<<"$running")"
    fi
    if ((${#queued[@]} > 0)); then
      line=$(printf ' · %s' "${queued[@]}")
      printf '\n⏳ Queued for a slot\n- %s\n' "${line:3}"
    fi
    if ((${#notes[@]} > 0)); then
      printf '\n⚠️ Notes\n'
      printf -- '- %s\n' "${notes[@]}"
    fi
  fi

  if ((need > 0)); then
    printf '\nStopped agents, for the attention list:\n'
    printf '%s\n' "${waiting[@]}"
  fi
}

# Ends the pass early, when nothing after the failed step can be trusted.
give_up() {
  report
  exit 1
}

# --- Setup

if [[ -z ${HC_TERMINAL_ID:-} || -z ${OPENCODE_SESSION_ID:-} ]]; then
  echo "pass.sh: run this in an OpenCode session inside herdr: the foreman starts its implementers in OpenCode" >&2
  exit 2
fi
if [[ $(git rev-parse --path-format=absolute --git-dir) != $(git rev-parse --path-format=absolute --git-common-dir) ]]; then
  echo "pass.sh: run this from the repository's main checkout, not from a worktree" >&2
  exit 2
fi

try setup 'read the repository' gh repo view --json nameWithOwner,defaultBranchRef || give_up
repo_id=$(jq -r .nameWithOwner <<<"$out")
default=$(jq -r .defaultBranchRef.name <<<"$out")
# Pruning drops the branches GitHub has deleted, such as a merged PR's, so
# they do not count as work in progress.
try setup 'fetch' git fetch --prune origin || give_up
repo=$(basename "$(git rev-parse --show-toplevel)")
worktrees=$HOME/.herdr/worktrees/$repo

# --- The watcher: one per foreman, running the scripts as they are now

keep_watcher() {
  local script address live=
  script=$(cat "$skill_dir/watch.sh" "$skill_dir/lib.sh" | git hash-object --stdin)
  try watcher 'list' hc ls --json --label foreman.role=watcher --label "foreman.address=$HC_TERMINAL_ID" || return
  for address in $(jq -r '.terminals[].address' <<<"$out"); do
    if [[ -z $live && $(hc get "$address" --json | jq -r '.labels["foreman.script"]') == "$script" ]]; then
      live=$address
    else
      hc kill "$address" >/dev/null 2>&1 && hc rm "$address" >/dev/null 2>&1
    fi
  done
  [[ -z $live ]] || return 0
  once watcher 'start' hc run --bg --json --no-notify \
    --label foreman.role=watcher --label "foreman.repo=$repo_id" \
    --label "foreman.address=$HC_TERMINAL_ID" --label "foreman.script=$script" \
    "$skill_dir/watch.sh" "$HC_TERMINAL_ID" "$repo_id" "$ready_label"
}
keep_watcher

# --- Clean up merged issues

declare -A terminals=() merged=()

# The issues in flight: those with a live implementer and those with a
# worktree. $terminals also holds an issue's finished terminals, to remove.
in_flight=$(git worktree list --porcelain | sed -n "s|^worktree $worktrees/issue-\([0-9][0-9]*\)$|\1|p")
if try setup 'list the implementers' hc ls --all --json --label foreman.role=implementer --label "foreman.repo=$repo_id"; then
  while IFS=$'\t' read -r -u 3 address state; do
    [[ -n $address ]] || continue
    n=$(hc get "$address" --json | jq -r '.labels["foreman.issue"] // empty')
    [[ -n $n ]] || continue
    terminals[$n]+="$address "
    [[ $state != live ]] || in_flight+=$'\n'$n
  done 3< <(jq -r '.terminals[] | [.address, .state] | @tsv' <<<"$out")
fi
in_flight=$(grep . <<<"$in_flight" | sort -un)

# clean_up <n> <pr>
clean_up() {
  local n=$1 pr=$2 address
  for address in ${terminals[$n]:-}; do
    if [[ $(hc get "$address" --json | jq -r .state) == live ]]; then
      # Ending the implementer first stops it before git touches its worktree.
      try "#$n" 'end the implementer' hc kill "$address" || return
    fi
    try "#$n" 'remove the terminal' hc rm "$address" || return
  done
  if [[ -e $worktrees/issue-$n ]]; then
    try "#$n" 'remove the worktree' git worktree remove --force "$worktrees/issue-$n" || return
  fi
  if git show-ref --verify --quiet "refs/heads/issue-$n"; then
    try "#$n" 'delete the branch' git branch -D "issue-$n" || return
  fi
  if git ls-remote --exit-code --heads origin "issue-$n" >/dev/null 2>&1; then
    try "#$n" 'delete the remote branch' git push origin --delete "issue-$n" || return
  fi
  closed+=("#$n → PR #$pr merged")
}

for n in $in_flight; do
  try "#$n" 'read its PRs' gh pr list --repo "$repo_id" --state all --head "issue-$n" \
    --json number,state,isCrossRepository || continue
  prs=$(jq -c 'map(select(.isCrossRepository | not))' <<<"$out")
  pr=$(jq -r '[.[] | select(.state == "MERGED")][0].number // empty' <<<"$prs")
  if [[ -n $pr ]]; then
    merged[$n]=$pr
    clean_up "$n" "$pr"
  elif pr=$(jq -r 'if any(.state == "OPEN") then empty else .[0].number // empty end' <<<"$prs") && [[ -n $pr ]]; then
    notes+=("left for you: #$n · PR #$pr was closed without merging")
  elif [[ $(gh issue view "$n" --repo "$repo_id" --json state --jq .state 2>/dev/null) == CLOSED ]]; then
    notes+=("left for you: #$n · the issue was closed without a merged PR")
  fi
done

# --- Count the free slots, across all repositories

free=0
if try setup 'count the implementers' hc ls --json --label foreman.role=implementer; then
  free=$((slots - $(jq '.terminals | length' <<<"$out")))
  ((free > 0)) || free=0
fi

# --- Find the candidates

# The session's own model, and the models of its provider: read once, for the
# first implementer.
own=
models=

# start_implementer <n> <title> <model> <worktree>
# Starts an OpenCode session on the issue and sets $started to the model it
# runs on.
start_implementer() {
  local n=$1 title=$2 model=$3 dir=$4 ref session name named terminal
  if [[ -z $own ]]; then
    try "#$n" 'read this session' opencode api get "/api/session/$OPENCODE_SESSION_ID" || return
    own=$(jq -ce '.data.model' <<<"$out") || { notes+=("failed: #$n · read this session · it names no model"); return 1; }
    try "#$n" 'list the models' opencode api get /api/model || return
    models=$out
  fi

  # Of this session's provider: the model with that id, else the newest of
  # that family, with its `high` variant where it has one.
  ref=$(jq -c --arg name "$model" --argjson own "$own" '
    [.data[]
      | select(.providerID == $own.providerID and .enabled)
      | select(.id == $name or ((.family // "") | . == $name or endswith("-" + $name)))]
    | sort_by(.id == $name, .time.released, -(.id | length)) | last
    | if . == null then empty
      else {providerID, id}
        + (if any(.variants[]?; .id == "high") then {variant: "high"} else {} end)
      end' <<<"$models")
  started=$model
  if [[ -z $ref ]]; then
    # The provider has no model of that name: the session's own does the work.
    ref=$own
    started=$(jq -r .id <<<"$own")
  fi

  # OpenCode's interface takes no model: the session is created with one, in
  # the worktree, and the command opens that session.
  once "#$n" 'create its session' opencode api post /api/session \
    --data "$(jq -n --arg dir "$dir" --argjson model "$ref" '{location: {directory: $dir}, model: $model}')" || return
  session=$(jq -er '.data.id' <<<"$out") || { notes+=("failed: #$n · create its session · OpenCode returned no session"); return 1; }

  # What herdr's agent list shows. Names are unique among live terminals.
  name=$(tr '[:upper:]' '[:lower:]' <<<"issue-$n-$repo" | sed 's/[^a-z0-9_-]/-/g' | cut -c 1-32)
  named=(--name "$name")
  if hc get "$name" --json 2>/dev/null | jq -e '.state == "live"' >/dev/null; then named=(); fi

  # --outlive-parent keeps it running when the foreman's session ends: the
  # next foreman of this repository finds it by its labels.
  once "#$n" 'start the implementer' hc run --bg --json --no-notify --outlive-parent --cwd "$dir" "${named[@]}" \
    --label foreman.role=implementer --label "foreman.repo=$repo_id" \
    --label "foreman.issue=$n" --label "foreman.title=#$n $title" \
    opencode --auto --session "$session" || return
  terminal=$(jq -r .address <<<"$out")

  # OpenCode starts on no task: it gets one once it is ready for input.
  once "#$n" "give $terminal its task" hc wait "$terminal" || return
  once "#$n" "give $terminal its task" hc send "$terminal" \
    "Work on GitHub issue #$n. Follow $skill_dir/WORKER.md." || return
}

# dispatch <n> <title> <model>
dispatch() {
  local n=$1 title=$2 model=$3 dir=$worktrees/issue-$1
  try "#$n" 'add the worktree' git worktree add "$dir" -b "issue-$n" "origin/$default" || return
  start_implementer "$n" "$title" "$model" "$dir" || return
  # The assignee keeps later passes from picking the issue up again.
  try "#$n" 'claim the issue' gh issue edit "$n" --repo "$repo_id" --add-assignee @me || return
  dispatched+=("#$n $title · $started")
}

if try setup 'list the ready issues' ready_issues "$repo_id" "$ready_label" && issues=$out &&
  try setup 'list the open PRs' gh pr list --repo "$repo_id" --state open --limit 200 \
    --json number,headRefName,closingIssuesReferences; then
  open_prs=$out
  while IFS= read -r -u 3 issue; do
    [[ -n $issue ]] || continue
    n=$(jq -r .number <<<"$issue")
    title=$(jq -r .title <<<"$issue")
    model=$(jq -r '.labels | if index("model:fable") then "fable" elif index("model:sonnet") then "sonnet" else "opus" end' <<<"$issue")

    # A candidate has no work in progress: no open PR, no branch, no worktree.
    pr=$(jq -r --argjson n "$n" '[.[] | select(.headRefName == "issue-\($n)"
      or any(.closingIssuesReferences[]?; .number == $n))][0].number // empty' <<<"$open_prs")
    if [[ -n $pr ]]; then
      notes+=("skipped: #$n · open PR #$pr")
    elif git show-ref --verify --quiet "refs/heads/issue-$n" ||
      git show-ref --verify --quiet "refs/remotes/origin/issue-$n"; then
      notes+=("skipped: #$n · branch issue-$n")
    elif [[ -e $worktrees/issue-$n ]]; then
      notes+=("skipped: #$n · worktree")
    elif ((free > 0)); then
      free=$((free - 1))
      dispatch "$n" "$title" "$model"
    else
      queued+=("#$n")
    fi
  done 3<<<"$issues"
fi

# --- What the report and the attention list need

# This repository's live implementers, as `#<n>=<terminal>` words.
if try setup 'list the running implementers' hc ls --json --label foreman.role=implementer --label "foreman.repo=$repo_id"; then
  for address in $(jq -r '.terminals[].address' <<<"$out"); do
    n=$(hc get "$address" --json | jq -r '.labels["foreman.issue"] // empty')
    running+="${running:+ }#$n=$address"
  done
fi

# The stopped agents, without those whose PR has merged and those the user
# dismissed at their current turn.
if try setup 'list the stopped agents' stopped_agents "$repo_id"; then
  while IFS=$'\t' read -r -u 3 address turn state; do
    [[ -n $address ]] || continue
    agent=$(hc get "$address" --json | jq -c --arg turn "$turn" --arg state "$state" '.labels as $l | {
      terminal: .address, title: ($l["foreman.title"] // .address), turn: ($turn | tonumber), state: $state,
      listed: ($l["foreman.listed"] == $turn), need: ($l["foreman.need"] // ""),
      issue: ($l["foreman.issue"] // ""), dismissed: ($l["foreman.dismissed"] == $turn)}') || continue
    [[ $(jq -r .dismissed <<<"$agent") == false ]] || continue
    n=$(jq -r .issue <<<"$agent")
    if [[ -n $n && -n ${merged[$n]:-} ]]; then continue; fi
    waiting+=("$(jq -c 'del(.issue, .dismissed)' <<<"$agent")")
  done 3<<<"$out"
fi

report
