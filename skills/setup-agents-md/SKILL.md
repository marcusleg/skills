---
name: setup-agents-md
description: Check a repository's AGENTS.md for the CLI of its git remote, the pull request rule and the code comment rule, and add or correct what is missing. Recommends renaming a CLAUDE.md to AGENTS.md, and deleting one that only points to it.
disable-model-invocation: true
---

# Set up AGENTS.md

This skill makes sure a repository's root `AGENTS.md` states the three **rules** below, next to whatever else the file holds. It checks the file for each rule and writes the ones that don't hold as sections from [`SECTIONS.md`](SECTIONS.md). Everything else in the file stays as it is.

| Rule | Its parts |
| --- | --- |
| **Git remote** | Which CLI agents use on the repository's git remote, or how they work on it without one: what step 2 finds. It covers pull requests and CI status. |
| **Pull requests** | An agent may open a pull request for its own changes, or ask for one where someone else opens them. Merging one takes explicit approval, from the human user or from an agent in charge of orchestrating the work. The repository's merge method, the one step 3 finds, and how to merge that way: by the remote CLI, or by whoever merges without one. The merged branch leaves `origin`, deleted by the merge, by the forge or by a `git push`. |
| **Code comments** | Comments describe the code as it is: what it does when that isn't obvious, and why. They carry no history of changes. History belongs in the commit message and the pull request description. |

A rule **holds** when the file itself states every part of it, in whatever words and under whatever heading.

## 1. Find the file

List the instruction files: `git ls-files -co --exclude-standard | grep -E '(^|/)(AGENTS|CLAUDE)\.md$'`. The **target** is the file the rules go into, the root `AGENTS.md` where there is one. A `CLAUDE.md` at the root or in `.claude/` decides the rest:

- **`CLAUDE.md` without `AGENTS.md`**, or with one that is only a symlink to it: recommend renaming it to the root `AGENTS.md`, the name agents of every vendor read. On a yes, rename it (`git mv` for a tracked file, with `-f` over the symlink), fix the references to the old path that `git grep -n 'CLAUDE\.md'` finds, and the new file is the target. On a no, `CLAUDE.md` is the target.
- **Redundant `CLAUDE.md` beside `AGENTS.md`**: one that adds nothing to `AGENTS.md`. It only imports it (`@AGENTS.md`), only says to read it, is a symlink to it, or repeats its text. Claude Code reads `AGENTS.md` itself from v2.1.277 on, so recommend deleting it. On a yes, delete it (`git rm` for a tracked file) and fix the references as above. On a no, it stays.
- **`CLAUDE.md` with instructions of its own beside `AGENTS.md`**: Claude Code reads it in place of `AGENTS.md`, so recommend moving them into `AGENTS.md`. On a yes, append them to `AGENTS.md` as they are, without a line that imports `AGENTS.md`, delete `CLAUDE.md` and fix the references as above. On a no, it stays as it is: step 4 reads it beside the target, and your report quotes what it says against a rule.
- **Neither file**: step 5 creates `AGENTS.md`.

A `CLAUDE.md` in any other directory gets the same recommendations, with the `AGENTS.md` beside it. Put every recommendation to the user in one question.

Done when the user has answered each recommendation, the renames, deletions and moves they agreed to are made, and the target is settled.

## 2. Find the remote CLI

The **forge** is the service the remote is on, and `<host>` the host in `git remote get-url origin`. The first of these that names the forge settles it:

1. The host itself: `github.com` is GitHub, `gitlab.com` is GitLab, `codeberg.org` is Forgejo.
2. The heading of `docs/agents/issue-tracker.md`: `# Issue tracker: <forge>`.
3. The forge the target already names.
4. A CLI of the table below whose sign-in check lists the host.
5. The user's answer.

A target that already says how agents work on the remote without a CLI settles the rest of this step: that stands. Otherwise the CLI has **candidates**, in this order: the one the target already names, whichever it is, then the forge's row here.

| Forge | CLI | Signed in to `<host>`? | Lists the pull requests |
| --- | --- | --- | --- |
| GitHub | `gh` | `gh auth status --hostname <host>` | `gh pr list` |
| GitLab | `glab` | `glab auth status --hostname <host>` | `glab mr list` |
| Forgejo, Gitea | `tea` | `tea logins list` | `tea pulls` |
| Forgejo | `fj` | `fj auth list` | `fj pr search` |

