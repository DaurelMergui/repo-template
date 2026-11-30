# Contributing

Thanks for helping. This repo is a template, so a change here reaches every repo built from it. Keep changes small and justified.

## Ground rules

- Open an issue first for anything bigger than a typo or a pin bump. Use the bug or enhancement form.
- Work on a branch and open a pull request. `main` is protected; the maintainer merges.
- PR titles describe the change in the imperative ("Add health check"). Release notes are generated from them.
- Read [docs/SCAFFOLD-STANDARD.md](docs/SCAFFOLD-STANDARD.md). A change that breaks a rule there needs the rule changed in the same PR, with the reason.

## Before you open a PR

```bash
bash scripts/check.sh      # lint and security gates, same pins as CI (needs Docker)
```

- Third-party actions must be pinned to a full commit SHA with the version in a trailing comment. `pinact` fails the build otherwise.
- Scripts must keep LF line endings and run under Git Bash on Windows. CI tests that.
- A change to a flavour must still build and pass the canary: `canary.yml` applies each flavour in a scratch copy.
- Show the command output for lint and tests in the PR. Do not paraphrase it.

## Updating the README demo

If you change what `setup.sh` or `sync-agents.sh` prints, rebuild the demo with `python docs/assets/make-demo.py` and commit `docs/assets/demo.svg`. It runs the real scripts; do not edit the SVG by hand.

## Adding a flavour

Create `flavours/<name>/` with its own `.github/workflows/ci.yml`, `dependabot.yml`, Dockerfile if relevant, a test, and a `README.flavour.md`. Add it to the canary matrix and the README table.

## Reporting security issues

Do not open a public issue. Follow [SECURITY.md](SECURITY.md).

## Conduct

Be kind and specific. See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
