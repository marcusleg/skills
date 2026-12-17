# The forge comes from the issue-tracker doc, with one command file per forge

The skills support GitHub, GitLab and Forgejo/Gitea. They learn which forge a repository uses from the heading of `docs/agents/issue-tracker.md` (`# Issue tracker: GitHub`, `GitLab` or `Forgejo`), which Matt Pocock's setup already writes, and stop when the file or a known heading is missing. Each skill keeps the exact commands for each forge in its own file per forge, and an agent reads only the one for its repository's forge, because `glab` and `tea` lack several `gh` operations and each gap needs its own fallback.

## Considered Options

- **A setup skill of our own** writing a forge file: predictable, but a second setup step that overlaps with the one every repository already runs.
- **Detecting the forge from `git remote get-url origin`**: easy for github.com and gitlab.com, but a self-hosted Forgejo or GitLab host can't be told apart without guessing.
- **Deferring to the repository's `AGENTS.md`/`CLAUDE.md` for commands**: those rarely say how to merge or wait for CI, so agents would improvise, which is what this decision exists to stop.
