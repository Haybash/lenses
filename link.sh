#!/usr/bin/env bash
# One-step setup for Lenses (clone-and-link route). Works from any clone location,
# on macOS (bash 3.2, BSD tools) and Linux.
#
#   ./link.sh                 set up everything, asking before each change outside the repo
#   ./link.sh --yes           same, without asking
#   ./link.sh --check         report anything missing or out of date; change nothing
#   ./link.sh --brief on|off  make Brief the default answer shape on this machine, or not
#                             (off unless turned on; writes ~/.config/lenses/config,
#                             re-syncs CLAUDE.md and Copilot)
#   ./link.sh --adopt NAME    move ~/.claude/skills/NAME (a real folder) into skills/, then link it
#
# What it sets up:
#   ~/.claude/lenses          link to this repo (the fixed address everything else uses)
#   ~/.claude/skills/<lens>   a link per lens, via ~/.claude/lenses/skills/<lens>
#   ~/.claude/CLAUDE.md       import lines for core.md and default.md (default.md commented
#                             out unless the config file says default=on)
#   ~/.claude/settings.json   Read permission for ~/.config/lenses
#   Copilot (~/.copilot)      via copilot.sh, if VS Code or the Copilot CLI is installed
# It also checks for the voice file and prints the Msg hotkey command.
# It never overwrites a real folder, or a link it didn't make; it reports them instead.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SRC="$REPO/skills"
CLAUDE_DIR="$HOME/.claude"
LINK="$CLAUDE_DIR/lenses"
SKILLS_DIR="$CLAUDE_DIR/skills"
CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
SETTINGS="$CLAUDE_DIR/settings.json"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/lenses"
CONFIG="$CONFIG_DIR/config"
VOICE="${LENSES_VOICE:-$CONFIG_DIR/voice.md}"

BEGIN_MARK='<!-- lenses:begin (managed by link.sh in the lenses repo; change ~/.config/lenses/config, not these lines) -->'
END_MARK='<!-- lenses:end -->'
CORE_LINE='@~/.claude/lenses/core.md'
DEFAULT_LINE='@~/.claude/lenses/default.md'
# Imports inside a code span are not loaded, so this is how the line is "commented out".
DEFAULT_OFF_LINE='Brief default is off on this machine: `@~/.claude/lenses/default.md`'

