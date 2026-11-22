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
if head -n 3 "$f" | grep -q 'applyTo: "\*\*"' && grep -q '^# Lenses: core rules' "$f" && grep -q '^# Brief$' "$f" && ! grep -q '^@' "$f"; then
  ok "instructions: core rules and Brief, @import expanded"
else
  bad "instructions content"
fi
grep -q '^name: brief' "$f" && bad "instructions: skill frontmatter leaked in" || ok "instructions: no skill frontmatter"
for a in research write spar; do
  [ -f "$C/agents/lens-$a.agent.md" ] || { bad "agent lens-$a missing"; continue; }
done
grep -q "^tools: \['web'" "$C/agents/lens-research.agent.md" && ok "agents written; Research has web tools" || bad "research agent tools"
grep -q "templates/" "$C/agents/lens-write.agent.md" && grep -q "~/.claude/lenses/skills/write/templates/" "$C/agents/lens-write.agent.md" && ok "Write agent points at the templates" || bad "write agent templates"
n=0; for s in "$R"/skills/*/; do name="$(basename "$s")"
  [ "$(readlink "$C/skills/$name")" = "$H/.claude/lenses/skills/$name" ] && n=$((n + 1)); done
[ "$n" = "$(ls -d "$R"/skills/*/ | wc -l | tr -d ' ')" ] && ok "a skill link per lens, via ~/.claude/lenses" || bad "skill links ($n)"
grep -rq "VOICE\|voice-raw" "$C/instructions" "$C/agents" && bad "voice text found in Copilot files" || ok "no voice text in Copilot files"

mkdir -p "$H/.config/lenses"; echo default=off > "$H/.config/lenses/config"
run --check; rc=$?
[ $rc != 0 ] && grep -q "stale" "$T/out" && ok "default=off makes the instructions stale" || bad "default=off stale"
run
grep -q '^# Brief$' "$f" && bad "default=off: Brief still in instructions" || ok "default=off: core rules only"

echo "my own" > "$C/agents/lens-spar.agent.md"
run
[ "$(cat "$C/agents/lens-spar.agent.md")" = "my own" ] && grep -q "wasn't made by copilot.sh" "$T/out" && ok "a file it didn't make is left alone" || bad "foreign file"

rm -f "$T/out"
echo "passed $pass, failed $fail"
[ "$fail" = 0 ]
