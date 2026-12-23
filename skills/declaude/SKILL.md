---
name: declaude
description: Move a repository from the formats only Claude Code reads to the ones agents of every vendor read. A CLAUDE.md is renamed to AGENTS.md, merged into the AGENTS.md beside it, or deleted where it only points to it. Plugins that ship only skills give way to the same skills installed by the skills CLI. Reports the Claude-only instructions in AGENTS.md and in the repository's skills, each with a vendor-neutral alternative.
disable-model-invocation: true
---

# Declaude

This skill moves a repository from the formats only Claude Code reads to the ones agents of every vendor read, Claude Code among them:

| Only Claude Code reads | Agents of every vendor read | This skill |
| --- | --- | --- |
| `CLAUDE.md` | `AGENTS.md` | moves the instructions over (step 1) |
| A plugin that ships only skills, enabled in `.claude/settings.json` | The same skills as files of the repository, installed by the [`skills`](https://github.com/vercel-labs/skills) CLI | replaces the plugin (step 2) |
| A Claude-only instruction in `AGENTS.md` or in a skill | Its vendor-neutral alternative | recommends the alternative and leaves the file as it is (step 3) |

## 1. Move the instructions to AGENTS.md

List the instruction files: `git ls-files -co --exclude-standard | grep -E '(^|/)(AGENTS|CLAUDE)\.md$'`. Claude Code reads `AGENTS.md` from v2.1.277 on, but only where no `CLAUDE.md` stands beside or above it, so no `CLAUDE.md` stays. Each `CLAUDE.md` goes into the `AGENTS.md` of its own directory, and one in `.claude/` into the root `AGENTS.md`, in one of three ways:

- **No `AGENTS.md`**, or one that is only a symlink to the `CLAUDE.md`: rename the `CLAUDE.md` to `AGENTS.md` (`git mv` for a tracked file, with `-f` over the symlink).
- **Nothing of its own beside `AGENTS.md`**: it only imports it (`@AGENTS.md`), only says to read it, is a symlink to it, or repeats its text. Delete it (`git rm` for a tracked file).
- **Instructions of its own beside `AGENTS.md`**: merge them into `AGENTS.md`, then delete the `CLAUDE.md`.

In a **merge**, each instruction that `AGENTS.md` does not state moves over word for word: under the heading of `AGENTS.md` that covers its subject, else at the end under the heading it had. What both files state stays once, in the words of `AGENTS.md`. A line that imports `AGENTS.md` is dropped. Where the two files contradict each other, the user says which one holds.

Then fix the references that `git grep -n 'CLAUDE\.md'` finds: each one that names a file you moved or deleted gets the path of its `AGENTS.md`. A mention of `CLAUDE.md` as a kind of file, as in a tool's list of the files it reads, stays.

A `CLAUDE.local.md` is the user's own file, ignored by git, and stays. Beside one, Claude Code reads no `AGENTS.md` unless it is imported: where `ls CLAUDE.local.md` finds the file without the line `@AGENTS.md`, add that line at its top.

Done when no `CLAUDE.md` is left, and nothing that `git grep` still finds is the path of one.

## 2. Replace the skill plugins

Read `enabledPlugins` in `.claude/settings.json`. With a plugin set to `true` there, follow [`PLUGINS.md`](PLUGINS.md).

Done when the last step of `PLUGINS.md` is, or at once where the file enables no plugin.

## 3. Check for Claude-only instructions

A **Claude-only instruction** is one that only Claude Code can follow, or that only Claude Code reads the way it was meant. [`CLAUDE-ONLY.md`](CLAUDE-ONLY.md) lists the kinds, each with its vendor-neutral alternative. Read in full:

- every `AGENTS.md`, as step 1 left it;
- every file of every skill in the repository: the directories of the `SKILL.md` files that `git ls-files -co --exclude-standard | grep -E '(^|/)SKILL\.md$'` lists, and the command files in `.claude/commands/`.

Each Claude-only instruction is a **finding**: its file and line, its words, and the alternative written out for that line, ready to paste. A sentence about Claude Code that asks nothing of the agent is no finding: `Claude Code reads AGENTS.md from v2.1.277 on` stays.

These files stay as they are: an alternative can change what a skill does, which is the user's choice. A skill that `skills-lock.json` lists was installed from another repository, and the next update overwrites it: its findings are for that repository.

Done when each of those files is read to its last line, and each finding has its file, its line and its alternative.

## 4. Report

Tell the user:

- what became of each `CLAUDE.md`, with the references you fixed and what the user settled in a merge;
- per plugin, its source and the skills you installed, with the new name of each one renamed, or why the plugin stays;
- the findings, per file, with the installed skills apart from the repository's own;
- that whoever has a replaced plugin enabled in their own settings has its skills twice until they turn it off there.

The edits stay uncommitted, for the user to read first.
