#!/usr/bin/env bash
# SessionStart hook for plugin installs: prints core.md, and default.md with Brief's rules,
# so Claude Code adds them to the session. Brief is left out when the config file says
# default=off. Does nothing when clone-and-link is set up (~/.claude/lenses exists), because
# ~/.claude/CLAUDE.md already imports both files there; loading them twice would duplicate.
set -eu

[ -e "$HOME/.claude/lenses" ] && exit 0

ROOT="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/lenses/config"

# Same parsing as load_brief in link.sh (and the /lenses skill); keep the three in step.
brief=on
if [ -f "$CONFIG" ]; then
  line="$(grep -E '^[[:space:]]*default[[:space:]]*=' "$CONFIG" | tail -n 1 || true)"
  val="$(printf '%s' "${line#*=}" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')"
  [ "$val" = off ] && brief=off
fi

cat "$ROOT/core.md"
if [ "$brief" = on ]; then
  echo
  # Hook output doesn't follow @imports, so put the imported Brief skill in place of the line.
  while IFS= read -r l || [ -n "$l" ]; do
    case "$l" in
      @skills/*) cat "$ROOT/${l#@}" ;;
      *) printf '%s\n' "$l" ;;
    esac
  done < "$ROOT/default.md"
fi
exit 0
