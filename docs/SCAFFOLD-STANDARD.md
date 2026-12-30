# Scaffold Standard

Every repo created from this template follows these rules. Words in bold are defined in `GLOSSARY.md` (or in the shared agent glossary when the `hermes` conventions are used).

## 1. Layout
- Root has `README.md`, `AGENTS.md`, `GLOSSARY.md`, `LICENSE`, `.gitignore`, `.editorconfig`.
- Decisions live in `docs/adr/`. This is the canonical home for the project's **ADRs**.
- Automation lives in `.github/`; helper scripts in `scripts/`.
- A **Flavour** adds stack files (Dockerfile, lint config, source layout) on top of the **Base**.

## 2. Branches and merging
- `main` is always releasable. Nobody, human or agent, commits to it directly.
- All changes arrive by pull request. Only the **Operator** merges.
- Public repos: branch protection requires a PR and passing CI, and applies to admins too (so an agent using the operator token cannot push to `main`). Required approvals are 0 because a sole owner cannot approve their own PR; the operator's merge is the approval.
- `main-guard` skips root commits (no parent), which exist only when a repo is first created.
- Merged PR branches are deleted automatically (`delete_branch_on_merge`, set by `scripts/repo-settings.sh`). Do not push to a branch after its PR merged; start a new one.
- Private repos on a free plan cannot use branch protection. The `main-guard` workflow detects direct pushes to `main` and fails; `AGENTS.md` forbids them. Upgrade to GitHub Pro to enforce.

## 3. Issues and labels
- Issues on the forge that hosts the repo (GitHub or Gitea) are the tracker. Issue forms: bug and enhancement.
- State labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`.
- Type labels: `bug`, `enhancement`. Owner labels `agent:<name>` come with the `hermes` conventions (`.github/labels.extra.yml`).
- New issues start `needs-triage`.
- `docs/agents/` configures the engineering skills (tracker, triage labels, domain docs). Wayfinder labels (`wayfinder:map`, `wayfinder:<type>`) exist for large plans.

## 4. Continuous integration
- `ci.yml` runs on every pull request and on pushes to `main`. The base job checks the repo structure; a **Flavour** replaces or extends it with lint, test and build. The lint and security gates live in the separate managed workflow `quality-gates.yml`, because applying a flavour overwrites `ci.yml`.
- Workflow `permissions` default to `contents: read`; widen per job only.
- Third-party actions are pinned to a full commit SHA with the version in a trailing comment (`uses: owner/action@<sha> # v1.2.3`). Tags can be force-moved; a SHA cannot. Docker actions are pinned by digest.
- `pinact` runs in the `security` job of `quality-gates.yml` (`.pinact.yaml`): it fails when an action is not pinned to a full SHA, or when the version comment does not name the version that SHA is. It runs as a checksum-verified release binary because pinact publishes no container image. It needs `.pinact.yaml` in the repo root.
- Flavour image jobs also generate an SPDX SBOM with Syft and scan it with Grype (fails on HIGH/CRITICAL with a fix available), as a second opinion beside Trivy. The SBOM is kept as a CI artifact for 14 days. Both run as digest-pinned containers. The two scanners use different vulnerability databases, so a finding in one only can happen; fix it, or if it has no fix yet, it does not fail the job.
- The template (public) also runs OpenSSF Scorecard (`scorecard.yml`, weekly, results to the Security tab) and CodeQL for workflows (`codeql.yml`); both are guarded to this repo and are not copied to private adopters, where results cannot be published. Scorecard items that need several contributors, fuzzing or a badge are accepted as low scores. `SECURITY.md` defines private vulnerability reporting.
- `scripts/check.sh` runs the CI lint and security gates locally (Docker needed); tool versions are read from `quality-gates.yml` (or `ci.yml`), so there is one copy of each pin. A repo can add `scripts/check-extra.sh`. `pin-freshness.yml` runs `scripts/check-pins.sh` weekly and opens one issue when a tool pinned in a workflow is behind its latest release (Dependabot does not cover `run:` steps).
- The template reruns its own CI monthly (`schedule` in `ci.yml`) and runs a monthly canary (`canary.yml`): it applies each flavour in a scratch copy, runs `init.sh`, the drift check and `scripts/check.sh` (failing if any gate other than pinact is skipped), builds the image, and opens one issue on failure. This finds rot in a quiet month and problems that only appear in adopted form. Template-only; not copied to adopters.
- `snyk/agent-scan` was evaluated and not adopted: it needs a `SNYK_TOKEN` secret, sends the scanned agent files to Snyk's service, has a daily free-tier limit, and the CLI output format is changing between 0.5 and 0.6+. Revisit if a repo ships agent skills or MCP configs.
- `.github/dependabot.yml` keeps those pins, and the flavour's dependencies (npm, uv, Go modules, Terraform providers, Docker images), the hash-locked lint tools and the Dev Container features, current with weekly PRs. A flavour ships its own `dependabot.yml`; a repo with no flavour keeps only the base entries: `github-actions`, the lint-tool `pip` entry and `devcontainers` (`setup.sh` trims the rest).

