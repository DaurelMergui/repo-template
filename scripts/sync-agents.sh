#!/usr/bin/env bash
# Keep tool-specific agent files in step with AGENTS.md (ADR 0005).
# Usage: bash scripts/sync-agents.sh            regenerate the agent files that already exist
#        bash scripts/sync-agents.sh --add <a>[,<b>]   create agent files (claude, copilot, cursor, gemini)
#        bash scripts/sync-agents.sh --check    exit 1 when an existing agent file is stale
# claude is a pointer (@AGENTS.md); the others are generated copies. Codex and OpenCode read AGENTS.md directly.
# Exit: 0 ok, 1 stale (--check), 2 usage error.
set -euo pipefail

all="claude copilot cursor gemini"
marker='<!-- generated from AGENTS.md by scripts/sync-agents.sh; do not edit -->'

path_of() {
  case "$1" in
    claude) echo "CLAUDE.md" ;;
    copilot) echo ".github/copilot-instructions.md" ;;
    cursor) echo ".cursor/rules/agents.mdc" ;;
    gemini) echo "GEMINI.md" ;;
    *) return 1 ;;
  esac
}

render() {
  case "$1" in
    claude) printf '@AGENTS.md\n' ;;
    copilot|gemini) printf '%s\n\n' "$marker"; tr -d '\r' < AGENTS.md ;;
    cursor)
      printf -- '---\ndescription: Repository rules, generated from AGENTS.md\nalwaysApply: true\n---\n%s\n\n' "$marker"
      tr -d '\r' < AGENTS.md ;;
  esac
}

[ -f AGENTS.md ] || { echo "sync-agents: AGENTS.md not found; run from the repo root" >&2; exit 2; }

mode="sync"; list=""
case "${1:-}" in
  "") ;;
  --check) mode="check" ;;
  --add) mode="add"; list="${2:-}"; [ -n "$list" ] || { echo "sync-agents: --add needs a list (claude,copilot,cursor,gemini)" >&2; exit 2; } ;;
  -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "sync-agents: unknown option: $1" >&2; exit 2 ;;
esac

if [ "$mode" = "add" ]; then
  list=$(echo "$list" | tr ',' ' ')
  for a in $list; do path_of "$a" >/dev/null || { echo "sync-agents: unknown agent: $a (one of: $all)" >&2; exit 2; }; done
else
  list="$all"
fi

stale=0
for a in $list; do
  f=$(path_of "$a")
  case "$mode" in
    add) mkdir -p "$(dirname "$f")"; render "$a" > "$f"; echo "wrote $f" ;;
    sync) [ -f "$f" ] || continue; render "$a" > "$f"; echo "synced $f" ;;
    check)
      [ -f "$f" ] || continue
      if ! diff -q <(render "$a") <(tr -d '\r' < "$f") >/dev/null; then
        echo "stale: $f differs from AGENTS.md; run: bash scripts/sync-agents.sh"; stale=1
      else
        echo "ok: $f"
      fi ;;
  esac
done
exit "$stale"
