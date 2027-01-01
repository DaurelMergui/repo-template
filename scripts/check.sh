#!/usr/bin/env bash
# Usage: bash scripts/check.sh
# Runs the CI lint and security gates locally, so a push does not turn the CI red.
# Tool versions are read from .github/workflows/quality-gates.yml (and ci.yml, for repos that still pin there):
# there is no second copy of the pins to drift.
# Needs Docker. Node (npx) is used for markdownlint when present. A gate whose tool is
# missing from those workflows is skipped, not failed. Repo-specific extras: scripts/check-extra.sh.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2

CI=""
for w in .github/workflows/quality-gates.yml .github/workflows/ci.yml; do [ -f "$w" ] && CI="$CI $w"; done
[ -n "$CI" ] || { echo "no quality-gates.yml or ci.yml in .github/workflows"; exit 2; }
command -v docker >/dev/null || { echo "docker is required"; exit 2; }

failed=()
ran=0

# shellcheck disable=SC2086  # $CI is a deliberate space-separated file list
pin() { grep -hoE "[a-z0-9./-]*$1:[A-Za-z0-9._-]+@sha256:[0-9a-f]{64}" $CI | head -1 | sed 's|^/*||'; }
# shellcheck disable=SC2086
ver() { grep -hoE "$1[=@]+[0-9][0-9A-Za-z.]*" $CI | head -1 | sed -E 's/^[^=@]*[=@]+//'; }

# gate <name> <command...>: runs the command, records the result.
gate() {
  local name="$1"; shift
  ran=$((ran + 1))
  echo "== $name"
  if "$@"; then echo "   ok: $name"; else echo "   FAILED: $name"; failed+=("$name"); fi
}
skip() { echo "== $1"; echo "   skipped: $2"; }

wf=$(ls .github/workflows/*.yml flavours/*/.github/workflows/*.yml 2>/dev/null)
img=$(pin rhysd/actionlint)
if [ -n "$img" ]; then
  # shellcheck disable=SC2086
  gate actionlint docker run --rm -v "$PWD:/repo" -w /repo "$img" -color $wf
else skip actionlint "not pinned in quality-gates.yml or ci.yml"; fi

sc=$(ls scripts/*.sh flavours/*/scripts/*.sh 2>/dev/null)
img=$(pin koalaman/shellcheck)
if [ -n "$sc" ] && [ -n "$img" ]; then
  # shellcheck disable=SC2086
  gate shellcheck docker run --rm -v "$PWD:/mnt" -w /mnt "$img" $sc
elif [ -n "$sc" ]; then skip shellcheck "not pinned in quality-gates.yml or ci.yml"; fi

if [ -f .github/lint/requirements.txt ]; then
  gate yamllint docker run --rm -v "$PWD:/repo" -w /repo python:3-slim sh -c "pip install --quiet --root-user-action=ignore --require-hashes -r .github/lint/requirements.txt && yamllint -c .yamllint.yml ."
else skip yamllint "no .github/lint/requirements.txt"; fi

mv=$(ver markdownlint-cli2)
if [ -n "$mv" ] && command -v npx >/dev/null; then
  gate markdownlint npx --yes "markdownlint-cli2@$mv" "**/*.md"
else skip markdownlint "needs npx and a pin in quality-gates.yml or ci.yml"; fi

img=$(pin gitleaks/gitleaks)
if [ -n "$img" ]; then
  # In a worktree .git is a file that points outside the checkout. Without the common git directory
  # gitleaks cannot read the history, scans nothing and still exits 0.
  gitdir=$(git rev-parse --path-format=absolute --git-dir) &&
    common=$(git rev-parse --path-format=absolute --git-common-dir) || exit 2
  gate gitleaks docker run --rm -v "$PWD:/repo" -v "$common:/gitdir:ro" \
    -e "GIT_DIR=/gitdir${gitdir#"$common"}" -e GIT_WORK_TREE=/repo -w /repo \
    "$img" git --no-banner --redact --verbose /repo
else skip gitleaks "not pinned in quality-gates.yml or ci.yml"; fi

img=$(pin zizmorcore/zizmor)
if [ -n "$img" ]; then
  # shellcheck disable=SC2086
  gate zizmor docker run --rm -v "$PWD:/repo" -w /repo "$img" --offline . $wf
else skip zizmor "not pinned in quality-gates.yml or ci.yml"; fi

img=$(pin hadolint/hadolint)
if [ -n "$img" ]; then
  hadolint_one() { docker run --rm -i "$img" < "$1"; }
  while IFS= read -r df; do
    gate "hadolint $df" hadolint_one "$df"
  done < <(git ls-files -- '*Dockerfile' '*Dockerfile.*' ':!*.dockerignore')
else skip hadolint "not pinned in quality-gates.yml or ci.yml"; fi

img=$(pin aquasecurity/trivy)
if [ -n "$img" ]; then
  gate "trivy config" docker run --rm -v "$PWD:/work" -w /work "$img" config --exit-code 1 --severity HIGH,CRITICAL .
else skip "trivy config" "not pinned in quality-gates.yml or ci.yml"; fi

skip pinact "runs in CI only (needs a release binary and a token)"

if [ -f scripts/check-extra.sh ]; then gate "check-extra" bash scripts/check-extra.sh; fi

echo
if [ "${#failed[@]}" -gt 0 ]; then
  echo "FAILED (${#failed[@]} of $ran): ${failed[*]}"
  exit 1
fi
echo "all $ran gates passed"
