# Attention list

An implementer that needs the user writes its question in its own session and ends its turn. The foreman gives that session a tab and points the user there with the **attention list**: the stopped implementers in the order the user should take them, each with what it needs. The conversation itself happens in the implementer's session: the foreman leaves the answers to the user.

## Stopped agents

After its report, `pass.sh` prints one line per stopped implementer of this repository:

```json
{"terminal": "t17k", "title": "#196 Add a dark mode toggle", "turn": 3, "state": "live", "listed": false, "need": ""}
```

- `listed`: whether the list already has it at this `turn`. One with `false` is a **newcomer**.
- `need`: what the list says it needs. Empty for a newcomer.
- `state`: `live`, or `finished` for one whose terminal exited while its worktree still exists: it crashed or was closed.

The pass leaves out implementers whose PR has merged, which it cleans up, and those the user dismissed at their current turn.

## List the newcomers

For each newcomer:

1. **Need**: read the end of its screen with `hc read <terminal>`, and put what it needs in a few words: the question it asks, the permission it waits on, the error it hit. A finished one needs `Exited`. In front goes the kind of need:
   - ❓ a question or decision
   - 🔐 a permission prompt
   - 💥 an error, or a terminal that exited
   - 📄 a report to read
2. **Label** it, so later passes know it is listed:

   ```sh
   hc label <terminal> foreman.listed=<turn> 'foreman.need=<emoji> <what it needs>'
   ```

   The need goes in single quotes, with each `'` inside written as `'\''`, so the shell passes it as written.

3. **Show** it, unless it has finished: `<skill-dir>/show.sh "$HC_TERMINAL_ID" <terminal>`. [`show.sh`](show.sh) gives it a tab in this session's space, named after its title, and keeps the user's keyboard where it was. A finished one has no session to show.

## Show the list

Show the list after the report when the pass had a newcomer, and when the user asks what needs them, as a table:

```
| Agent | Needs |
|---|---|
| **<title>** | <emoji> <what it needs> |
```

With no stopped agent, say so in one line.

The user works down the table from the top, one implementer after another, so its order is the plan for their attention. Weigh two pulls and use judgment:

- **Urgency**: a blocked prompt, work other issues wait on, and how long it has waited pull an implementer up. A report that is only there to read can usually wait.
- **Context switching**: implementers about the same area or kind of decision sit next to each other, so the user stays in one topic.

## Dismiss an implementer

When the user is done with one ("done with #941"), label it with its current turn, from `hc get <terminal> --json`, and take its tab away while it runs on:

```sh
hc label <terminal> foreman.dismissed=<turn>
herdr-app do terminal.park --terminal <terminal>
```

It rejoins the list when it stops again on a later turn.
