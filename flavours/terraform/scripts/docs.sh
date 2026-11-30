#!/usr/bin/env bash
# Regenerate the terraform-docs sections in every module README.
# The terraform-docs image is read from the CI workflow, so there is one pin.
# Usage: bash scripts/docs.sh
set -euo pipefail
cd "$(dirname "$0")/.."
img=$(grep -hoE 'quay.io/terraform-docs/terraform-docs[:@][A-Za-z0-9._:@-]+' .github/workflows/ci.yml | head -n1)
[ -n "$img" ] || { echo "terraform-docs image not found in .github/workflows/ci.yml"; exit 1; }
for d in modules/*/; do
  docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" -w /work "$img" --config .terraform-docs.yml "${d%/}"
done
