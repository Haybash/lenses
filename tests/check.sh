#!/usr/bin/env bash
# File checks for the Lenses repo. Runs on macOS (bash 3.2) and Linux.
#
#   tests/check.sh          all checks, including the link.sh regression tests
#   tests/check.sh --quick  skip the link.sh regression tests
#
# Exit 0 when everything passes, 1 otherwise.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SKILLS="$REPO/skills"
quick=0
case "${1:-}" in
  --quick) quick=1 ;;
  -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  "") ;;
  *) echo "unknown option: $1 (try --help)" >&2; exit 2 ;;
esac

fails=0
pass() { echo "PASS $1"; }
fail() { echo "FAIL $1"; fails=$((fails + 1)); }
note() { echo "SKIP $1"; }

# Frontmatter value of a key (first match), with surrounding quotes removed.
fm_raw() { awk -v k="$2" 'NR == 1 && $0 == "---" { f = 1; next } f && $0 == "---" { exit }
  f && index($0, k ":") == 1 { sub("^" k ":[ ]*", ""); print; exit }' "$1"; }
fm() { fm_raw "$1" "$2" | sed -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'\$/\1/"; }

# Names a file lists (lines starting "/name" or "- /name"): between its lens-list markers if it
# has them, otherwise in its first fenced code block.
listed() {
  if grep -q '^<!-- lens-list' "$1"; then
    awk '/^<!-- lens-list/ { f = 1; next } /^<!-- \/lens-list -->/ { f = 0 } f' "$1"
  else
    awk '/^```/ { if (f) exit; f = 1; next } f' "$1"
  fi | grep -oE '^(- )?/[a-z][a-z0-9-]*' | sed 's/^- //; s/^\///' | sort
}

# ---- lens skills ------------------------------------------------------------------
lenses=""      # every lens folder (all skills except the /lenses quick reference)
for dir in "$SKILLS"/*/; do
  [ -d "$dir" ] || continue
  name="$(basename "$dir")"; f="$dir/SKILL.md"
  if [ ! -f "$f" ]; then fail "skills/$name has no SKILL.md"; continue; fi
  [ "$name" = lenses ] || lenses="$lenses$name
"
  if [ "$(head -n 1 "$f")" != "---" ]; then fail "$name: no frontmatter"; continue; fi
  [ "$(fm "$f" name)" = "$name" ] && pass "$name: name matches folder" || fail "$name: frontmatter name '$(fm "$f" name)' != folder '$name'"
  case "$(fm "$f" description)" in
    "Lens · "*) pass "$name: description starts with 'Lens ·'" ;;
    *) fail "$name: description must start with 'Lens · '" ;;
  esac
  [ "$(fm "$f" disable-model-invocation)" = true ] && pass "$name: disable-model-invocation: true" || fail "$name: disable-model-invocation must be true"
  # An unquoted ": " inside a value breaks YAML, and the skill then loads with no metadata.
  for key in description argument-hint; do
    raw="$(fm_raw "$f" "$key")"
    case "$raw" in
      \"*|\'*|"") ;;
      *": "*) fail "$name: unquoted ': ' in $key breaks YAML; quote the value" ;;
    esac
  done
done
lenses="$(printf '%s' "$lenses" | sort)"
[ -n "$lenses" ] || fail "no lens skills found in skills/"

# ---- /lens-plain and /lenses list every lens --------------------------------------------
compare_list() {  # file, expected names, label
  if [ ! -f "$1" ]; then fail "$3: $1 missing"; return; fi
  got="$(listed "$1")"
  missing="$(comm -23 <(printf '%s\n' "$2") <(printf '%s\n' "$got") | tr '\n' ' ')"
  extra="$(comm -13 <(printf '%s\n' "$2") <(printf '%s\n' "$got") | tr '\n' ' ')"
  if [ -z "${missing// /}" ] && [ -z "${extra// /}" ]; then pass "$3 lists every lens"
  else fail "$3: missing [${missing% }] extra [${extra% }]"; fi
}
compare_list "$SKILLS/lens-plain/SKILL.md" "$(printf '%s\n' "$lenses" | grep -vx lens-plain)" "/lens-plain"
compare_list "$SKILLS/lenses/SKILL.md" "$lenses" "/lenses"

# /lenses with an unknown name: its "Lenses: ..." line lists every lens (except lenses itself).
got="$(grep -o 'No lens called.*Lenses: [^.]*\.' "$SKILLS/lenses/SKILL.md" | sed 's/.*Lenses: //; s/\.$//' | tr -d ' ' | tr ',' '\n' | sort | tr '\n' ' ')"
want="$(printf '%s\n' "$lenses" | sort | tr '\n' ' ')"
[ -n "$got" ] && [ "$got" = "$want" ] && pass "/lenses unknown-name reply lists every lens" ||
  fail "/lenses unknown-name reply lists [$got], expected [$want]"

# /lenses modifiers: its table lists exactly the modifiers in core.md.
# (Pulls "+name" out with a second grep: GNU tr reads a set like '`- ' as a reverse range.)
want_mods="$(sed -n '/^## Modifiers/,/^## /p' "$REPO/core.md" | grep -oE '^- `\+[a-z]+`' | grep -oE '\+[a-z]+' | sort | tr '\n' ' ')"
view_mods="$(sed -n '/^## The modifiers view/,$p' "$SKILLS/lenses/SKILL.md" | grep -oE '^\| `\+[a-z]+`' | grep -oE '\+[a-z]+' | sort | tr '\n' ' ')"
[ -n "$want_mods" ] && [ "$want_mods" = "$view_mods" ] && pass "/lenses modifiers lists every modifier in core.md" ||
  fail "/lenses modifiers table [$view_mods] differs from core.md [$want_mods]"

# ---- Msg keeps the original spec word for word ------------------------------------
spec="$REPO/tests/msg-spec-original.md"; msg="$SKILLS/lens-msg/SKILL.md"
if [ -f "$spec" ] && [ -f "$msg" ]; then
  # Spec body: everything after its frontmatter, minus the one blank line that follows it.
  if cmp -s <(awk 'c >= 2 { if (!s && $0 == "") { s = 1; next } s = 1; print } $0 == "---" { c++ }' "$spec") \
            <(awk '/^<!-- BEGIN original spec/ { f = 1; next } /^<!-- END original spec/ { f = 0 } f' "$msg"); then
    pass "msg: original spec unchanged"
  else
    fail "msg: text between the original-spec markers differs from tests/msg-spec-original.md"
  fi
  grep -q '^## Additions' "$msg" && pass "msg: separate additions section" || fail "msg: no '## Additions' section"
else
  fail "msg: SKILL.md or tests/msg-spec-original.md missing"
fi

# ---- README, LICENSE, version -------------------------------------------------------
readme="$REPO/README.md"
missing=""
for l in $lenses; do grep -q "<strong>/$l</strong>" "$readme" || missing="$missing $l"; done
[ -z "$missing" ] && pass "README has a before/after example for every lens" || fail "README: no before/after example for:$missing"
[ -f "$REPO/LICENSE" ] && pass "LICENSE exists" || fail "LICENSE missing"
pv="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$REPO/.claude-plugin/plugin.json" | head -n 1)"
cv="$(sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' "$REPO/CHANGELOG.md" 2>/dev/null | head -n 1)"
[ -n "$pv" ] && [ "$pv" = "$cv" ] && pass "CHANGELOG's latest version matches plugin.json ($pv)" || fail "version mismatch: plugin.json '$pv', CHANGELOG '$cv'"

# ---- No voice file is tracked ----------------------------------------------------
if git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  tracked="$(git -C "$REPO" ls-files | grep -E '(^|/)voice(-raw)?\.md$' || true)"
  [ -z "$tracked" ] && pass "no voice.md or voice-raw.md tracked" || fail "voice file tracked: $tracked"
else
  note "not a git checkout; voice-file tracking check skipped"
fi

# ---- default.md imports resolve -------------------------------------------------------
imports="$(grep -E '^@' "$REPO/default.md" || true)"
[ -n "$imports" ] || fail "default.md imports nothing (expected @skills/lens-brief/SKILL.md)"
for imp in $imports; do
  [ -f "$REPO/${imp#@}" ] && pass "default.md import $imp resolves" || fail "default.md import $imp: file missing"
done

# ---- Write templates referenced by the skill exist ------------------------------------
for t in $(grep -oE 'templates/[a-z-]+\.md' "$SKILLS/lens-write/SKILL.md" | sort -u); do
  [ -f "$SKILLS/lens-write/$t" ] && pass "write: $t exists" || fail "write: $t missing"
done

# ---- Plugin hook ------------------------------------------------------------------------
if [ -f "$REPO/hooks/hooks.json" ]; then
  if command -v jq >/dev/null 2>&1; then
    jq -e . "$REPO/hooks/hooks.json" >/dev/null 2>&1 && pass "hooks/hooks.json is valid JSON" || fail "hooks/hooks.json is not valid JSON"
  fi
  hook="$REPO/hooks/session-start.sh"
  if [ -f "$hook" ] && bash -n "$hook"; then
    h="$(mktemp -d "${TMPDIR:-/tmp}/lenses-hook.XXXXXX")"
    runhook() { HOME="$h" XDG_CONFIG_HOME= CLAUDE_PLUGIN_ROOT="$REPO" bash "$hook"; }
    out="$(runhook)"
    if printf '%s\n' "$out" | grep -q '^# Lenses: core rules' && ! printf '%s\n' "$out" | grep -q '^# Brief$'; then
      pass "hook: plugin install loads core rules only (Brief off by default)"
    else
      fail "hook: plugin install output wrong (no config file)"
    fi
    mkdir -p "$h/.config/lenses"; echo default=on > "$h/.config/lenses/config"
    out="$(runhook)"
    if printf '%s\n' "$out" | grep -q '^# Lenses: core rules' && printf '%s\n' "$out" | grep -q '^# Brief$' &&
       ! printf '%s\n' "$out" | grep -q '^@'; then
      pass "hook: default=on loads core rules and Brief, @import expanded"
    else
      fail "hook: default=on output wrong"
    fi
    mkdir -p "$h/.claude"; ln -s "$REPO" "$h/.claude/lenses"
    [ -z "$(runhook)" ] && pass "hook: silent when clone-and-link is set up" || fail "hook: prints output although ~/.claude/lenses exists"
    rm -rf "$h"
  else
    fail "hooks/session-start.sh missing or broken"
  fi
fi

# ---- Copilot files are not stale ------------------------------------------------------
# Only where Copilot is set up from this clone (a fresh clone, a second clone or a git worktree
# isn't a failure: ~/.claude/lenses points somewhere else there).
if [ ! -f "$REPO/copilot.sh" ]; then
  note "copilot.sh not built yet"
elif [ ! -d "$HOME/.claude/lenses" ] || [ "$(cd "$HOME/.claude/lenses" && pwd -P)" != "$REPO" ]; then
  note "~/.claude/lenses doesn't point to this clone; copilot.sh --check skipped"
elif [ -f "${LENSES_COPILOT_DIR:-$HOME/.copilot}/instructions/lenses.instructions.md" ]; then
  bash "$REPO/copilot.sh" --check >/dev/null 2>&1 && pass "copilot.sh --check: Copilot files up to date" || fail "copilot.sh --check: Copilot files are stale (run ./copilot.sh)"
else
  note "Copilot not set up on this machine; copilot.sh --check skipped"
fi

# ---- script tests (throwaway homes, stand-in clipboard and backends) -------------------
for t in link copilot msg; do
  f="$REPO/tests/${t}_test.sh"
  [ -f "$f" ] || continue
  if [ "$quick" = 1 ]; then
    note "$t.sh tests (--quick)"
  elif out="$(bash "$f" 2>&1)"; then
    pass "$t.sh tests ($(printf '%s\n' "$out" | tail -n 1))"
  else
    printf '%s\n' "$out" | grep '^FAIL' | sed 's/^/  /'
    fail "$t.sh tests ($(printf '%s\n' "$out" | tail -n 1))"
  fi
done

echo
if [ "$fails" = 0 ]; then echo "All checks passed."; else echo "$fails check(s) failed."; fi
[ "$fails" = 0 ]
