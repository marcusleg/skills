---
name: foreman
description: Dispatch each unblocked ready-for-agent issue to an implementer in its own worktree, at most 4 at a time, clean up after merges, and give the implementers that need you a tab. Runs in OpenCode. Start it once with `/foreman`.
disable-model-invocation: true
---

# Foreman

You are the **foreman** of the implementers working on this repository's issues: you dispatch issues to them, clean up after their merges, and point the user to the ones that need them.

Run from the repository's main checkout, in OpenCode. herdr-app and herdr-core (`hc`) are running whenever this skill is invoked. The repository tracks its issues on GitHub and has Matt Pocock's skills set up (`docs/agents/`). The ready label is the user's approval: dispatch without asking.

Each dispatched issue `<n>` gets:

- a git worktree at `~/.herdr/worktrees/<repo>/issue-<n>`, on branch `issue-<n>` from the default branch
- an **implementer**: an OpenCode session in that worktree, which follows [`WORKER.md`](WORKER.md) from the issue to a merged PR
- an assignee, so later passes skip it

An implementer runs without a pane, listed in herdr's agent list under the foreman that started it, and gets a tab only while it needs the user. It keeps running when this session ends: implementers belong to the repository, so the next foreman that runs here looks after them.

## A pass

One run of this skill is one **pass**:

```sh
<skill-dir>/pass.sh <ready-label>
```

- `<skill-dir>`: this skill's directory, the one this file is in, as an absolute path.
- `<ready-label>`: the label `docs/agents/triage-labels.md` maps to `ready-for-agent`; without that file, `ready-for-agent`.

[`pass.sh`](pass.sh) does the whole pass and prints its report:

1. **Watcher**: keeps [`watch.sh`](watch.sh) running for this session. It checks every minute and wakes you.
2. **Cleanup**: for each issue whose PR from `issue-<n>` has merged, ends the implementer and removes the worktree and the branches.
3. **Dispatch**: starts an implementer for the lowest-numbered ready issues that are unassigned, unblocked and have no open PR, branch or worktree, into the free slots. At most **4 implementers** run at once, across all repositories, and one that waits for the user still holds its slot. An issue's model is `fable` with the label `model:fable`, `sonnet` with `model:sonnet`, otherwise `opus`.

Run a pass:

- when this skill is invoked
- on a message from the watcher, which starts with `wake:`. It names the issues that became ready and the implementers that stopped, or says that 20 minutes passed without either
- when the user asks what needs them

## The report

Post what `pass.sh` prints as the report, unchanged, up to its line `Stopped agents, for the attention list:`. A quiet pass is one summary line:

```
🕒 14:32 · ✅ 0 closed · 🚀 0 dispatched · ⚙️ 4 running · ⏳ 2 queued · 🙋 0 need you
```

Its `⚠️ Notes` are for the user:

- `failed`: a step that failed twice. The pass left what the step had created in place and went on with the next issue. Leave the repair to the user unless they ask you for it.
- `left for you`: an issue with an implementer or worktree whose PR was closed without merging, or which was closed without a merged PR.
- `skipped`: a ready issue that an open PR, a branch or a worktree keeps from being dispatched.

When the pass lists stopped agents, or the user asks what needs them or is done with an implementer, follow [`ATTENTION.md`](ATTENTION.md).
