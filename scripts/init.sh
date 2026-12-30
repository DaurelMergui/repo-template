#!/usr/bin/env bash
# Usage: bash scripts/init.sh <project-name> [owner]
set -euo pipefail
name="${1:?project name required}"
owner="${2:-$(python3 "$(dirname "$0")/forge.py" whoami)}"
grep -rl -e 'OWNER' -e 'PROJECT' --exclude-dir=.git --exclude-dir=node_modules --exclude=init.sh . | while read -r f; do
  sed -i -e "s/@OWNER/@$owner/g" -e "s/^# PROJECT$/# $name/" "$f"
done
sed -i "s/\"name\": \"project\"/\"name\": \"$name\"/" package.json 2>/dev/null || true
# go-docker: the module path (also written in the Go imports) names the new repo.
if [ -f go.mod ]; then
  grep -rl 'github.com/OWNER/PROJECT' --include='*.go' --include=go.mod . | while read -r f; do
    sed -i "s#github.com/OWNER/PROJECT#github.com/$owner/$name#g" "$f"
  done
fi
rm -rf .github/template-tests .github/dependabot.base.yml docs/conventions docs/template-decisions docs/assets CONTRIBUTING.md CODE_OF_CONDUCT.md
# The template README is the template's own pitch; replace it with a stub for the new project.
printf '# %s

TODO: describe the project.

Built from [repo-template](https://github.com/DaurelMergui/repo-template). See docs/SCAFFOLD-STANDARD.md.
' "$name" > README.md
echo "initialised $name for $owner"
