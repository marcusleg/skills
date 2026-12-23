---
name: setup-agents-md
description: Check a repository's AGENTS.md for the CLI of its git remote, the pull request rule and the code comment rule, and add or correct what is missing. Recommends renaming a CLAUDE.md to AGENTS.md.
disable-model-invocation: true
---

# Set up AGENTS.md

A repository's root `AGENTS.md` states three **rules**. This skill checks the file for each, and writes the ones that don't hold as sections from [`SECTIONS.md`](SECTIONS.md). Everything else in the file stays as it is.

| Rule | Its parts |
| --- | --- |
| **Git remote** | Which CLI agents use on the repository's git remote: the one step 2 finds. Pull requests and CI status go through it. |
| **Pull requests** | An agent may open a pull request for its own changes. Merging one takes explicit approval, from the human user or from an agent in charge of orchestrating the work. |
| **Code comments** | Comments describe the code as it is: what it does where that isn't obvious, and why. They carry no history of changes. History belongs in the commit message and the pull request description. |

A rule **holds** when the file itself states every part of it, in whatever words and under whatever heading.

## 1. Find the file

List the instruction files: `git ls-files -co --exclude-standard | grep -E '(^|/)(AGENTS|CLAUDE)\.md$'`. The **target** is the file the rules go into, the root `AGENTS.md` where there is one. A `CLAUDE.md` at the root or in `.claude/` decides the rest:

- **`CLAUDE.md` without `AGENTS.md`**: recommend renaming it to the root `AGENTS.md`, the name agents of every vendor read. On a yes, `git mv` it, fix the references to the old path that `git grep -n 'CLAUDE\.md'` finds, and the new file is the target. On a no, `CLAUDE.md` is the target.
- **`CLAUDE.md` beside `AGENTS.md`**: one that only imports `AGENTS.md` (`@AGENTS.md`) or is a symlink to it stays. One with instructions of its own gets the recommendation to move them into `AGENTS.md`.
- **Neither file**: step 4 creates `AGENTS.md`.

A `CLAUDE.md` in any other directory gets the same recommendation, to an `AGENTS.md` beside it. Put every recommendation to the user in one question.

Done when the user has answered each recommendation and the target is settled.

## 2. Find the remote CLI

The **forge** is the service the remote is on, and each forge has its CLI:

| Forge | CLI | Signed in to `<host>`? | Lists the pull requests |
| --- | --- | --- | --- |
| GitHub | `gh` | `gh auth status --hostname <host>` | `gh pr list` |
| GitLab | `glab` | `glab auth status --hostname <host>` | `glab mr list` |
| Forgejo, Gitea | `tea` | `tea logins list` | `tea pulls` |
| Forgejo | `fj` | `fj auth list` | `fj pr search` |

`<host>` is the host in `git remote get-url origin`. The first of these that names a forge settles it:

1. The host itself: `github.com` is GitHub, `gitlab.com` is GitLab, `codeberg.org` is Forgejo.
2. The heading of `docs/agents/issue-tracker.md`: `# Issue tracker: <forge>`.
3. The CLI whose sign-in check lists the host.
4. The user's answer. It also names the CLI of a forge outside the table.

Forgejo has two CLIs: take the one the target already names, otherwise the one signed in to the host, otherwise ask.

Confirm the CLI by running its list command in the repository. Done when the command answers without an error: a repository with no open pull request lists none. A CLI that is not installed, not signed in or unable to reach the repository still stands, with the failure in your report. An error that shows the host runs a different forge sends you back to the list.

## 3. Check the rules

Read the target and give each rule a verdict:

- **holds**
- **partial**: the file states a part of the rule and leaves another unstated, or states a part differently from the rule. Naming another CLI than step 2 found is stating it differently.
- **missing**: no sentence of the file states a part of the rule, or there is no file.

Done when each of the three rules has a verdict and, unless it is missing, the lines of the target the verdict rests on.

## 4. Edit

Each rule that does not hold gets its section from [`SECTIONS.md`](SECTIONS.md), word for word:

- **missing**: add the section at the end of the target. With no target, create `AGENTS.md` as `SECTIONS.md` lays it out.
- **partial**: cut what states a part of the rule or contradicts it, then add the section as for a missing rule, so the file states the rule in one place. Cut the whole sentence, or only that clause where the sentence says more: a branch naming convention next to a merge rule stays where it stood. A heading left without text goes too.
- **holds**: the passage stays word for word.

Several added sections keep the order of `SECTIONS.md`.

Done when a second pass of step 3 gives **holds** three times, and the working tree differs from `HEAD` only by the renames with their reference fixes, the cuts and the added sections.

## 5. Report

Tell the user, per rule, its verdict and the section you added, quoting everything you cut: it may have been a choice. Add how you found the remote CLI and whether its list command answered, and what became of each `CLAUDE.md`. The edits stay uncommitted, for the user to read first.
