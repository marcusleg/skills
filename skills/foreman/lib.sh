# Sourced by pass.sh and watch.sh, so the two sets they both read have one
# definition each.

# ready_issues <repo-id> <ready-label>
#
# The issues an implementer may pick up: open, carrying the ready label,
# unassigned and with no open blocker. One JSON object per line, lowest number
# first: {"number": 12, "title": "...", "labels": ["..."]}
ready_issues() {
  gh issue list --repo "$1" --label "$2" --state open --limit 200 \
    --json number,title,labels,assignees,blockedBy |
    jq -c 'sort_by(.number)[]
      | select((.assignees | length) == 0)
      | select([.blockedBy.nodes[]? | select(.state == "OPEN")] | length == 0)
      | {number, title, labels: [.labels[].name]}'
}

# stopped_agents <repo-id>
#
# The repository's implementers that are not working, as `<terminal>`, `<turn>`
# and `<state>`, tab-separated, one per line:
#
# - live ones whose turn ended (done, or as OpenCode reports it, idle after the
#   first turn), that are blocked on a prompt, or that hit an error
# - finished ones whose worktree still exists: they crashed or were closed.
#   One whose worktree is gone was cleaned up.
#
# An implementer stops to ask the user, or because its PR has merged.
stopped_agents() {
  local terminals address turn state cwd
  terminals=$(hc ls --all --json --label foreman.role=implementer --label "foreman.repo=$1" |
    jq -r '.terminals[]
      | select(.state == "finished"
          or (.state == "live" and (.status == "done" or .status == "blocked" or .status == "error"
                                    or (.status == "idle" and .turn > 0))))
      | [.address, .turn, .state, .cwd] | @tsv') || return 1
  while IFS=$'\t' read -r address turn state cwd; do
    [[ -n $address ]] || continue
    if [[ $state == finished && ! -d $cwd ]]; then continue; fi
    printf '%s\t%s\t%s\n' "$address" "$turn" "$state"
  done <<<"$terminals"
}