# Permission rule for the config folder: ~/... when it is under $HOME, //absolute/... otherwise.
case "$CONFIG_DIR" in
  "$HOME"/*) PERM="Read(~/${CONFIG_DIR#"$HOME"/}/**)" ;;
  *)         PERM="Read(/$CONFIG_DIR/**)" ;;
esac

usage_error() { echo "$1" >&2; exit 2; }

check=0; YES=0; brief_arg=""; adopt_name=""
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1 ;;
    --yes|-y) YES=1 ;;
    --brief)
      [ $# -ge 2 ] || usage_error "usage: ./link.sh --brief on|off"
      brief_arg="$2"; shift
      case "$brief_arg" in on|off) ;; *) usage_error "usage: ./link.sh --brief on|off" ;; esac ;;
    --adopt)
      [ $# -ge 2 ] && [ -n "$2" ] || usage_error "usage: ./link.sh --adopt NAME"
      adopt_name="$2"; shift ;;
    -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) usage_error "unknown option: $1 (try --help)" ;;
  esac
  shift
done
if [ -n "$brief_arg" ] && { [ "$check" = 1 ] || [ -n "$adopt_name" ]; }; then
  usage_error "--brief can't be combined with --check or --adopt"
fi
if [ -n "$brief_arg" ]; then mode="brief"; elif [ "$check" = 1 ]; then mode="check"; else mode="setup"; fi

status=0
problem() { echo "$1"; status=1; }

# Ask before a change outside the repo. --yes answers yes; with no terminal to ask, skip.
confirm() {
  [ "$YES" = 1 ] && return 0
  if [ -t 0 ]; then
    printf '  %s [y/N] ' "$1"
    ans=""; read -r ans || true
    case "$ans" in y|Y|yes|Yes|YES) return 0 ;; esac
    echo "  skipped"
  else
    echo "  skipped: $1 (no terminal to ask; re-run with --yes)"
  fi
  status=1
  return 1
}

mktmp() { mktemp "${TMPDIR:-/tmp}/lenses.XXXXXX"; }

# Copy a finished temp file over a target in place (keeps the target's permissions, and a
# symlinked target stays a link). Refuses an empty result, so a failed edit can't blank a file.
replace_with() {
  if [ ! -s "$2" ]; then
    rm -f "$2"; problem "! refusing to overwrite $1 with empty output; left unchanged"; return 1
  fi
  cat "$2" > "$1"
  rm -f "$2"
}

# Brief setting from the config file: on, or off (the default). Read once into BRIEF, so a bad
# value warns once; load_brief runs again after --brief writes the file.
# hooks/session-start.sh and skills/lenses/SKILL.md read the same file the same way; keep the three in step.
load_brief() {
  val=""
  if [ -f "$CONFIG" ]; then
    line="$(grep -E '^[[:space:]]*default[[:space:]]*=' "$CONFIG" | tail -n 1 || true)"
    val="$(printf '%s' "${line#*=}" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')"
  fi
  case "$val" in
    on) BRIEF=on ;;
    off|"") BRIEF=off ;;
    *) echo "! $CONFIG: default=$val is not on or off; treating it as off" >&2; BRIEF=off ;;
  esac
}
brief_setting() { echo "$BRIEF"; }

# JSON tool for settings.json: jq if present, else a python3 that actually runs (on a Mac
# without the developer tools, /usr/bin/python3 is only a stub that asks to install them).
JSON_TOOL=""
if command -v jq >/dev/null 2>&1; then JSON_TOOL=jq
elif command -v python3 >/dev/null 2>&1 && python3 -c '' >/dev/null 2>&1; then JSON_TOOL=python3
fi

desired_block() {
  echo "$BEGIN_MARK"
  echo "$CORE_LINE"
  if [ "$(brief_setting)" = off ]; then echo "$DEFAULT_OFF_LINE"; else echo "$DEFAULT_LINE"; fi
  echo "$END_MARK"
}

current_block() {
  awk -v b="$BEGIN_MARK" -v e="$END_MARK" '
    $0 == b { on = 1 } on { print } on && $0 == e { exit }' "$CLAUDE_MD"
}

count_line() { grep -cxF -- "$1" "$CLAUDE_MD" 2>/dev/null || true; }
line_no() { grep -nxF -- "$1" "$CLAUDE_MD" | head -n 1 | cut -d: -f1; }
has_crlf() { grep -q "$(printf '\r')" "$1"; }

copilot_present() {  # VS Code (Copilot Chat) or the Copilot CLI
  command -v copilot >/dev/null 2>&1 && return 0
  command -v code >/dev/null 2>&1 && return 0
  [ -d "/Applications/Visual Studio Code.app" ] && return 0
  [ -d "$HOME/Applications/Visual Studio Code.app" ] && return 0
  [ -d "${XDG_CONFIG_HOME:-$HOME/.config}/Code" ] && return 0
  return 1
}

# ---- ~/.claude/lenses ---------------------------------------------------------------
step_link() {
  echo "~/.claude/lenses (link to this repo)"
  if [ -L "$LINK" ]; then
    current="$(readlink "$LINK")"
    if [ -d "$LINK" ] && [ "$(cd "$LINK" && pwd -P)" = "$REPO" ]; then
      echo "✓ points to $REPO"
    elif [ ! -e "$LINK" ]; then
      if [ "$mode" = check ]; then problem "~ broken link to $current (run ./link.sh to repair)"
      elif confirm "Repair $LINK to point to $REPO (was $current)?"; then
        ln -sfn "$REPO" "$LINK"; echo "↻ repaired (was $current)"
      fi
    else
      problem "! points to another folder ($current), left alone. To use this clone: rm \"$LINK\" && ./link.sh"
    fi
  elif [ -e "$LINK" ]; then
    problem "! $LINK is a real file or folder, left alone"
  elif [ "$mode" = check ]; then
    problem "+ missing (run ./link.sh)"
  elif confirm "Create $LINK -> $REPO?"; then
    mkdir -p "$CLAUDE_DIR"; ln -s "$REPO" "$LINK"; echo "+ created"
  fi
}

# ---- ~/.claude/skills/<lens> ------------------------------------------------------
step_skills() {
  echo "~/.claude/skills (one link per lens)"
  if [ -n "$adopt_name" ]; then
    from="$SKILLS_DIR/$adopt_name"
    if [ ! -d "$from" ] || [ -L "$from" ]; then problem "! $from is not a real folder (already a link, or missing)"
    elif [ ! -f "$from/SKILL.md" ]; then problem "! $from has no SKILL.md"
    elif [ -e "$SRC/$adopt_name" ]; then problem "! the repo already has skills/$adopt_name"
    elif [ "$mode" = check ]; then echo "- would move $from into skills/$adopt_name (run without --check)"
    elif confirm "Move $from into $SRC/$adopt_name?"; then
      mkdir -p "$SRC"; mv "$from" "$SRC/$adopt_name"; echo "→ moved $from into skills/$adopt_name"
    fi
  fi

  found=0
  for skill in "$SRC"/*/; do
    [ -d "$skill" ] || continue
    skill="${skill%/}"; name="$(basename "$skill")"; found=1
    if [ ! -f "$skill/SKILL.md" ]; then problem "! skills/$name has no SKILL.md, skipped"; continue; fi
    target="$SKILLS_DIR/$name"; want="$LINK/skills/$name"
    if [ -L "$target" ]; then
      current="$(readlink "$target")"
      if [ "$current" = "$want" ]; then
        echo "✓ $name"
      elif [ ! -e "$target" ] && case "$current" in */lenses/skills/"$name") true ;; *) false ;; esac; then
        if [ "$mode" = check ]; then problem "~ $name: broken link to $current (run ./link.sh to repair)"
        elif confirm "Repair $target to point to $want (was $current)?"; then
          ln -sfn "$want" "$target"; echo "↻ $name: repaired"
        fi
      else
        problem "! $name: $target already links to $current, left alone"
      fi
    elif [ -e "$target" ]; then
      problem "! $name: $target is a real folder, left alone (move it into the repo with --adopt $name)"
    elif [ "$mode" = check ]; then
      problem "+ $name: not linked yet (run ./link.sh)"
    elif confirm "Link $target -> $want?"; then
      mkdir -p "$SKILLS_DIR"; ln -s "$want" "$target"; echo "+ $name: linked"
    fi
  done
  [ "$found" = 1 ] || echo "- no lens skills in the repo yet"

  # Links made by this script whose lens no longer exists (renamed or deleted).
  for link in "$SKILLS_DIR"/*; do
    [ -L "$link" ] || continue
    case "$(readlink "$link")" in
      "$LINK/skills/"*)
        name="$(basename "$link")"
        [ -d "$SRC/$name" ] && continue
        if [ "$mode" = check ]; then problem "~ $name: links to a lens no longer in the repo (renamed or removed; run ./link.sh)"
        elif confirm "Remove $link (its lens was renamed or removed)?"; then rm "$link"; echo "- $name: removed"
        fi ;;
    esac
  done
}

# ---- ~/.claude/CLAUDE.md import lines ------------------------------------------------
sync_claude_md() {
  want="$(desired_block)"
  if [ ! -f "$CLAUDE_MD" ]; then
    if [ "$mode" = check ]; then problem "+ $CLAUDE_MD does not exist (run ./link.sh)"; return; fi
    confirm "Create $CLAUDE_MD with the Lenses import lines?" || return 0
    mkdir -p "$CLAUDE_DIR"; printf '%s\n' "$want" > "$CLAUDE_MD"; echo "+ created with import lines"
    return
  fi

  if has_crlf "$CLAUDE_MD"; then
    problem "! $CLAUDE_MD has Windows (CRLF) line endings, left alone; convert it to LF and re-run"
    return
  fi
  begins="$(count_line "$BEGIN_MARK")"; ends="$(count_line "$END_MARK")"
  if [ "$begins" = 1 ] && [ "$ends" = 1 ] && [ "$(line_no "$BEGIN_MARK")" -gt "$(line_no "$END_MARK")" ]; then
    begins=broken   # end marker above the begin marker
  fi
  if [ "$begins" = 0 ] && [ "$ends" = 0 ]; then
    if [ "$mode" = check ]; then problem "+ import lines missing (run ./link.sh)"; return; fi
    confirm "Add the Lenses import lines to the end of $CLAUDE_MD?" || return 0
    # Make sure the file ends with a newline, then add a blank line and the block.
    if [ -s "$CLAUDE_MD" ] && [ -n "$(tail -c 1 "$CLAUDE_MD")" ]; then echo >> "$CLAUDE_MD"; fi
    printf '\n%s\n' "$want" >> "$CLAUDE_MD"
    echo "+ import lines added"
  elif [ "$begins" != 1 ] || [ "$ends" != 1 ]; then
    problem "! the lenses:begin/lenses:end markers in $CLAUDE_MD are broken; fix them by hand"
  elif [ "$(current_block)" = "$want" ]; then
    echo "✓ import lines present (Brief default $(brief_setting))"
  elif [ "$mode" = check ]; then
    problem "~ import lines out of date (Brief default should be $(brief_setting); run ./link.sh)"
  elif confirm "Update the Lenses import lines in $CLAUDE_MD (Brief default $(brief_setting))?"; then
    blockfile="$(mktmp)"; out="$(mktmp)"
    printf '%s\n' "$want" > "$blockfile"
    # Fails (exit 3) if the end marker never comes after the begin marker, so nothing is written.
    if awk -v b="$BEGIN_MARK" -v e="$END_MARK" -v f="$blockfile" '
         $0 == b { while ((getline l < f) > 0) print l; skip = 1; next }
         skip && $0 == e { skip = 0; done = 1; next }
         !skip { print }
         END { if (skip || !done) exit 3 }' "$CLAUDE_MD" > "$out"; then
      replace_with "$CLAUDE_MD" "$out" && echo "↻ import lines updated (Brief default $(brief_setting))"
    else
      rm -f "$out"; problem "! could not update the import block in $CLAUDE_MD; left unchanged"
    fi
    rm -f "$blockfile"
  fi

  # Lenses imports outside the managed block would load twice or ignore the switch.
  outside="$(awk -v b="$BEGIN_MARK" -v e="$END_MARK" '
    $0 == b { on = 1; next } $0 == e { on = 0; next }
    !on && /^[[:space:]]*@~\/\.claude\/lenses\// { print }' "$CLAUDE_MD")"
  [ -z "$outside" ] || problem "! $CLAUDE_MD also imports Lenses outside the managed block; remove: $outside"
}

step_claude_md() {
  echo "~/.claude/CLAUDE.md (import lines)"
  sync_claude_md
}

# ---- ~/.claude/settings.json Read permission ----------------------------------------
valid_json() {
  if [ "$JSON_TOOL" = jq ]; then
    jq -e 'type == "object"' "$SETTINGS" >/dev/null 2>&1
  else
    python3 -c 'import json,sys
sys.exit(0 if isinstance(json.load(open(sys.argv[1])), dict) else 1)' "$SETTINGS" 2>/dev/null
  fi
}

has_perm() {
  if [ "$JSON_TOOL" = jq ]; then
    jq -e --arg p "$PERM" '(.permissions.allow // []) | any(. == $p)' "$SETTINGS" >/dev/null
  else
    python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
allow = (d.get("permissions") or {}).get("allow") or []
sys.exit(0 if sys.argv[2] in allow else 1)' "$SETTINGS" "$PERM"
  fi
}

add_perm() {
  if [ "$JSON_TOOL" = jq ]; then
    jq --arg p "$PERM" '.permissions.allow = ((.permissions.allow // []) + [$p])' "$SETTINGS"
  else
    python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
perms = d.setdefault("permissions", {})
allow = perms.setdefault("allow", [])
if sys.argv[2] not in allow:
    allow.append(sys.argv[2])
sys.stdout.write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")' "$SETTINGS" "$PERM"
  fi
}

step_settings() {
  echo "~/.claude/settings.json (Read permission for the voice folder)"
  if [ -z "$JSON_TOOL" ]; then
    problem "! needs jq or a working python3 to edit JSON; add \"$PERM\" to permissions.allow by hand"
    return
  fi
  if [ ! -f "$SETTINGS" ]; then
    if [ "$mode" = check ]; then problem "+ $PERM missing ($SETTINGS does not exist)"; return; fi
    confirm "Create $SETTINGS allowing $PERM?" || return 0
    mkdir -p "$CLAUDE_DIR"
    printf '{\n  "permissions": {\n    "allow": [\n      "%s"\n    ]\n  }\n}\n' "$PERM" > "$SETTINGS"
    echo "+ created with $PERM"
    return
  fi
  if ! valid_json; then
    problem "! $SETTINGS is not valid JSON, left alone"
  elif ! has_perm 2>/dev/null; then
    if [ "$mode" = check ]; then
      problem "+ $PERM missing (run ./link.sh)"
    elif confirm "Add $PERM to permissions.allow in $SETTINGS?"; then
      out="$(mktmp)"
      if add_perm > "$out"; then
        replace_with "$SETTINGS" "$out" && echo "+ $PERM added"
      else
        rm -f "$out"; problem "! could not update $SETTINGS; left unchanged"
      fi
    fi
  else
    echo "✓ $PERM"
  fi
}

# ---- Copilot ------------------------------------------------------------------------
step_copilot() {
  echo "Copilot (copilot.sh)"
  if [ ! -f "$REPO/copilot.sh" ]; then echo "- copilot.sh not built yet, skipped"; return; fi
  if ! copilot_present; then echo "- neither VS Code nor the Copilot CLI found, skipped"; return; fi
  if [ ! -L "$LINK" ]; then echo "- ~/.claude/lenses not set up yet, skipped"; return; fi
  if [ "$mode" = check ]; then
    bash "$REPO/copilot.sh" --check || status=1
  elif confirm "Run copilot.sh to set up Lenses for Copilot (skills, instructions and agents in ~/.copilot)?"; then
    bash "$REPO/copilot.sh" || status=1
  fi
}

# ---- Voice file ---------------------------------------------------------------------
step_voice() {
  echo "Voice file for Msg (optional)"
  if [ -f "$VOICE" ]; then
    echo "✓ $VOICE"
  else
    echo "- $VOICE not found. Msg works without it but sounds generic."
    echo "  To use your voice, copy voice.md there by hand (it is kept local only, never in git)."
  fi
}

step_hotkey() {
  echo "Msg hotkey"
  if [ -f "$REPO/msg.sh" ]; then
    echo "- bind a system-wide key to run: ~/.claude/lenses/msg.sh"
  else
    echo "- msg.sh not built yet; once it is, bind a key to run: ~/.claude/lenses/msg.sh"
  fi
}

# ---- --brief on|off ---------------------------------------------------------------
set_brief() {
  if [ ! -d "$CONFIG_DIR" ]; then
    mkdir -p "$CONFIG_DIR"
    echo "+ created $CONFIG_DIR"
  fi
  if [ -f "$CONFIG" ] && grep -qE '^[[:space:]]*default[[:space:]]*=' "$CONFIG"; then
    out="$(mktmp)"
    awk -v v="$brief_arg" '/^[[:space:]]*default[[:space:]]*=/ { print "default=" v; next } { print }' "$CONFIG" > "$out"
    replace_with "$CONFIG" "$out" || exit 1
  else
    if [ -s "$CONFIG" ] && [ -n "$(tail -c 1 "$CONFIG")" ]; then echo >> "$CONFIG"; fi
    echo "default=$brief_arg" >> "$CONFIG"
  fi
  echo "✓ $CONFIG: default=$brief_arg"
  load_brief

  # The command itself is the request, so the re-sync below doesn't ask again.
  YES=1
  echo "~/.claude/CLAUDE.md (import lines)"
  if [ -f "$CLAUDE_MD" ] && { has_crlf "$CLAUDE_MD" || [ "$(count_line "$BEGIN_MARK")" != 0 ]; }; then
    sync_claude_md
  else
    echo "- import lines not installed; run ./link.sh to add them"
  fi
  step_copilot
  echo "Takes effect in new Claude Code sessions."
}

load_brief
case "$mode" in
  brief) set_brief ;;
  *)
    step_link; step_skills; step_claude_md; step_settings; step_copilot; step_voice
    [ "$mode" = check ] || step_hotkey
    if [ "$status" = 0 ]; then echo "All set."
    elif [ "$mode" = check ]; then echo "Something is missing or out of date (see above)."
    else echo "Finished with items skipped or left alone (see above)."; fi
    ;;
esac
exit "$status"
