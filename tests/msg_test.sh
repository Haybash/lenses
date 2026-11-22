#!/usr/bin/env bash
# Tests for msg.sh with stand-in clipboard and backend commands: the real clipboard is never
# touched and no model is called. Runs on macOS (bash 3.2) and Linux. Usage: tests/msg_test.sh [repo-dir]
set -u

R="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)}"
T="$(mktemp -d "${TMPDIR:-/tmp}/lenses-msgtest.XXXXXX")"
trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { echo "PASS $1"; pass=$((pass + 1)); }
bad() { echo "FAIL $1"; fail=$((fail + 1)); [ -f "$T/out" ] && sed 's/^/    /' "$T/out"; }

# Stand-ins. The clipboard is the file $T/clip. A backend records its arguments in $T/args and
# answers according to $T/mode: ok (prints a tagged rewrite), noisy/mentions (notes around it),
# untagged, empty, or fail (exit 1).
B="$T/bin"; mkdir -p "$B"
for c in pbpaste wl-paste xclip xsel; do printf '#!/bin/sh\ncase "$*" in *-i*|*--input*) cat > "%s/clip" ;; *) cat "%s/clip" ;; esac\n' "$T" "$T" > "$B/$c"; done
for c in pbcopy wl-copy; do printf '#!/bin/sh\ncat > "%s/clip"\n' "$T" > "$B/$c"; done
printf '#!/bin/sh\nfor a in "$@"; do printf "%%s\\n" "$a"; done >> "%s/notes"\n' "$T" > "$B/osascript"; cp "$B/osascript" "$B/notify-send"; cp "$B/osascript" "$B/afplay"; cp "$B/osascript" "$B/paplay"
backend_stub() {
  cat > "$B/$1" <<EOF
#!/bin/sh
# argv goes to \$T/argv; argv, the system-prompt file and stdin together go to \$T/args.
for a in "\$@"; do printf '%s\n' "\$a"; done > "$T/argv"
cp "$T/argv" "$T/args"
prev=""; for a in "\$@"; do [ "\$prev" = --append-system-prompt-file ] && { cat "\$a"; echo; } >> "$T/args"; prev="\$a"; done
cat >> "$T/args"
echo "$1" > "$T/called"
case "\$(cat "$T/mode")" in
  ok) printf '<msg>\nCould you check the nightly build?\n</msg>\n' ;;
  noisy) printf 'Pidgin input, so keep it.\n\n<msg>Could you check the nightly build?</msg>\nDone.\n' ;;
  mentions) printf "I'll wrap it in <msg> tags as asked.\n\n<msg>Could you check the nightly build?</msg>\n" ;;
  untagged) printf 'Could you check the nightly build?\n' ;;
  empty) printf '  \n' ;;
  *) echo "boom" >&2; exit 1 ;;
