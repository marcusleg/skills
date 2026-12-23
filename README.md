# marcusleg skills

Opinionated agent skills for automated agentic workflows, built on [Matt Pocock's skills](https://github.com/mattpocock/skills): agents pick up ready issues, review each other's pull requests and merge them.

`foreman`, `review-loop-and-merge` and `review-and-merge-major-updates` follow one way of working: issues and pull requests on GitHub, Matt Pocock's triage labels deciding what an agent may pick up, and agents running in herdr. `review-loop-and-merge` and `review-and-merge-major-updates` start those agents in the harness you run the skill in: [Claude Code](https://claude.com/claude-code), [OpenCode](https://opencode.ai) or [Pi](https://pi.dev). `foreman` runs in OpenCode only. Any repository set up that way can use them. `setup-agents-md` and `declaude` work in any repository, for any agent.

## Installation

Install the skills with the `skills` CLI. The Claude Code plugin is deprecated.

### With the `skills` CLI, for any agent

```sh
npx skills@latest add mattpocock/skills -a <agent>
npx skills@latest add marcusleg/skills -a <agent>
```

`<agent>` is `claude-code`, `opencode`, `codex`, `cursor` or another agent the [`skills`](https://github.com/vercel-labs/skills) CLI knows; leave `-a` out to choose from a list. The skills are copied into the project you run this in, or with `-g` into your home directory for every project, and run as `/<name>`. The first line installs Matt Pocock's skills, which `foreman` and `review-loop-and-merge` build on. Install those two together: a foreman's implementers read `review-loop-and-merge` from the directory beside `foreman`.

To update, run `npx skills@latest update`, and `add` again to pick up new skills.

### As a Claude Code plugin (deprecated)

The plugin is deprecated in favor of the `skills` CLI, which installs the same skills for every agent. It still installs and updates, but new installations should use the CLI.

To move off it, uninstall the plugin at each scope you installed it at, then install with the `skills` CLI as above. With both, Claude Code has every skill twice.

```sh
claude plugin uninstall marcusleg-skills@marcusleg --scope <scope> --prune
```

`--prune` also removes Matt Pocock's plugin where nothing else needs it: the `skills` CLI installs his skills too. In a repository that enables the plugin in `.claude/settings.json`, the [`declaude`](skills/declaude/SKILL.md) skill makes the whole move.

To install the plugin all the same:

```
/plugin install marcusleg-skills --marketplace marcusleg/skills
```

The skills run as `/marcusleg-skills:<name>`. The plugin declares Matt Pocock's skills (`mattpocock-skills` from the `mattpocock` marketplace) as a dependency, so installing it installs them too.

Updating the plugin takes a detour for now. Claude Code can't refresh this marketplace yet: this repository uses git's SHA-256 object format, and `claude plugin marketplace update marcusleg` fails with "GitHub didn't say whether this is still the same repository" ([anthropics/claude-code#117873](https://github.com/anthropics/claude-code/issues/117873), tracked in [#6](https://github.com/marcusleg/skills/issues/6)). Until that is fixed, bring Claude Code's copy of the marketplace up to date by hand, then update as usual:

```sh
m=~/.claude/plugins/marketplaces/marcusleg
git -C "$m" fetch --depth=1 origin main
git -C "$m" reset --hard origin/main
claude plugin update marcusleg-skills@marcusleg --scope <scope>
```

Run the last command in each project that installs the plugin, with the scope it was installed at, then restart Claude Code there.

## Requirements

- herdr, with its `hc` and `herdr-app` CLIs on the `PATH`. The skills use `hc` to run and talk to other agents and `herdr-app` to show those agents in your window.
- The GitHub CLI, `gh`, signed in to the account that owns the pull requests (for a bot's pull requests, one that can merge them), and `jq`.
- Claude Code, OpenCode or Pi as the harness you run the skills in. They start their agents in the same one, and stop with an error in any other. `foreman` needs OpenCode: it starts its implementers there, and stops with an error in any other harness.
- Matt Pocock's skills set up in each repository: run his `setup-matt-pocock-skills` skill once, with GitHub as the issue tracker. It writes the `docs/agents/` files that tell the skills where issues live and which labels mean what.

## Layout

- `.claude-plugin/marketplace.json`: the `marcusleg` marketplace, which lists the single plugin at the repo root. The plugin is deprecated: both manifests say so in their descriptions.
- `.claude-plugin/plugin.json`: the `marcusleg-skills` plugin, its version and its dependency on `mattpocock-skills@mattpocock`. Installed copies of the plugin update only when the version goes up.
- `skills/<name>/SKILL.md`: one directory per skill. Claude Code and the `skills` CLI both find these on their own, so they don't need to be listed in a manifest.
- `skills/<name>/agent-command.sh`: prints the command that starts an agent in the harness a session runs in. A harness the skills should learn goes in here. `review-loop-and-merge` and `review-and-merge-major-updates` each ship their own copy, since a skill is installed as a directory of its own. Edit one and copy it over the other. The foreman has none: its `pass.sh` starts the implementers, in OpenCode.
- `.github/workflows/validate-plugin.yaml`: on every push, CI runs `claude plugin validate .`, compares the copies of `agent-command.sh` and installs every skill with the `skills` CLI.
- `.claude/settings.json` and `.claude/hooks/`: project settings for Claude Code sessions in this repo. A hook runs the same validation before a session's `git push` and blocks the push when it fails.

## Skills

Each skill runs as `/<name>`, or as `/marcusleg-skills:<name>` from the deprecated plugin.

- [`review-loop-and-merge`](skills/review-loop-and-merge/SKILL.md): puts the current branch's open PR through up to 3 review rounds by a reviewer agent in herdr, resolves the reviewer's nits, then merges the PR once CI is green. Running it is your permission to merge: it does not ask again. It expects the repository's CI to report checks on the PR.
- [`foreman`](skills/foreman/SKILL.md): dispatches each unblocked `ready-for-agent` issue to an implementer in its own worktree, at most 4 at a time across repositories. Each implementer works the issue through `review-loop-and-merge` to a merged PR; the foreman cleans up after it and keeps an attention list of the implementers that need you. They run without a pane, under the foreman in herdr's agent list; one that needs you gets a tab in the foreman's space until you're done with it. It runs in OpenCode only: start it once from a repository's main checkout with `/foreman`. A watcher then wakes it when an issue becomes ready or an implementer stops, and every 20 minutes without either. The repository needs its issues on GitHub and Matt Pocock's skills set up; the ready label is your permission for the implementers to merge. Closing the foreman's tab leaves its implementers running, and the next foreman you start in the repository looks after them. herdr's `terminal.kill` on the foreman ends the implementers it started that have no tab at that moment.
- [`review-and-merge-major-updates`](skills/review-and-merge-major-updates/SKILL.md): gives each open major-version PR from Renovate or Dependabot its own agent, worktree and herdr space. The agent runs on Opus where your harness has it. It reads the upstream release notes, checks every breaking change against your repository, merges the PR when it is risk-free, and otherwise reports to you what it needs. Give it PR numbers to review only those. Running it is your permission for those merges. How to verify, deploy and inspect your project comes from the repository's `AGENTS.md` or `CLAUDE.md`. It recognizes the bots by their default branch prefixes, `renovate/` and `dependabot/`, on PRs from the repository itself, not from forks. It does not need Matt Pocock's skills set up in the repository.
- [`setup-agents-md`](skills/setup-agents-md/SKILL.md): checks a repository's `AGENTS.md` for three rules and adds or corrects what is missing, from the sections the skill ships: which CLI agents use on the git remote (`gh`, `glab`, `tea`, `fj` or another) for pull requests and CI status, that agents may open pull requests but merge only with explicit approval, with the repository's merge method and the command that merges that way and deletes the merged branch, and that code comments describe the code and leave history to commits and pull requests. It reads the merge method from the forge's settings and the default branch's history, and asks you where they don't settle it. It leaves no `CLAUDE.md` behind: one is renamed to `AGENTS.md`, or deleted where it only points to the `AGENTS.md` beside it. It creates `AGENTS.md` where there is neither file, and leaves its edits uncommitted for you to read. It works on any forge and needs neither herdr nor Matt Pocock's skills.
- [`declaude`](skills/declaude/SKILL.md): moves a repository from the formats only Claude Code reads to the ones agents of every vendor read. A `CLAUDE.md` is renamed to `AGENTS.md`, merged into the `AGENTS.md` beside it, or deleted where it only points to it. A plugin that ships only skills and is enabled in `.claude/settings.json` is replaced by the same skills installed with the `skills` CLI, in `.agents/skills/` and linked from `.claude/skills/`; a plugin that also ships hooks, commands, agents or servers stays. Then it reads `AGENTS.md` and the repository's skills for Claude-only instructions, such as `${CLAUDE_SKILL_DIR}`, `$ARGUMENTS`, a skill by its plugin name or a tool by Claude Code's name for it, and reports each with a vendor-neutral alternative, without editing them. It leaves its edits uncommitted for you to read. It needs `npx` for the plugins, and neither herdr nor Matt Pocock's skills.
