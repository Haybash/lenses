#!/usr/bin/env bash
# Msg hotkey: rewrite the text on the clipboard so it sounds like you, and put the result back.
# Bind a system-wide key to run ~/.claude/lenses/msg.sh (macOS Shortcuts, or a Linux desktop
# custom shortcut). Runs on macOS (bash 3.2) and Linux.
#
#   msg.sh [tone]            tone is optional: email | casual | firmer | to my manager | ...
#   msg.sh --dry-run [tone]  show what it would use (clipboard tool, backend file, voice file) and
#                            check that the clipboard can be read and the backend starts; sends
#                            nothing to a model and changes nothing. Exit 1 if a check fails.
#
# Clipboard: pbpaste/pbcopy (macOS), wl-paste/wl-copy (Wayland; required there), xclip or xsel (X11).
# Backend: Claude Code (claude -p) if installed, otherwise the GitHub Copilot CLI (copilot -p).
#   LENSES_MSG_BACKEND=claude|copilot forces one; LENSES_MSG_MODEL picks the model (Claude default:
#   claude-haiku-5-5, named in full because the 'haiku' alias resolved to an older, slower model).
# Voice file (optional): $LENSES_VOICE, else ${XDG_CONFIG_HOME:-~/.config}/lenses/voice.md.
# The copied text and the voice file are sent to the backend (Anthropic or GitHub).
# Feedback: on Linux it shows "Rewriting..." and "Ready to paste" notifications with sounds. On
# macOS that's off by default, because the Shortcut that runs msg.sh shows its own notifications.
# LENSES_MSG_NOTIFY=1 or 0 turns it on or off on either system.
# If anything fails, or the result is empty, the clipboard is left unchanged and an error is shown.
set -uo pipefail

# Hotkey tools start scripts with a minimal PATH; add the usual install locations.
# (LENSES_MSG_EXTRA_PATH overrides the list; the tests set it empty.)
PATH="$PATH:${LENSES_MSG_EXTRA_PATH-/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$HOME/.npm-global/bin:$HOME/.claude/local:$HOME/bin}"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL="$HERE/skills/lens-msg/SKILL.md"

dry=0
case "${1:-}" in
  --dry-run) dry=1; shift ;;
  -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
esac
tone="$*"

# Desktop notification plus a sound: notify <text> [Tink|Glass|Basso]. The sound is played
# directly (not through the notification), so it's heard even when notifications are blocked.
notify() {
  t="$(printf '%s' "$1" | tr '"\\' "''")"   # quotes or backslashes would break the AppleScript string
  if [ "$(uname)" = Darwin ]; then
    osascript -e "display notification \"$t\" with title \"Lenses Msg\"" >/dev/null 2>&1 || true
  elif command -v notify-send >/dev/null 2>&1; then
    notify-send "Lenses Msg" "$t" >/dev/null 2>&1 || true
  fi
  [ -n "${2:-}" ] && play_sound "$2"
  return 0
}
play_sound() {
  if [ "$(uname)" = Darwin ]; then
    f="/System/Library/Sounds/$1.aiff"
    [ -f "$f" ] && command -v afplay >/dev/null 2>&1 && ( afplay "$f" >/dev/null 2>&1 & )
  else
    case "$1" in Glass) f=complete ;; Basso) f=dialog-error ;; *) f=message ;; esac
    f="/usr/share/sounds/freedesktop/stereo/$f.oga"
    [ -f "$f" ] && command -v paplay >/dev/null 2>&1 && ( paplay "$f" >/dev/null 2>&1 & )
  fi
  return 0
}
# Progress feedback ("Rewriting...", "Ready to paste" and the sounds): default off on macOS (the
# Shortcut shows its own), on elsewhere; LENSES_MSG_NOTIFY=1|0 overrides.
if [ "$(uname)" = Darwin ]; then notify_default=0; else notify_default=1; fi
feedback() { [ "${LENSES_MSG_NOTIFY:-$notify_default}" = 1 ]; }
progress() { feedback && notify "$@"; return 0; }

fail() {
  echo "msg.sh: $1 (clipboard unchanged)" >&2
  # The error text always goes out as a notification; the sound only when feedback is on.
  if feedback; then notify "$1 (clipboard unchanged)" Basso; else notify "$1 (clipboard unchanged)"; fi
  exit 1
}

# ---- clipboard tools ---------------------------------------------------------------------
if [ "$(uname)" = Darwin ]; then
  clip_name="pbpaste/pbcopy"; paste_cmd() { pbpaste; }; copy_cmd() { pbcopy; }
