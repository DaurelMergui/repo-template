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
fresh; expect 2 "unknown agent" -- bash scripts/setup.sh --flavour none --name x --owner o --no-labels --agents vim
fresh; expect 2 "unknown conventions" -- bash scripts/setup.sh --flavour none --name x --owner o --no-labels --conventions nope
fresh; expect 0 "node-docker" -- bash scripts/setup.sh --flavour node-docker --name smoke-node --owner DaurelMergui --no-labels --yes
  test ! -d flavours && test ! -d docs/template-decisions && grep -q '"name": "smoke-node"' package.json && ! grep -rq '@OWNER' .github/CODEOWNERS && echo "ok   node-docker result" || { echo "FAIL node-docker result"; fails=1; }
  expect 2 "second run refuses" -- bash scripts/setup.sh --flavour none --name x --owner o --no-labels
fresh; expect 0 "python-docker" -- bash scripts/setup.sh --flavour python-docker --name smoke-py --owner DaurelMergui --no-labels --yes
  test -f pyproject.toml && test ! -d flavours && echo "ok   python-docker result" || { echo "FAIL python result"; fails=1; }
fresh; expect 0 "go-docker" -- bash scripts/setup.sh --flavour go-docker --name smoke-go --owner DaurelMergui --no-labels --yes
  test -f go.mod && test ! -d flavours && head -1 go.mod | grep -q '^module github.com/DaurelMergui/smoke-go$' && ! grep -rq 'OWNER/PROJECT' --include='*.go' --include=go.mod . && grep -q smoke-go cmd/app/main.go && echo "ok   go-docker result" || { echo "FAIL go-docker result"; fails=1; }
fresh; expect 0 "terraform" -- bash scripts/setup.sh --flavour terraform --name smoke-tf --owner DaurelMergui --no-labels --yes
  test -f .terraform-version && test -f envs/dev/main.tf && test ! -d flavours && test ! -f Dockerfile && grep -q terraform .github/dependabot.yml && ! grep -q docker .github/dependabot.yml && echo "ok   terraform result" || { echo "FAIL terraform result"; fails=1; }
fresh; expect 0 "none" -- bash scripts/setup.sh --flavour none --name smoke-none --owner DaurelMergui --no-labels --yes
  test ! -d flavours && test ! -f Dockerfile && ! grep -q flavours .github/dependabot.yml && grep -q github-actions .github/dependabot.yml && head -1 README.md | grep -q '^# smoke-none$' && echo "ok   none result" || { echo "FAIL none result"; fails=1; }
fresh; expect 0 "agents + hermes conventions" -- bash scripts/setup.sh --flavour none --name smoke-ag --owner DaurelMergui --no-labels --yes --agents claude,copilot,cursor,gemini --conventions hermes
  if [ "$(cat CLAUDE.md)" = "@AGENTS.md" ] && [ -f .github/copilot-instructions.md ] && [ -f .cursor/rules/agents.mdc ] && [ -f GEMINI.md ]      && grep -q 'Operator conventions (Hermes)' AGENTS.md && grep -q 'agent:zeus' .github/labels.extra.yml      && [ ! -d docs/conventions ] && bash scripts/sync-agents.sh --check >/dev/null; then echo "ok   agents + conventions result"; else echo "FAIL agents + conventions result"; fails=1; fi
fresh; bash scripts/setup.sh --flavour none --name smoke-gen --owner DaurelMergui --no-labels --yes >/dev/null
  if ! grep -q 'agent:' AGENTS.md && ! grep -q 'Hermes' AGENTS.md && [ ! -f .github/labels.extra.yml ] && [ ! -f CLAUDE.md ]; then echo "ok   generic default has no operator content or agent files"; else echo "FAIL generic default"; fails=1; fi
exit $fails
