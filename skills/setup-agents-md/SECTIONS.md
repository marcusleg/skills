# Sections

The text each rule of [`setup-agents-md`](SKILL.md) is written from. A new `AGENTS.md` is the heading `# AGENTS.md` and the three sections in this order.

## Git remote

```markdown
## Git remote

The remote is on <forge>. Use the `<cli>` CLI for everything on it: pull requests (`<open one>`, `<show one>`), CI status (`<show it>`), issues and releases.
```

- `<forge>` and `<cli>` are the ones step 2 found.
- Each command comes from `<cli> --help`, so it exists in the installed version: the ones that open a pull request, show one, and show the CI status of a branch or pull request. Two commands for CI status are fine where one shows the result and another the failing log. For a CLI that is not installed, write the sentence without the parentheses.
- Where the forge has its own name for a pull request, introduce it in the first sentence and use it in the second. On GitLab: `The remote is on GitLab, where a pull request is a merge request.`, then `merge requests (…)`.

With no CLI, the section says how agents work on the remote instead:

```markdown
## Git remote

The remote is on <forge>, and no CLI is used for it. <How to open a pull request and how to check CI status, from the user's answer.>
```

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
