#!/usr/bin/env bash
# Regenerate the terraform-docs sections in every module README.
# The terraform-docs image is the TFDOCS_IMAGE value in the CI workflow, so there is one pin.
# Usage: bash scripts/docs.sh
set -euo pipefail
cd "$(dirname "$0")/.."
img="${TFDOCS_IMAGE:-$(sed -n 's/^ *TFDOCS_IMAGE: *//p' .github/workflows/ci.yml | head -n1)}"
[ -n "$img" ] || { echo "TFDOCS_IMAGE not found in .github/workflows/ci.yml"; exit 1; }
for d in modules/*/; do
  docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" -w /work "$img" --config .terraform-docs.yml "${d%/}"
done