## 5. Releases
- Semver tags `vMAJOR.MINOR.PATCH`. Pushing a tag creates a release with notes generated from merged PR titles. Only GitHub releases of public repos are signed and attested.
- PR titles are written as the change, in the imperative ("Add health check").

## 6. Secrets
- Never in the repo. Use Actions secrets. `.env` is git-ignored; ship `.env.example` with names only.

## 7. Agents
- Agents authenticate with the operator's token (ADR in the shared project). Attribution comes from commit trailers (and `agent:<name>` labels with the `hermes` conventions).
- Agents follow `AGENTS.md`, a generic core. `setup.sh --conventions hermes` appends the operator conventions once (shared glossary, handoffs, 200k-token context budget); after that `AGENTS.md` belongs to the repo.
- Tool-specific **agent files** are opt-in (`setup.sh --agents` or `scripts/sync-agents.sh --add`): `CLAUDE.md` is a pointer (`@AGENTS.md`); `.github/copilot-instructions.md`, `.cursor/rules/agents.mdc` and `GEMINI.md` are generated copies. Codex and OpenCode read `AGENTS.md` directly. `quality-gates.yml` runs `sync-agents.sh --check` and fails when a copy is stale. `sync-agents.sh` is template-managed; the generated files are not.

## 8. Throwaway repos
- Repos made only to test the template are named `<name>-smoke-test`. The agent token cannot delete repos (least privilege), so archive them when finished: `gh repo archive <owner>/<name> --yes`. The operator deletes them in the GitHub UI.

## 9. Staying in sync
- `.github/template-managed.txt` lists the files every repo keeps identical to the template (labels, workflows, issue and PR templates, `docs/agents/`, helper scripts). `AGENTS.md`, `GLOSSARY.md`, `CODEOWNERS` and flavour files are the repo's own.
- `bash scripts/sync-from-template.sh` reports drift against the latest template release (exit 1 on drift); `--apply` overwrites drifted files, then open a PR.
- `template-drift.yml` runs it weekly and opens a `needs-triage` issue when a repo has drifted. Releases are how template changes reach repos: tag a release, then run the script.

## 10. Definition of done for a new repo
The repo was created from the template, `scripts/init.sh` was run, labels exist, `scripts/repo-settings.sh` has run, CI is green on `main`, and the first ADR is recorded.

## 6. Setup
- `scripts/setup.sh` is the one-time entry point (ADR 0004): flavour (or `none`), project name, owner, labels. It prompts when a terminal is attached; without one, a missing required flag is a usage error (exit 2). It refuses to run once `flavours/` is gone. `apply-flavour.sh`, `init.sh` and `sync-labels.sh` remain the primitives it calls. Tests live in `.github/template-tests/` and run on Linux and Windows in CI; `init.sh` removes them from adopted repos.
