# marcusleg skills

Opinionated [Claude Code](https://claude.com/claude-code) skills for anyone who works with [Matt Pocock's skills](https://github.com/mattpocock/skills). His skills take an issue from idea to a ticket that is ready for an agent; these pick up from there: a foreman hands ready issues to agents that work in parallel, and each pull request goes through review by another agent before it merges.

They follow one way of working: issues and pull requests on GitHub, Matt Pocock's triage labels deciding what an agent may pick up, and agents running in herdr. Any repository set up that way can use them.

## Dependencies

The plugin declares Matt Pocock's skills (`mattpocock-skills` from the `mattpocock` marketplace) as a dependency, so installing it installs them too.

## Requirements

The skills assume you work in herdr, with its `hc` and `herdr-app` CLIs on the `PATH`. They use `hc` to run and talk to other agents and `herdr-app` to show those agents in your window, and are not written to work without them.

They also use the GitHub CLI, `gh`, signed in to the account that owns the pull requests, and `jq`.

Each repository you use them in needs Matt Pocock's skills set up: run `/mattpocock-skills:setup-matt-pocock-skills` once, with GitHub as the issue tracker. It writes the `docs/agents/` files that tell the skills where issues live and which labels mean what.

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
