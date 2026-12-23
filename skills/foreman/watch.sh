#!/usr/bin/env bash
# Wakes the foreman when there is something for a pass to do.
#
# Usage: watch.sh <foreman-terminal> <repo-id> <ready-label> [interval-seconds]
#
# Every interval it checks two sets, which lib.sh defines:
#
# - Ready issues: open issues carrying the ready label that are unassigned and
#   have no open blocker.
# - Stopped agents: the repository's implementers whose turn ended, that are
#   blocked or in error, or that exited while their worktree still exists.
#
# When an issue joins the first set, or an agent joins the second or stops
# again on a later turn, it sends the foreman one line, such as
# `wake: ready #12 #14, stopped t17k`. After 20 minutes without one it sends
# `wake: 20 minutes without news`, so a pass also catches what no check saw.
#
# Members of either set at startup are not announced: the pass that starts the
# watcher handles them. The watcher ends when the foreman's terminal ends, and
# when the foreman's session has ended in a terminal that lives on.
set -uo pipefail

[[ $# -ge 3 ]] || { echo "usage: watch.sh <foreman-terminal> <repo-id> <ready-label> [interval-seconds]" >&2; exit 2; }
foreman=$1
repo_id=$2
ready_label=$3
interval=${4:-60}
quiet=1200

# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

ready() {
  ready_issues "$repo_id" "$ready_label" | jq -r '"#\(.number)"' | sort
}

# One line per stopped agent, `<terminal>:<turn>`, so the same agent stopping
# again on a later turn counts as new.
stopped() {
  stopped_agents "$repo_id" | cut -f1,2 | tr '\t' ':' | sort
}

# Prints the lines of $2 that are not in $1.
added() {
  comm -13 <(echo "$1") <(echo "$2") | sed '/^$/d'
}

until seen=$(ready); do sleep "$interval"; done
until agents=$(stopped); do sleep "$interval"; done
last=$SECONDS

while sleep "$interval"; do
  # A terminal that reports no status runs no agent: the message would be
  # typed into a shell.
  if terminal=$(hc get "$foreman" --json 2>/dev/null); then
    jq -e '.state == "live" and .status != null' <<<"$terminal" >/dev/null || exit 0
  fi

  # A failed check (network, rate limit) keeps the last state and tries again.
  next_seen=$seen
  next_agents=$agents
  news=()
  if current=$(ready); then
    next_seen=$current
    new=$(added "$seen" "$current")
    [[ -z $new ]] || news+=("ready ${new//$'\n'/ }")
  fi
  if current=$(stopped); then
    next_agents=$current
    new=$(added "$agents" "$current" | cut -d: -f1 | sort -u)
    [[ -z $new ]] || news+=("stopped ${new//$'\n'/ }")
  fi
  if [[ ${#news[@]} -eq 0 ]] && ((SECONDS - last >= quiet)); then
    news=("$((quiet / 60)) minutes without news")
  fi
  [[ ${#news[@]} -gt 0 ]] || { seen=$next_seen; agents=$next_agents; continue; }

  message=$(printf ', %s' "${news[@]}")
  # A message that did not arrive is sent again after the next check.
  if hc send "$foreman" "wake: ${message:2}" >/dev/null; then
    seen=$next_seen
    agents=$next_agents
    last=$SECONDS
  fi
done
