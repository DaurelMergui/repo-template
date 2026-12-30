#!/usr/bin/env bash
# Apply repo settings the standard expects (merged PR branches are deleted automatically).
# Usage: bash scripts/repo-settings.sh [owner/repo]. Run once per repo, with admin rights on it. GitHub or Gitea.
set -euo pipefail
python3 "$(dirname "$0")/forge.py" repo-settings "$@"
