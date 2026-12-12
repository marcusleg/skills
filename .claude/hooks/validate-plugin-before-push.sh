#!/usr/bin/env bash
# Claude Code PreToolUse hook for the Bash tool: before a `git push`, validates
# the plugin in the repository the command runs in. A passing validation prints
# nothing; a failing one blocks the push and shows the report to the agent.
#
# Reads the hook's JSON payload on stdin. Exit 2 blocks the tool call.
set -uo pipefail

payload=$(cat)
command=$(jq -r '.tool_input.command // ""' <<<"$payload") || exit 1

# `git push`, with only options such as `-C <path>` between the two words, so
# that `git stash push` and `git log --grep push` pass through.
push='(^|[^[:alnum:]_./-])git(( +-[Cc] +[^ ]+)|( +--?[[:alnum:]-]+(=[^ ]+)?))* +push( |$)'
grep -Eq "$push" <<<"$command" || exit 0

cwd=$(jq -r '.cwd // ""' <<<"$payload")
root=$(git -C "${cwd:-.}" rev-parse --show-toplevel 2>/dev/null) || root=${CLAUDE_PROJECT_DIR:-.}

if report=$(claude plugin validate --json "$root" 2>&1); then
  exit 0
fi
# One line per error; the whole report when it has none in the expected place.
errors=$(jq -r '[.manifest] + .contents | .[] | .file as $f | .errors[] | "\($f): \(.path): \(.message)"' <<<"$report" 2>/dev/null)
{
  echo "Push blocked: \`claude plugin validate\` failed for $root. Fix the errors, then push again."
  echo "${errors:-$report}"
} >&2
exit 2
