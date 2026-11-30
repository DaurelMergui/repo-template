#!/usr/bin/env bash
# Tests for scripts/sync-agents.sh. Usage: bash .github/template-tests/agents.sh <template-root>. Template-only; init.sh removes it.
set -u
T="$1"; fails=0
W=$(mktemp -d); (cd "$T" && tar --exclude=.git -cf - .) | tar -xf - -C "$W"; cd "$W"
t() { # t <desc> <want-exit> <cmd...>
  desc=$1; want=$2; shift 2
  out=$("$@" 2>&1); got=$?
  if [ "$got" = "$want" ]; then echo "ok   $desc (exit $got)"; else echo "FAIL $desc: exit $got, want $want"; echo "$out"; fails=1; fi
}
t "check with no agent files passes" 0 bash scripts/sync-agents.sh --check
t "unknown option" 2 bash scripts/sync-agents.sh --nope
t "unknown agent" 2 bash scripts/sync-agents.sh --add vim
t "--add needs a list" 2 bash scripts/sync-agents.sh --add
t "add all four" 0 bash scripts/sync-agents.sh --add claude,copilot,cursor,gemini
t "check passes after add" 0 bash scripts/sync-agents.sh --check
[ "$(cat CLAUDE.md)" = "@AGENTS.md" ] && echo "ok   claude is a pointer" || { echo "FAIL claude pointer"; fails=1; }
grep -q 'do not edit' GEMINI.md && grep -q 'alwaysApply: true' .cursor/rules/agents.mdc && echo "ok   markers present" || { echo "FAIL markers"; fails=1; }
printf '\n- New rule added by the adopter.\n' >> AGENTS.md
t "check fails when AGENTS.md changed" 1 bash scripts/sync-agents.sh --check
t "sync regenerates" 0 bash scripts/sync-agents.sh
t "check passes after sync" 0 bash scripts/sync-agents.sh --check
grep -q 'New rule added by the adopter' .github/copilot-instructions.md && echo "ok   change propagated" || { echo "FAIL propagation"; fails=1; }
echo "hand edit" >> GEMINI.md
t "check fails on hand-edited copy" 1 bash scripts/sync-agents.sh --check
bash scripts/sync-agents.sh >/dev/null
sed -i 's/$/\r/' AGENTS.md
bash scripts/sync-agents.sh >/dev/null
t "CRLF AGENTS.md still checks clean" 0 bash scripts/sync-agents.sh --check
rm -f GEMINI.md
t "a deleted agent file is ignored, not recreated" 0 bash scripts/sync-agents.sh --check
[ ! -f GEMINI.md ] && echo "ok   not recreated" || { echo "FAIL recreated"; fails=1; }
exit $fails
