#!/usr/bin/env bash
# Create or update the labels in .github/labels.yml (and .github/labels.extra.yml if present) on the current repo (GitHub or Gitea). Needs python3.
set -euo pipefail
python3 - <<'PY' | while IFS=$'\t' read -r name color desc; do
import os, re
for path in (".github/labels.yml", ".github/labels.extra.yml"):
    if not os.path.exists(path):
        continue
    for line in open(path):
        m = re.match(r'- \{name: "?([^",]+)"?, color: ([0-9a-f]{6}), description: (.*)\}', line.strip())
        if m:
            print("\t".join(m.groups()))
PY
  python3 scripts/forge.py label-set "$name" "$color" "$desc" </dev/null
done
