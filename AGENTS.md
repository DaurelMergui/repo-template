# AGENTS.md

Rules for every agent working in this repo.

## Language
- Use the terms in `GLOSSARY.md` exactly; never use words listed under _Avoid_.
- If a request has a word that could mean two things, ask one question before starting.

## Decisions
- ADRs in `docs/adr/` are the source of truth. Read `docs/adr/INDEX.md` first, then only the ADRs a task needs.
- Never contradict an `accepted` ADR. Escalate to the operator (the repo owner who merges) instead.
- Agents may propose ADRs (`status: proposed`). Only the operator accepts them.

## Git and the forge
- Never push or merge to `main`. Work on a branch, open a pull request, and wait for the operator to merge.
- Issues on the forge that hosts the repo (GitHub or Gitea) are the tracker. Use the triage labels (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`).
- Add a `Co-authored-by` or `Agent: <name>` trailer to commits so attribution survives a shared token.
- Run lint and tests before opening a PR; show the output in the PR.
- Verification commands (lint, tests, builds) must print their output and exit code. Never pipe them through `tail`, `head` or `grep`, and never report a check as passed unless you saw it pass.
- Before pushing to a branch that has an open PR, check its state (`gh pr view --json state`, or `python3 scripts/forge.py api GET /repos/{repo}/pulls/<n>` on Gitea). If it is `MERGED` or `CLOSED`, start a new branch from `main`. Open the PR only when the branch is final.

## Safety
- No secrets in code, commits, issues or chat. Use Actions secrets or the operator's secret store.
- Any action that could cause downtime, data loss, spend or publication: stop and escalate.

## Agent skills

### Issue tracker

Issues live on the forge that hosts the repo: `gh` on GitHub, `scripts/forge.py` on Gitea. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