Forgejo has two rows: the one signed in to the host comes first, and `tea` with neither or both signed in. On the `tea` row, the forge is Forgejo where `tea api /api/forgejo/v1/version` answers, and Gitea otherwise. A candidate outside the table has its list command in its `--help`.

The remote CLI is the first candidate whose list command answers in the repository without an error: a repository with no open pull request lists none. When none answers:

- **The row's CLI is installed**, the first of Forgejo's two that is, but not signed in or unable to reach the repository: it stands, with the failure in your report.
- **Otherwise**, with the row's CLI not installed or the forge without a row: ask the user which CLI agents use on the remote, or how they open a pull request, check CI status and merge with no CLI: an MCP server, the forge's API, handing the branch to the user.

When the row's CLI answers that the host runs another forge than the list gave, settle the forge again from the list's next item.

Done when you have the remote CLI, or the target's or the user's word on working without one.

## 3. Find the merge method

The **merge method** is how the repository's pull requests are merged: with a merge commit, a squash, a rebase, or what else the forge offers. The forge's settings list the methods it allows, and on GitHub whether the forge deletes a merged branch itself:

| Forge | Settings | Methods allowed | Deletes merged branches |
| --- | --- | --- | --- |
| GitHub | `gh repo view --json mergeCommitAllowed,squashMergeAllowed,rebaseMergeAllowed,deleteBranchOnMerge` | the three `…Allowed` | `deleteBranchOnMerge` |
| GitLab | `glab api projects/:id` | `merge_method` with `squash_option` | counts as a no |
| Forgejo, Gitea | `tea api repos/{owner}/{repo}` | the `allow_…` fields, `default_merge_style` | counts as a no |

On GitLab, Forgejo and Gitea, the setting for deleting merged branches only presets the merge form, which a merge from the CLI may not go through.

The first of these that names one method settles it:

1. The method the target already states, when the forge allows it.
2. The settings, when they allow one method only or set a default.
3. The default branch's history, when the last merged pull requests all landed the same way: compare `git log --first-parent` with the forge's list of merged pull requests.
4. The user's answer, among the methods the forge allows where you could read them.

Done when you have one merge method, and a yes or no on the forge deleting merged branches. Settings you cannot read count as a no, as they do with `fj` and no `tea`.

## 4. Check the rules

Read the target and give each rule a verdict. A `CLAUDE.md` at the root or in `.claude/` that the user kept beside it gets no verdict: note what it says against a rule, for the report.

- **holds**
- **partial**: the file states a part of the rule and leaves another unstated, or states a part differently from the rule. Naming another CLI than step 2 found, or another merge method than step 3 found, is stating it differently.
- **missing**: no sentence of the file states a part of the rule, or there is no file.

A sentence states a part of a rule only when it is about what the rule covers. A CLI named for issues alone, or a rule that every change goes through a pull request, states none: it stays, and the rule is missing.

Done when each of the three rules has a verdict and, unless it is missing, the lines of the target the verdict rests on.

## 5. Edit

Each rule that does not hold gets its section from [`SECTIONS.md`](SECTIONS.md), in the section's wording with its placeholders filled:

- **missing**: add the section at the end of the target. With no target, create `AGENTS.md` as `SECTIONS.md` lays it out.
- **partial**: cut what states a part of the rule or contradicts it, then add the section as for a missing rule, so the file states the rule in one place. Cut the whole sentence, or only that clause where the sentence says more: a branch naming convention next to a merge rule stays where it stood. A heading left without text goes too.
- **holds**: the passage stays word for word.

Several added sections keep the order of `SECTIONS.md`.

Done when a second pass of step 4 gives **holds** three times, and the working tree differs from `HEAD` only by step 1's renames, deletions and moves with their reference fixes, the cuts and the added sections.

## 6. Report

Tell the user, per rule, its verdict and the section you added, quoting everything you cut: it may have been a choice. Add how you found the remote CLI and whether its list command answered, what settled the merge method, and what became of each `CLAUDE.md`, with the references you fixed and what a kept one says against a rule. Where a kept one with instructions of its own does not import `AGENTS.md`, say that Claude Code reads only that `CLAUDE.md` there, without the rules. The edits stay uncommitted, for the user to read first.
