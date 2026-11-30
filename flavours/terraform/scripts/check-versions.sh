#!/usr/bin/env bash
# Fail when .terraform-version (what CI installs) is not inside every required_version constraint.
# CI reads .terraform-version, so it is the single pin; the constraints only bound it.
# Usage: bash scripts/check-versions.sh
set -euo pipefail
cd "$(dirname "$0")/.."

pin=$(tr -d '[:space:]' < .terraform-version)
[ -n "$pin" ] || { echo "FAIL: .terraform-version is empty"; exit 1; }
pin_mm=$(echo "$pin" | sed -E 's/^([0-9]+\.[0-9]+).*/\1/')
printf '%-34s %s\n' ".terraform-version" "$pin"

status=0
while read -r f; do
  want=$(sed -n 's/.*required_version *= *"~> *\([0-9]*\.[0-9]*\)".*/\1/p' "$f" | head -n1)
  printf '%-34s ~> %s\n' "$f" "${want:-?}"
  if [ -z "$want" ]; then echo "FAIL: $f needs a required_version of the form \"~> X.Y\""; status=1
  elif [ "$want" != "$pin_mm" ]; then echo "FAIL: $f allows ~> $want but .terraform-version is $pin"; status=1; fi
done < <(grep -rl 'required_version' --include=versions.tf modules envs)
[ "$status" -eq 0 ] && echo "versions agree"
exit "$status"
