# Sections

The text each rule of [`setup-agents-md`](SKILL.md) is written from. A new `AGENTS.md` is the heading `# AGENTS.md` and the three sections in this order.

## Git remote

One section per CLI. Each names the forge, the CLI, the commands that open and show a pull request, and the commands that show CI status.

`gh`:

```markdown
## Git remote

The remote is on GitHub. Use the `gh` CLI for everything on it: pull requests (`gh pr create`, `gh pr view`), CI status (`gh pr checks`, `gh run view <run> --log-failed`), issues and releases.
```

`glab`:

```markdown
## Git remote

The remote is on GitLab, where a pull request is a merge request. Use the `glab` CLI for everything on it: merge requests (`glab mr create`, `glab mr view`), CI status (`glab ci status`, `glab ci trace <job>`), issues and releases.
```

`tea`, with `Forgejo` for `Gitea` where the remote is on Forgejo:

```markdown
## Git remote

The remote is on Gitea. Use the `tea` CLI for everything on it: pull requests (`tea pulls create`, `tea pulls <number>`), CI status (`tea pulls --fields index,title,state,ci`), issues and releases.
```

`fj`:

```markdown
## Git remote

The remote is on Forgejo. Use the `fj` CLI for everything on it: pull requests (`fj pr create`, `fj pr view`), CI status (`fj pr status`, `fj actions tasks`), issues and releases.
```

For any other CLI, write the section in the same shape, with the commands its `--help` gives for a pull request and for CI status.

## Pull requests

```markdown
## Pull requests

You may open a pull request for your own changes. Merge a pull request only with explicit approval, from the human user or from an agent in charge of orchestrating the work.
```

## Code comments

```markdown
## Code comments

Comments describe the code as it is: what it does when that isn't obvious, and why. They don't record history: what was removed, replaced, restored or fixed, or which bug or review led to a change. That belongs in the commit message and the PR description.
```
