# marcusleg skills

Opinionated [Claude Code](https://claude.com/claude-code) skills for automated agentic workflows, built on [Matt Pocock's skills](https://github.com/mattpocock/skills): agents pick up ready issues, review each other's pull requests and merge them.

Apart from `setup-agents-md`, they follow one way of working: issues and pull requests on GitHub, Matt Pocock's triage labels deciding what an agent may pick up, and agents running in herdr. Any repository set up that way can use them.

## Dependencies

The plugin declares Matt Pocock's skills (`mattpocock-skills` from the `mattpocock` marketplace) as a dependency, so installing it installs them too.

## Requirements

Every skill but `setup-agents-md` assumes you work in herdr, with its `hc` and `herdr-app` CLIs on the `PATH`. They use `hc` to run and talk to other agents and `herdr-app` to show those agents in your window, and are not written to work without them.

They also use the GitHub CLI, `gh`, signed in to the account that owns the pull requests (for a bot's pull requests, one that can merge them), and `jq`.

Each repository you use `review-loop-and-merge` or `foreman` in needs Matt Pocock's skills set up: run `/mattpocock-skills:setup-matt-pocock-skills` once, with GitHub as the issue tracker. It writes the `docs/agents/` files that tell the skills where issues live and which labels mean what.

## Installation

```
/plugin install marcusleg-skills --marketplace marcusleg/skills
```

## Updating

Claude Code can't refresh this marketplace yet: this repository uses git's SHA-256 object format, and `claude plugin marketplace update marcusleg` fails with "GitHub didn't say whether this is still the same repository" ([anthropics/claude-code#117873](https://github.com/anthropics/claude-code/issues/117873), tracked in [#6](https://github.com/marcusleg/skills/issues/6)). Until that is fixed, bring Claude Code's copy of the marketplace up to date by hand, then update as usual:

```sh
m=~/.claude/plugins/marketplaces/marcusleg
git -C "$m" fetch --depth=1 origin main
git -C "$m" reset --hard origin/main
claude plugin update marcusleg-skills@marcusleg --scope <scope>
```

Run the last command in each project that installs the plugin, with the scope it was installed at, then restart Claude Code there.

## Layout

- `.claude-plugin/marketplace.json`: the `marcusleg` marketplace, which lists the single plugin at the repo root.
- `.claude-plugin/plugin.json`: the `marcusleg-skills` plugin, its version and its dependency on `mattpocock-skills@mattpocock`. Installed copies update only when the version goes up.
- `skills/<name>/SKILL.md`: one directory per skill. Claude Code finds these automatically, so they don't need to be listed in the manifest.
- `.github/workflows/validate-plugin.yaml`: CI runs `claude plugin validate .` on every push.
- `.claude/settings.json` and `.claude/hooks/`: project settings for Claude Code sessions in this repo. A hook runs the same validation before a session's `git push` and blocks the push when it fails.

## Skills

- [`review-loop-and-merge`](skills/review-loop-and-merge/SKILL.md): puts the current branch's open PR through up to 3 review rounds by a reviewer agent in herdr, resolves the reviewer's nits, then merges the PR once CI is green. Run it as `/marcusleg-skills:review-loop-and-merge`. Running it is your permission to merge: it does not ask again. It expects the repository's CI to report checks on the PR.
- [`foreman`](skills/foreman/SKILL.md): dispatches each unblocked `ready-for-agent` issue to an implementer in its own worktree, at most 4 at a time across repositories. Each implementer works the issue through `review-loop-and-merge` to a merged PR; the foreman cleans up after it, runs errands (any other task you hand it for another agent) and keeps an attention list of the agents that need you. Its agents run without a pane, under the foreman in herdr's agent list; one that needs you gets a tab in the foreman's space until you're done with it. Run it from a repository's main checkout as `/loop 20m /marcusleg-skills:foreman`. The repository needs its issues on GitHub and Matt Pocock's skills set up; the ready label is your permission for the implementers to merge. Closing the foreman's tab leaves its agents running, and the next foreman adopts them. herdr's `terminal.kill` on the foreman ends the agents it started that have no tab at that moment.
- [`review-and-merge-major-updates`](skills/review-and-merge-major-updates/SKILL.md): gives each open major-version PR from Renovate or Dependabot its own Opus agent, worktree and herdr space. The agent reads the upstream release notes, checks every breaking change against your repository, merges the PR when it is risk-free, and otherwise reports to you what it needs. Run it as `/marcusleg-skills:review-and-merge-major-updates`, with PR numbers to review only those. Running it is your permission for those merges. How to verify, deploy and inspect your project comes from the repository's `AGENTS.md` or `CLAUDE.md`. It recognizes the bots by their default branch prefixes, `renovate/` and `dependabot/`, on PRs from the repository itself, not from forks. It does not need Matt Pocock's skills set up in the repository.
- [`setup-agents-md`](skills/setup-agents-md/SKILL.md): checks a repository's `AGENTS.md` for three rules and adds or corrects what is missing, from the sections the skill ships: which CLI agents use on the git remote (`gh`, `glab`, `tea`, `fj` or another) for pull requests and CI status, that agents may open pull requests but merge only with explicit approval, with the repository's merge method and the command that merges that way and deletes the merged branch, and that code comments describe the code and leave history to commits and pull requests. It reads the merge method from the forge's settings and the default branch's history, and asks you where they don't settle it. It leaves no `CLAUDE.md` behind: one is renamed to `AGENTS.md`, or deleted where it only points to the `AGENTS.md` beside it. It creates `AGENTS.md` where there is neither file, and leaves its edits uncommitted for you to read. Run it as `/marcusleg-skills:setup-agents-md`. It works on any forge and needs neither herdr nor Matt Pocock's skills.
- [`declaude`](skills/declaude/SKILL.md): moves a repository from the formats only Claude Code reads to the ones agents of every vendor read. A `CLAUDE.md` is renamed to `AGENTS.md`, merged into the `AGENTS.md` beside it, or deleted where it only points to it. A plugin that ships only skills and is enabled in `.claude/settings.json` is replaced by the same skills installed with the `skills` CLI, in `.agents/skills/` and linked from `.claude/skills/`; a plugin that also ships hooks, commands, agents or servers stays. Then it reads `AGENTS.md` and the repository's skills for Claude-only instructions, such as `${CLAUDE_SKILL_DIR}`, `$ARGUMENTS`, a skill by its plugin name or a tool by Claude Code's name for it, and reports each with a vendor-neutral alternative, without editing them. It leaves its edits uncommitted for you to read. It needs `npx` for the plugins, and neither herdr nor Matt Pocock's skills.