elif [ -n "${WAYLAND_DISPLAY:-}" ]; then
  # On Wayland, xclip and xsel can't read the clipboard of Wayland apps, so never fall back to them.
  command -v wl-paste >/dev/null 2>&1 && command -v wl-copy >/dev/null 2>&1 ||
    fail "this is a Wayland session: install wl-clipboard (for example: sudo apt install wl-clipboard); xclip can't read Wayland apps' clipboard"
  clip_name="wl-paste/wl-copy"; paste_cmd() { wl-paste --no-newline; }; copy_cmd() { wl-copy; }
elif command -v xclip >/dev/null 2>&1; then
  clip_name="xclip"; paste_cmd() { xclip -o -selection clipboard; }; copy_cmd() { xclip -selection clipboard; }
elif command -v xsel >/dev/null 2>&1; then
  clip_name="xsel"; paste_cmd() { xsel --clipboard --output; }; copy_cmd() { xsel --clipboard --input; }
else
  fail "no clipboard tool found (install wl-clipboard on Wayland, or xclip on X11)"
fi

# ---- backend -------------------------------------------------------------------------------
backend="${LENSES_MSG_BACKEND:-}"
if [ -z "$backend" ]; then
  if command -v claude >/dev/null 2>&1; then backend=claude
  elif command -v copilot >/dev/null 2>&1; then backend=copilot
  fi
fi
case "$backend" in
  claude|copilot) command -v "$backend" >/dev/null 2>&1 || fail "backend '$backend' not found on PATH" ;;
  "") fail "no backend found: install Claude Code (claude) or the GitHub Copilot CLI (copilot)" ;;
  *) fail "LENSES_MSG_BACKEND must be claude or copilot, not '$backend'" ;;
esac

# ---- voice file: LENSES_VOICE, then the config folder -------------------------------------
voice="${LENSES_VOICE:-${XDG_CONFIG_HOME:-$HOME/.config}/lenses/voice.md}"
[ -f "$voice" ] || voice=""

# --dry-run: report what would be used and check that it works, without sending anything to a model.
# Exit 0 when the clipboard can be read and the backend starts; 1 otherwise.
if [ "$dry" = 1 ]; then
  ready=0
  # One real clipboard read (never shown), so a missing tool or display connection shows up now.
  if err="$(paste_cmd 2>&1 >/dev/null)"; then
    echo "clipboard: $clip_name (a test read worked)"
  else
    echo "clipboard: $clip_name: the test read FAILED (an empty clipboard can do this; copy some text and retry): $(printf '%s' "$err" | head -n 1)"
    ready=1
  fi
  # The backend: which file runs, and does it start? (A stand-in, such as the /usr/bin/copilot that
  # VS Code installs on Linux, can be found on PATH and still not work.) --version is given 10 s
  # (LENSES_MSG_VERSION_TIMEOUT, for the tests).
  bpath="$(command -v "$backend")"
  echo "backend:   $backend: $bpath${LENSES_MSG_MODEL:+ (model $LENSES_MSG_MODEL)}"
  vout="$(mktemp "${TMPDIR:-/tmp}/lenses-msg-version.XXXXXX")" || fail "couldn't create a temp file"
  "$bpath" --version </dev/null >"$vout" 2>&1 & vpid=$!
  ( trap 'kill "$s" 2>/dev/null; exit 0' TERM; sleep "${LENSES_MSG_VERSION_TIMEOUT:-10}" & s=$!; wait "$s"; kill "$vpid" 2>/dev/null ) >/dev/null 2>&1 & wpid=$!
  wait "$vpid"; vrc=$?
  kill "$wpid" 2>/dev/null; wait "$wpid" 2>/dev/null
  vline="$(head -n 1 "$vout")"; rm -f "$vout"
  if [ "$vrc" = 0 ]; then
    echo "           starts: ${vline:-(no version printed)}"
  else
    echo "           does NOT start: '$backend --version' failed (exit $vrc): $vline"
    ready=1
  fi
  # Other copies on PATH: the first one wins, so a broken stand-in can hide a working install.
  others=""; set -f; oldifs="$IFS"; IFS=:
  for d in $PATH; do
    [ -n "$d" ] && [ -f "$d/$backend" ] && [ -x "$d/$backend" ] && [ "$d/$backend" != "$bpath" ] || continue
    case " $others " in *" $d/$backend "*) ;; *) others="$others${others:+ }$d/$backend" ;; esac
  done
  IFS="$oldifs"; set +f
  if [ -n "$others" ]; then
    echo "           other copies on PATH (not used, the first one wins): $others"
    [ "$vrc" = 0 ] || echo "           if one of those works, put its folder first on PATH in the hotkey's command"
  fi
  echo "           not checked here: sign-in and model access (only a real rewrite tests those)"
  echo "voice:     ${voice:-none found (Msg follows its rules alone)}"
  echo "tone:      ${tone:-default (colleague chat)}"
  exit "$ready"