esac
EOF
  chmod +x "$B/$1"
}
backend_stub claude; backend_stub copilot
chmod +x "$B"/*
# PATH for the tests: stand-ins first, then only the basic system tools (no real claude/copilot).
SYS="/usr/bin:/bin:/usr/sbin:/sbin"
run() { env -i HOME="$T/home" PATH="$B:$SYS" LENSES_MSG_EXTRA_PATH= WAYLAND_DISPLAY=wayland-0 TMPDIR="$T" "$@" bash "$R/msg.sh" ${ARGS:-} >"$T/out" 2>&1; }
# Guard: the real backends must be unreachable from the test PATH.
for c in claude copilot; do
  if env -i PATH="$SYS" sh -c "command -v $c" >/dev/null 2>&1; then echo "FAIL a real $c is on the basic system PATH; refusing to run"; exit 1; fi
done
mkdir -p "$T/home"
reset() { printf 'hey can u check the nightly build' > "$T/clip"; echo ok > "$T/mode"; rm -f "$T/args" "$T/argv" "$T/called" "$T/notes"; }

# Success: the rewrite replaces the clipboard; the prompt carries the Msg spec.
reset; run
[ "$(cat "$T/clip")" = "Could you check the nightly build?" ] && ok "rewrite replaces the clipboard" || bad "rewrite replaces the clipboard"
grep -q "Personal message rephrasing" "$T/args" && grep -q "hey can u check the nightly build" "$T/args" && ok "prompt has the Msg spec and the copied text" || bad "prompt content"
mkdir -p "$T/home/.config/lenses"; echo "VOICE-MARKER-ARGV" > "$T/home/.config/lenses/voice.md"
reset; run
if grep -q "VOICE-MARKER-ARGV" "$T/args" && ! grep -q "VOICE-MARKER-ARGV\|hey can u check" "$T/argv"; then
  ok "claude: voice and copied text go via a file and stdin, not the command line"
else
  bad "claude: voice or copied text on the command line"
fi
rm -f "$T/home/.config/lenses/voice.md"
if [ "$(uname)" = Darwin ]; then
  grep -q "Rewriting\|Ready to paste\|Glass" "$T/notes" 2>/dev/null && bad "macOS default: progress feedback should be off" || ok "macOS default: no progress feedback (the Shortcut shows its own)"
else
  grep -q "Rewriting" "$T/notes" && grep -q "Ready to paste" "$T/notes" && ok "Linux default: progress notifications on" || bad "Linux default progress notifications"
fi
reset; run LENSES_MSG_NOTIFY=1
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do grep -q "Glass" "$T/notes" 2>/dev/null && break; sleep 0.1; done  # the sound plays in the background
grep -q "Rewriting" "$T/notes" && grep -q "Ready to paste" "$T/notes" && grep -q "Glass" "$T/notes" && ok "LENSES_MSG_NOTIFY=1: started, ready and sound" || bad "LENSES_MSG_NOTIFY=1"
reset; run LENSES_MSG_NOTIFY=0
grep -q "Rewriting\|Ready to paste\|Glass" "$T/notes" 2>/dev/null && bad "LENSES_MSG_NOTIFY=0 still notifies" || ok "LENSES_MSG_NOTIFY=0 turns progress feedback off"
reset; run
grep -qx -- "--tools" "$T/args" && grep -qx -- "--no-session-persistence" "$T/args" && ok "claude: tools off, no session saved" || bad "claude flags"

# Failures leave the clipboard unchanged.
reset; echo fail > "$T/mode"; run; rc=$?
[ $rc != 0 ] && [ "$(cat "$T/clip")" = "hey can u check the nightly build" ] && ok "backend failure: clipboard unchanged, exit $rc" || bad "backend failure"
grep -q "clipboard unchanged" "$T/notes" && ! grep -q "Ready to paste" "$T/notes" && ok "failure: error notification, no ready notification" || bad "failure notification"
reset; echo empty > "$T/mode"; run; rc=$?
[ $rc != 0 ] && [ "$(cat "$T/clip")" = "hey can u check the nightly build" ] && ok "empty result: clipboard unchanged" || bad "empty result"
reset; echo noisy > "$T/mode"; run
[ "$(cat "$T/clip")" = "Could you check the nightly build?" ] && ok "notes around the tagged message are dropped" || bad "noisy reply"
reset; echo mentions > "$T/mode"; run
[ "$(cat "$T/clip")" = "Could you check the nightly build?" ] && ok "a note that mentions the tags is dropped (last block kept)" || bad "note mentioning the tags"
reset; echo untagged > "$T/mode"; run; rc=$?
[ $rc != 0 ] && [ "$(cat "$T/clip")" = "hey can u check the nightly build" ] && ok "untagged reply: clipboard unchanged" || bad "untagged reply"
reset; printf '   \n' > "$T/clip"; run; rc=$?
[ $rc != 0 ] && [ ! -f "$T/called" ] && ok "empty clipboard: backend not called" || bad "empty clipboard"

# Backend choice.
reset; mv "$B/claude" "$B/claude.off"; run
if [ "$(cat "$T/called" 2>/dev/null)" = copilot ] && grep -qx -- "-s" "$T/args" && grep -qx -- "--deny-tool=shell" "$T/args" && grep -qx -- "--deny-tool=write" "$T/args"; then
  ok "no claude: Copilot CLI used, silent, tools denied"
else
  bad "Copilot CLI fallback"
fi
reset; mv "$B/copilot" "$B/copilot.off"; run; rc=$?
[ $rc != 0 ] && grep -q "no backend found" "$T/out" && [ "$(cat "$T/clip")" = "hey can u check the nightly build" ] && ok "no backend: clear error, clipboard unchanged" || bad "no backend"
mv "$B/claude.off" "$B/claude"; mv "$B/copilot.off" "$B/copilot"
reset; run LENSES_MSG_BACKEND=copilot
[ "$(cat "$T/called" 2>/dev/null)" = copilot ] && ok "LENSES_MSG_BACKEND forces the backend" || bad "LENSES_MSG_BACKEND"

# Tone argument.
reset; ARGS="to my manager" run
grep -q "^Tone: to my manager" "$T/args" && ok "tone passed through" || bad "tone"

# Voice file: missing, then fresh folders via LENSES_VOICE and XDG_CONFIG_HOME (criterion #9).
reset; run
grep -qx "# The user's voice file" "$T/args" && bad "no voice file: no voice section" || ok "no voice file: works without it"
mkdir -p "$T/fresh" "$T/xdg/lenses" "$T/home/.config/lenses"
echo "VOICE-FROM-LENSES_VOICE" > "$T/fresh/voice.md"
echo "VOICE-FROM-XDG" > "$T/xdg/lenses/voice.md"
echo "VOICE-FROM-DEFAULT" > "$T/home/.config/lenses/voice.md"
reset; run LENSES_VOICE="$T/fresh/voice.md" XDG_CONFIG_HOME="$T/xdg"
grep -q "VOICE-FROM-LENSES_VOICE" "$T/args" && ! grep -q "VOICE-FROM-XDG\|VOICE-FROM-DEFAULT" "$T/args" && ok "LENSES_VOICE in a fresh folder is used first" || bad "LENSES_VOICE"
reset; run XDG_CONFIG_HOME="$T/xdg"
grep -q "VOICE-FROM-XDG" "$T/args" && ! grep -q "VOICE-FROM-DEFAULT" "$T/args" && ok "\$XDG_CONFIG_HOME/lenses/voice.md used next" || bad "XDG voice"
reset; run
grep -q "VOICE-FROM-DEFAULT" "$T/args" && ok "~/.config/lenses/voice.md used by default" || bad "default voice"

# --dry-run changes nothing.
reset; ARGS="--dry-run" run
[ ! -f "$T/called" ] && [ "$(cat "$T/clip")" = "hey can u check the nightly build" ] && grep -q "^backend:   claude" "$T/out" && ok "--dry-run: reports, calls nothing" || bad "--dry-run"

rm -f "$T/out"
echo "passed $pass, failed $fail"
[ "$fail" = 0 ]
