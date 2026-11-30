---
status: accepted
---
# AGENTS.md is canonical; agent files are pointers or checked copies

`AGENTS.md` holds the rules. Tool-specific **agent files** are derived from it and opt-in (default: `AGENTS.md` only):

- `CLAUDE.md` is a pointer (`@AGENTS.md`).
- `.github/copilot-instructions.md`, `.cursor/rules/agents.mdc` and `GEMINI.md` are generated copies marked "generated, do not edit".
- Codex and OpenCode read `AGENTS.md` natively and need no file.

`scripts/sync-agents.sh` regenerates the copies and supports `--add <agent>` after setup. A check in `quality-gates.yml` fails when a copy differs from `AGENTS.md`. The generator and the check are template-managed (`template-managed.txt`); the generated files are not, because they derive from the adopter's own `AGENTS.md`.

`AGENTS.md` ships as a generic core. `--conventions hermes` appends the operator conventions (shared glossary, handoffs, context budget, `agent:<name>` labels) once at setup; after that `AGENTS.md` belongs to the adopter and nothing re-merges it.

## Considered

- Symlinks to `AGENTS.md`. Unreliable in Windows checkouts.
- Hand-maintained copies. They drift silently.
- Template-managed copies. They would overwrite the adopter's rule edits.

## Consequences

One place to edit rules; drift in copies is caught in CI. Adding a tool means adding one entry to the generator.
