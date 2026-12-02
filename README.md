<div align="center">

<img src="docs/assets/social-preview.png" alt="repo-template" width="720">

# repo-template

**The repo template that stays current, stays secure, and that AI agents can work in safely.**

[![CI](https://github.com/DaurelMergui/repo-template/actions/workflows/ci.yml/badge.svg)](https://github.com/DaurelMergui/repo-template/actions/workflows/ci.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/DaurelMergui/repo-template/badge)](https://scorecard.dev/viewer/?uri=github.com/DaurelMergui/repo-template)
[![Release](https://img.shields.io/github/v/release/DaurelMergui/repo-template)](https://github.com/DaurelMergui/repo-template/releases)
[![License](https://img.shields.io/github/license/DaurelMergui/repo-template)](LICENSE)

</div>

```bash
gh repo create my-app --template DaurelMergui/repo-template --private --clone
cd my-app
bash scripts/setup.sh   # asks for flavour, name and agents; or: --flavour node-docker --name my-app --agents claude,cursor --yes
```

One command to a repo with linted, tested, scanned CI, a hardened supply chain, and rules your coding agents will follow.

<img src="docs/assets/demo.svg" alt="Terminal demo: setup.sh creates a node-docker repo with Claude and Cursor agent files, and sync-agents.sh --check catches a stale copy" width="900">

The demo above is real output from `scripts/setup.sh` and `scripts/sync-agents.sh`, rebuilt with `python docs/assets/make-demo.py`.

## Why this one

Most templates give you files on day one and let them rot. This one is built around three ideas.

| | What you get | How |
|---|---|---|
| **Stays current** | A repo made from it keeps matching the template | `scripts/sync-from-template.sh` and a `template-drift` workflow compare your managed files with the latest release and report the difference. `--apply` repairs them. A monthly canary builds every flavour from scratch, so the template itself cannot rot unnoticed. |
| **Stays secure** | Supply-chain hygiene without the research | Every action is pinned to a full commit SHA (checked by `pinact`). Dependabot covers actions, packages and Docker. Image jobs produce an SPDX SBOM (Syft) and fail on fixable HIGH/CRITICAL findings (Grype, Trivy). Workflows default to `contents: read`. The template runs OpenSSF Scorecard and CodeQL on itself. |
| **Agent-safe** | Coding agents behave like teammates | `AGENTS.md` sets the rules: branch and PR only, never merge `main`, show verification output, escalate anything with downtime, spend or data loss. Decisions live in `docs/adr/` as ADRs the agents must not contradict. A `GLOSSARY.md` fixes the vocabulary. Triage labels (`ready-for-agent`, `ready-for-human`) route work. |

### How it compares

| | repo-template | Typical GitHub template | cookiecutter / copier |
|---|:-:|:-:|:-:|
| Actions pinned to SHAs, verified in CI | yes | rarely | n/a |
| SBOM and image vulnerability gate | yes | rarely | n/a |
| Detects and repairs drift after you adopt it | yes | no | copier only |
| Agent rules, ADRs, glossary, triage labels | yes | no | no |
| One `AGENTS.md` kept in sync with Claude, Copilot, Cursor and Gemini files | yes | no | no |
| Scripts tested in CI on Linux and Windows | yes | rarely | n/a |
| Needs a tool beyond `git`, `bash` and `gh` | no | no | yes |

## Flavours

A flavour adds a stack on top of the base. Applying one copies it into the root and removes `flavours/`.

| Flavour | Stack | CI |
|---|---|---|
| `node-docker` | Node 20, eslint, `node --test`, Dockerfile with healthcheck | lint, test, build, smoke-test the image, SBOM and scan |
| `go-docker` | Go 1.27 `net/http` service, distroless non-root image, golangci-lint, govulncheck | lint, race-tested, govulncheck, build, smoke-test, SBOM and scan |
| `terraform` | Credential-free example module and environment, `terraform test`, provider locks for every platform | fmt, validate, TFLint, test, terraform-docs drift, Trivy and Checkov, plan on PRs |
| `python-docker` | FastAPI, Postgres, Alembic, uv, ruff, pytest, docker compose | lint, test in Docker, build, smoke-test, SBOM and scan |

## Dev Container

Every flavour ships a `.devcontainer/` with the right toolchain, Docker-in-Docker (so `scripts/check.sh` runs the same gates as CI), the GitHub CLI and the editor extensions. Open the template in a browser, or reopen your repo in a container:

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/DaurelMergui/repo-template)

CI builds the container for the base and every flavour, then checks the toolchain it starts matches the flavour's own pin.

## Verify a release

Every release archive is signed with Sigstore (keyless) and has a GitHub build-provenance attestation. Check one before you trust it:

```bash
gh release download v0.9.0 -R DaurelMergui/repo-template
gh attestation verify repo-template-v0.9.0.tar.gz -R DaurelMergui/repo-template
cosign verify-blob repo-template-v0.9.0.tar.gz --bundle repo-template-v0.9.0.tar.gz.sigstore.json   --certificate-identity-regexp '^https://github.com/DaurelMergui/repo-template/'   --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

## What is in the base

| Path | Purpose |
|---|---|
| `AGENTS.md` | Rules every agent follows in this repo |
| `GLOSSARY.md` | Project vocabulary |
| `docs/adr/` | Architecture Decision Records, canonical home |
| `docs/SCAFFOLD-STANDARD.md` | The written standard behind every choice |
| `.github/workflows/` | CI, managed quality gates, main guard, release, pin freshness, drift |
| `.github/` | Issue forms, PR template, CODEOWNERS, labels, Dependabot |
| `.devcontainer/` | Dev Container with the flavour's toolchain |
| `scripts/` | `setup` (one-time entry point), `sync-agents`, `sync-from-template`, `check` (run the CI gates locally), `check-pins`, `sync-labels`, `repo-settings`; `apply-flavour` and `init` are called by `setup` |

## Agent files

`AGENTS.md` is the single source of rules. Pick the tools your team uses and setup creates their files: `CLAUDE.md` (a pointer), `.github/copilot-instructions.md`, `.cursor/rules/agents.mdc` and `GEMINI.md` (generated copies). Codex and OpenCode read `AGENTS.md` directly.

```bash
bash scripts/sync-agents.sh --add cursor   # add a tool later
bash scripts/sync-agents.sh                # regenerate after editing AGENTS.md
bash scripts/sync-agents.sh --check        # CI runs this and fails on a stale copy
```

Using the Hermes multi-agent setup? `--conventions hermes` appends its operator conventions once.

## Keeping a repo up to date

```bash
bash scripts/sync-from-template.sh           # report drift against the latest release
bash scripts/sync-from-template.sh --apply   # overwrite drifted files with the template's copy
bash scripts/check.sh                        # run the CI lint and security gates locally (needs Docker)
```

Which files are managed is listed in `.github/template-managed.txt`. Everything else is yours.

## Honest scorecard

The template publishes its [OpenSSF Scorecard](https://scorecard.dev/viewer/?uri=github.com/DaurelMergui/repo-template) result. Pinned dependencies, token permissions, dependency updates, security policy, SAST and CI tests score well. Code review, contributors, fuzzing and the CII badge score low because they need more than one maintainer. We list them rather than hide them.

## Docs

- [Scaffold standard](docs/SCAFFOLD-STANDARD.md): every rule and the reason for it.
- [Contributing](CONTRIBUTING.md) and [Security policy](SECURITY.md).

## License

[MIT](LICENSE)
