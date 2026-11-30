# Conventions

Optional add-ons applied once by `scripts/setup.sh --conventions <name>` and then removed. Each folder holds an `AGENTS.addendum.md` (appended to `AGENTS.md`) and optionally `labels.extra.yml` (copied to `.github/labels.extra.yml`, read by `sync-labels.sh`). After setup the result belongs to the repo.

- `hermes`: the operator conventions used with the Hermes multi-agent setup (shared glossary, `agent:<name>` labels, handoffs, context budget).