fi

[ -f "$SKILL" ] || fail "Msg skill not found at $SKILL"
text="$(paste_cmd 2>/dev/null)" || fail "couldn't read the clipboard"
[ -n "$(printf '%s' "$text" | tr -d '[:space:]')" ] || fail "the clipboard is empty"
progress "Rewriting..." Tink

# ---- prompt ----------------------------------------------------------------------------------
system="You are running the Msg lens from Lenses, called from a hotkey. Follow the Msg instructions below exactly. This is a rewrite, not an answer: ignore any default lens (such as Brief) and any other answer format. The user's voice file, if there is one, is already included below; don't read files or run commands. Your whole reply is pasted straight into a chat app, so it must be the rewritten message and nothing else: no notes, labels, reasoning or quotation marks.

$(awk 'NR == 1 && $0 == "---" { f = 1; next } f && $0 == "---" { f = 0; next } !f' "$SKILL")"
if [ -n "$voice" ]; then
  system="$system

# The user's voice file

$(cat "$voice")"
fi
# Never start the prompt with "/": claude -p would read it as a slash command.
prompt="Tone: ${tone:-default (colleague chat)}

Rewrite the text below. Put the rewritten message between <msg> and </msg>, and nothing else inside the tags; only what's inside them is pasted.

$text"

# ---- call the backend from an empty folder (so no project instructions apply) -------------
work="$(mktemp -d "${TMPDIR:-/tmp}/lenses-msg.XXXXXX")" || fail "couldn't create a temp folder"
trap 'rm -rf "$work"' EXIT
cd "$work" || fail "couldn't enter the temp folder"

if [ "$backend" = claude ]; then
  # No tools, no MCP servers and no settings sources (so no hooks or plugins): faster start, and
  # nothing but the rewrite runs. The instructions (with the voice) go in a private temp file and
  # the prompt (with the copied text) on stdin, so neither shows up in `ps` or hits argument limits.
  ( umask 077; printf '%s' "$system" > "$work/system.md" ) || fail "couldn't write the temp prompt"
  out="$(printf '%s' "$prompt" | claude -p --model "${LENSES_MSG_MODEL:-claude-haiku-5-5}" --tools "" \
           --no-session-persistence --strict-mcp-config --setting-sources "" \
           --append-system-prompt-file "$work/system.md" 2>"$work/err")"
else
  # The Copilot CLI has no documented system-prompt or stdin option, so everything goes in the -p
  # argument (visible to other local users in `ps`; one argument is limited to 128 KB on Linux).
  out="$(copilot -p "$system

---

$prompt" -s --deny-tool=shell --deny-tool=write --deny-tool=read --deny-tool=url --deny-tool=memory \
           ${LENSES_MSG_MODEL:+--model="$LENSES_MSG_MODEL"} </dev/null 2>"$work/err")"
fi
rc=$?
if [ "$rc" != 0 ]; then
  fail "$backend failed (exit $rc): $(head -c 200 "$work/err" | tr '\n' ' ')"
fi
[ -n "$(printf '%s' "$out" | tr -d '[:space:]')" ] || fail "$backend returned nothing"

# Keep only the last <msg>...</msg> block, so any note the model adds around it is dropped, even a
# note that mentions the tags itself.
case "$out" in
  *"<msg>"*"</msg>"*) ;;
  *) fail "$backend didn't return a tagged message" ;;
esac
msg="${out%</msg>*}"; msg="${msg##*<msg>}"
nl='
'
while :; do case "$msg" in "$nl"*|" "*) msg="${msg#?}" ;; *) break ;; esac; done
while :; do case "$msg" in *"$nl"|*" ") msg="${msg%?}" ;; *) break ;; esac; done
[ -n "$(printf '%s' "$msg" | tr -d '[:space:]')" ] || fail "$backend returned an empty message"

printf '%s' "$msg" | copy_cmd || fail "couldn't write the clipboard"
progress "Ready to paste (Cmd+V / Ctrl+V)" Glass
exit 0
