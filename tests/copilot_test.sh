#!/usr/bin/env bash
# Tests for copilot.sh against a throwaway home folder (your real ~/.copilot is never touched).
# Runs on macOS (bash 3.2) and Linux. Usage: tests/copilot_test.sh [repo-dir]
set -u

R="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)}"
T="$(mktemp -d "${TMPDIR:-/tmp}/lenses-cptest.XXXXXX")"
trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { echo "PASS $1"; pass=$((pass + 1)); }
bad() { echo "FAIL $1"; fail=$((fail + 1)); [ -f "$T/out" ] && sed 's/^/    /' "$T/out"; }
H="$T/home"; C="$H/.copilot"
run() { HOME="$H" XDG_CONFIG_HOME= LENSES_COPILOT_DIR= bash "$R/copilot.sh" "$@" >"$T/out" 2>&1; }

mkdir -p "$H/.claude"
run; rc=$?
[ $rc != 0 ] && grep -q "run ./link.sh first" "$T/out" && ok "without ~/.claude/lenses: stops and says to run link.sh" || bad "missing ~/.claude/lenses"
ln -s "$R" "$H/.claude/lenses"

run --check; rc=$?
[ $rc != 0 ] && ok "--check before setup reports missing files" || bad "--check before setup"
run; rc=$?
[ $rc = 0 ] && run --check && ok "setup, then --check passes" || bad "setup, then --check"

f="$C/instructions/lenses.instructions.md"
if head -n 3 "$f" | grep -q 'applyTo: "\*\*"' && grep -q '^# Lenses: core rules' "$f" && ! grep -q '^# Brief$' "$f"; then
  ok "instructions: core rules only (Brief off by default)"
else
  bad "instructions content"
fi
grep -q '^name: brief' "$f" && bad "instructions: skill frontmatter leaked in" || ok "instructions: no skill frontmatter"
for a in research write spar; do
  [ -f "$C/agents/lens-$a.agent.md" ] || { bad "agent lens-$a missing"; continue; }
done
grep -q "^tools: \['web'" "$C/agents/lens-research.agent.md" && ok "agents written; Research has web tools" || bad "research agent tools"
grep -q "templates/" "$C/agents/lens-write.agent.md" && grep -q "~/.claude/lenses/skills/lens-write/templates/" "$C/agents/lens-write.agent.md" && ok "Write agent points at the templates" || bad "write agent templates"
n=0; for s in "$R"/skills/*/; do name="$(basename "$s")"
  [ "$(readlink "$C/skills/$name")" = "$H/.claude/lenses/skills/$name" ] && n=$((n + 1)); done
[ "$n" = "$(ls -d "$R"/skills/*/ | wc -l | tr -d ' ')" ] && ok "a skill link per lens, via ~/.claude/lenses" || bad "skill links ($n)"
mkdir -p "$H/.config/lenses"; echo "VOICE-MARKER-7f3a" > "$H/.config/lenses/voice.md"; run
grep -rq "VOICE-MARKER-7f3a" "$C" && bad "voice text found in Copilot files" || ok "a planted voice.md never reaches the Copilot files"
rm -f "$H/.config/lenses/voice.md"

mkdir -p "$H/.config/lenses"; echo default=on > "$H/.config/lenses/config"
run --check; rc=$?
[ $rc != 0 ] && grep -q "stale" "$T/out" && ok "default=on makes the instructions stale" || bad "default=on stale"
run
if grep -q '^# Lenses: core rules' "$f" && grep -q '^# Brief$' "$f" && ! grep -q '^@' "$f"; then
  ok "default=on: core rules and Brief, @import expanded"
else
  bad "default=on instructions content"
fi
grep -q '^name: brief' "$f" && bad "default=on: skill frontmatter leaked in" || ok "default=on: no skill frontmatter"
echo default=off > "$H/.config/lenses/config"; run
grep -q '^# Brief$' "$f" && bad "default=off: Brief still in instructions" || ok "default=off: core rules only"

echo "my own" > "$C/agents/lens-spar.agent.md"
run
[ "$(cat "$C/agents/lens-spar.agent.md")" = "my own" ] && grep -q "wasn't made by copilot.sh" "$T/out" && ok "a file it didn't make is left alone" || bad "foreign file"
run --check
grep -q "lens-spar.agent.md exists and wasn't made by copilot.sh" "$T/out" && ! grep -q "lens-spar.agent.md is stale" "$T/out" && ok "--check names a file it didn't make, not 'stale'" || bad "--check foreign file message"

rm -f "$T/out"
echo "passed $pass, failed $fail"
[ "$fail" = 0 ]
