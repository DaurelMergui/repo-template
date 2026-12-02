#!/usr/bin/env bash
# One-time setup for a repo made from this template (ADR 0004).
# Usage: bash scripts/setup.sh [--flavour <name|none>] [--name <project>] [--owner <github-user>]
#                              [--agents claude,copilot,cursor,gemini|none] [--conventions hermes|none]
#                              [--no-labels] [--yes]
# Prompts for missing values when a terminal is attached. With no terminal, a missing
# required value is a usage error: setup never guesses.
# Exit: 0 done, 1 a step failed, 2 usage error or already set up.
set -euo pipefail

usage() { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; }
die() { echo "setup: $*" >&2; exit 2; }

flavour="" name="" owner="" agents="" conventions="" labels=1 yes=0
while [ $# -gt 0 ]; do
  case "$1" in
    --flavour) flavour="${2:?--flavour needs a value}"; shift 2 ;;
    --name) name="${2:?--name needs a value}"; shift 2 ;;
    --owner) owner="${2:?--owner needs a value}"; shift 2 ;;
    --no-labels) labels=0; shift ;;
    --yes|-y) yes=1; shift ;;
    --agents) agents="${2:?--agents needs a value}"; shift 2 ;;
    --conventions) conventions="${2:?--conventions needs a value}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
done

[ -d flavours ] || die "already set up (flavours/ is gone). Run from the repo root of a fresh copy of the template."
[ -x "$(command -v git)" ] || die "git is required"

interactive=0
if [ -t 0 ] && [ -t 1 ]; then interactive=1; fi

available=$(cd flavours && printf '%s ' *)

ask() { # ask <prompt> <default>
  local reply
  read -r -p "$1${2:+ [$2]}: " reply || true
  echo "${reply:-$2}"
}

if [ -z "$flavour" ]; then
  [ "$interactive" = 1 ] || die "--flavour is required without a terminal (one of: ${available}none)"
  flavour=$(ask "Flavour (${available}none)" "none")
fi
if [ -z "$name" ]; then
  [ "$interactive" = 1 ] || die "--name is required without a terminal"
  name=$(ask "Project name" "$(basename "$PWD")")
fi

if [ "$flavour" != "none" ] && [ ! -d "flavours/$flavour" ]; then
  die "unknown flavour: $flavour (available: ${available}none)"
fi
if [ -z "$conventions" ]; then
  if [ "$interactive" = 1 ] && [ "$yes" = 0 ]; then
    conventions=$(ask "Conventions (hermes|none)" "none")
  else
    conventions="none"
  fi
fi
if [ "$conventions" != "none" ] && [ ! -d "docs/conventions/$conventions" ]; then
  die "unknown conventions: $conventions (available: $(cd docs/conventions && for d in */; do printf '%s ' "${d%/}"; done)none)"
fi
if [ -z "$agents" ]; then
  if [ "$interactive" = 1 ] && [ "$yes" = 0 ]; then
    agents=$(ask "Agent files besides AGENTS.md (claude,copilot,cursor,gemini|none)" "none")
  else
    agents="none"
  fi
fi
if [ "$agents" != "none" ]; then
  for a in $(echo "$agents" | tr ',' ' '); do
    case "$a" in claude|copilot|cursor|gemini) ;; *) die "unknown agent: $a (one of: claude, copilot, cursor, gemini, none)" ;; esac
  done
fi
# The name lands in sed expressions and package.json; keep it to a safe charset.
printf '%s' "$name" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._-]*$' || die "invalid project name: $name (letters, digits, . _ - only)"

if [ -z "$owner" ]; then
  owner=$(gh api user --jq .login 2>/dev/null || true)
  if [ -z "$owner" ]; then
    [ "$interactive" = 1 ] || die "--owner is required when gh is not signed in"
    owner=$(ask "GitHub owner" "")
  fi
fi
printf '%s' "$owner" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9-]*$' || die "invalid owner: $owner"

echo "Setting up: flavour=$flavour name=$name owner=$owner conventions=$conventions agents=$agents labels=$([ "$labels" = 1 ] && echo yes || echo no)"
if [ "$interactive" = 1 ] && [ "$yes" = 0 ]; then
  [ "$(ask "Continue? (y/n)" "y")" = "y" ] || { echo "aborted"; exit 1; }
fi

here="$(cd "$(dirname "$0")" && pwd)"
if [ "$flavour" = "none" ]; then
  rm -rf flavours
  # Keep only the base entries (actions, lint pip, devcontainer); the rest point at flavour folders that do not exist.
  sed -i -e '/package-ecosystem: npm/,$d' -e '1{/^# Template repo only/d}' .github/dependabot.yml
  echo "no flavour; flavours/ removed, dependabot.yml trimmed to the base entries"
else
  bash "$here/apply-flavour.sh" "$flavour"
fi
if [ "$conventions" != "none" ]; then
  c="docs/conventions/$conventions"
  [ -f "$c/AGENTS.addendum.md" ] && cat "$c/AGENTS.addendum.md" >> AGENTS.md
  [ -f "$c/labels.extra.yml" ] && cp "$c/labels.extra.yml" .github/labels.extra.yml
  echo "applied conventions: $conventions"
fi
bash "$here/init.sh" "$name" "$owner"
if [ "$agents" != "none" ]; then
  bash "$here/sync-agents.sh" --add "$agents"
fi

if [ "$labels" = 1 ]; then
  if gh repo view >/dev/null 2>&1; then
    bash "$here/sync-labels.sh"
  else
    echo "setup: no GitHub repo for this folder; skipped labels. Run scripts/sync-labels.sh after pushing." >&2
  fi
fi

echo "done. Next: fill in GLOSSARY.md, record the first ADRs, push, and run scripts/repo-settings.sh."
