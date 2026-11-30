#!/usr/bin/env bash
# Fail when the Go version in go.mod and the Dockerfile builder image disagree.
# Dependabot bumps the Dockerfile image and go.mod separately, so one can drift.
# CI installs Go from go.mod (setup-go go-version-file), so go.mod is the CI source of truth.
# Usage: bash scripts/check-versions.sh
set -euo pipefail
cd "$(dirname "$0")/.."

go_mod=$(sed -n 's/^go \([0-9]*\.[0-9]*\).*/\1/p' go.mod | head -n1)
go_docker=$(sed -n 's/^FROM golang:\([0-9]*\.[0-9]*\).*/\1/p' Dockerfile | head -n1)

printf '%-26s %s\n' "go.mod go directive" "$go_mod" "Dockerfile golang image" "$go_docker"
[ -n "$go_mod" ] && [ -n "$go_docker" ] || { echo "FAIL: a version could not be read"; exit 1; }
[ "$go_mod" = "$go_docker" ] || { echo "FAIL: go.mod ($go_mod) does not match the Dockerfile ($go_docker)"; exit 1; }
echo "versions agree"
