# marcusleg skills

A personal collection of [Claude Code](https://claude.com/claude-code) skills, packaged as a plugin.

These skills started out scattered across individual repositories. This repo collects them in one place, reworked to be generic enough to reuse across projects.

## Dependencies

This collection builds on [Matt Pocock's skills](https://github.com/mattpocock/skills) (`mattpocock-skills` from the `mattpocock` marketplace). The plugin declares it as a dependency, so installing this plugin installs it too.

## Requirements

The skills assume you work in herdr, with its `hc` and `herdr-app` CLIs on the `PATH`. They use `hc` to run and talk to other agents and `herdr-app` to show those agents in your window, and are not written to work without them.

They also use the GitHub CLI, `gh`, signed in to the account that owns the pull requests, and `jq`.

## Installation

```
/plugin install marcusleg-skills --marketplace marcusleg/skills
```

## Layout

- `.claude-plugin/marketplace.json`: the `marcusleg` marketplace, which lists the single plugin at the repo root.
- `.claude-plugin/plugin.json`: the `marcusleg-skills` plugin, its version and its dependency on `mattpocock-skills@mattpocock`. Installed copies update only when the version goes up.
- `skills/<name>/SKILL.md`: one directory per skill. Claude Code finds these automatically, so they don't need to be listed in the manifest.
- `.github/workflows/validate-plugin.yaml`: CI runs `claude plugin validate .` on every push.
- `.claude/settings.json` and `.claude/hooks/`: project settings for Claude Code sessions in this repo. A hook runs the same validation before a session's `git push` and blocks the push when it fails.

## Skills

- [`review-loop-and-merge`](skills/review-loop-and-merge/SKILL.md): puts the current branch's open PR through up to 3 review rounds by a reviewer agent in herdr, resolves the reviewer's nits, then merges the PR once CI is green. Run it as `/marcusleg-skills:review-loop-and-merge`. Running it is your permission to merge: it does not ask again. It expects the repository's CI to report checks on the PR.
- [`foreman`](skills/foreman/SKILL.md): dispatches each unblocked `ready-for-agent` issue to an implementer in its own worktree, at most 4 at a time across repositories. Each implementer works the issue through `review-loop-and-merge` to a merged PR; the foreman cleans up after it, runs errands (any other task you hand it for another agent) and keeps an attention list of the agents that need you. Its agents run without a pane, under the foreman in herdr's agent list; one that needs you gets a tab in the foreman's space until you're done with it. Run it from a repository's main checkout as `/loop 20m /marcusleg-skills:foreman`. The repository needs its issues on GitHub and Matt Pocock's skills set up; the ready label is your permission for the implementers to merge. Closing the foreman's tab leaves its agents running, and the next foreman adopts them. herdr's `terminal.kill` on the foreman ends the agents it started that have no tab at that moment.
