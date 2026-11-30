#!/usr/bin/env bash
# Tests for scripts/setup.sh. Usage: bash .github/template-tests/setup.sh <template-root>. Template-only; init.sh removes it.
set -u
T="$1"; fails=0
fresh() { W=$(mktemp -d); (cd "$T" && tar --exclude=.git -cf - .) | tar -xf - -C "$W"; cd "$W"; }
expect() { # expect <code> <desc> -- cmd...
  want=$1; desc=$2; shift 3
  out=$("$@" 2>&1 </dev/null); got=$?
  if [ "$got" != "$want" ]; then echo "FAIL ($desc): exit $got, want $want"; echo "$out"; fails=1; else echo "ok   $desc (exit $got)"; fi
}
fresh; expect 2 "no flavour, no tty" -- bash scripts/setup.sh --name x --owner o --no-labels
fresh; expect 2 "no name, no tty" -- bash scripts/setup.sh --flavour none --owner o --no-labels
fresh; expect 2 "unknown flavour" -- bash scripts/setup.sh --flavour nope --name x --owner o --no-labels
fresh; expect 2 "bad name" -- bash scripts/setup.sh --flavour none --name 'a/b;c' --owner o --no-labels
fresh; expect 2 "agents not yet available" -- bash scripts/setup.sh --agents claude
fresh; expect 0 "node-docker" -- bash scripts/setup.sh --flavour node-docker --name smoke-node --owner DaurelMergui --no-labels --yes
  test ! -d flavours && test ! -d docs/template-decisions && grep -q '"name": "smoke-node"' package.json && ! grep -rq '@OWNER' .github/CODEOWNERS && echo "ok   node-docker result" || { echo "FAIL node-docker result"; fails=1; }
  expect 2 "second run refuses" -- bash scripts/setup.sh --flavour none --name x --owner o --no-labels
fresh; expect 0 "python-docker" -- bash scripts/setup.sh --flavour python-docker --name smoke-py --owner DaurelMergui --no-labels --yes
  test -f pyproject.toml && test ! -d flavours && echo "ok   python-docker result" || { echo "FAIL python result"; fails=1; }
fresh; expect 0 "none" -- bash scripts/setup.sh --flavour none --name smoke-none --owner DaurelMergui --no-labels --yes
  test ! -d flavours && test ! -f Dockerfile && ! grep -q flavours .github/dependabot.yml && grep -q github-actions .github/dependabot.yml && head -1 README.md | grep -q '^# smoke-none$' && echo "ok   none result" || { echo "FAIL none result"; fails=1; }
exit $fails
