# AGENTS.md

## Git workflow

Land changes through a pull request from a branch. Push to `main` only when the user explicitly permits it for that change.

## Agent skills

### Issue tracker

Issues live in GitHub Issues on `marcusleg/skills`, managed with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
