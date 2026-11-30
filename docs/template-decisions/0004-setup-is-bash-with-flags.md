---
status: proposed
---
# Setup is one bash script with flags, not a runtime CLI

`scripts/setup.sh` replaces the manual `apply-flavour`, `init`, `sync-labels` sequence. It prompts when a terminal is attached and takes flags (`--flavour`, `--name`, `--agents`, `--conventions`, `--yes`) otherwise. With no terminal and a required flag missing it fails with a usage error; it never guesses. It runs once and refuses when `flavours/` is already gone. The existing scripts stay as the primitives it calls.

## Considered

- An `npx` or Go CLI, or a `gh` extension. Slicker, but adds a runtime and breaks the claim that the template needs only `git`, `bash` and `gh`.
- Keep the manual steps. Cheapest, but the first-run experience is the main adoption barrier.

## Consequences

Flags make setup testable in CI and in the monthly canary. Prompts are limited to what bash can do. Revisit if a second stack needs logic bash cannot carry.
