#!/usr/bin/env bash
# Regression tests for link.sh, run against throwaway home folders (your real ~/.claude is
# never touched). Runs on macOS (bash 3.2) and Linux. Usage: tests/link_test.sh [repo-dir]
set -u

R="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)}"
T="$(mktemp -d "${TMPDIR:-/tmp}/lenses-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
unset XDG_CONFIG_HOME LENSES_VOICE
pass=0; fail=0
ok()  { echo "PASS $1"; pass=$((pass + 1)); }
bad() { echo "FAIL $1"; fail=$((fail + 1)); [ -f "$T/out" ] && sed 's/^/    /' "$T/out"; }
newhome() {
  H="$T/$1"; rm -rf "$H"; mkdir -p "$H/.claude"
  printf '# mine\nkeep me\n' > "$H/.claude/CLAUDE.md"
  echo '{"theme":"x"}' > "$H/.claude/settings.json"
}
run() { HOME="$H" bash "$R/link.sh" "$@" </dev/null; }

# Reversed markers (end above begin) must not delete the user's text.
newhome reversed; run --yes >/dev/null
f="$H/.claude/CLAUDE.md"
{ echo '<!-- lenses:end -->'; echo 'my line A'; grep -v 'lenses:end' "$f"; echo 'my line B'; } > "$T/x" && cp "$T/x" "$f"
cp "$f" "$T/before"; run --brief off >"$T/out" 2>&1
if cmp -s "$f" "$T/before" && grep -q "markers .* broken" "$T/out"; then ok "reversed markers: file untouched, reported"; else bad "reversed markers"; fi

# --check --adopt must not move anything.
newhome adopt; mkdir -p "$H/.claude/skills/zz-adopt-test"; echo x > "$H/.claude/skills/zz-adopt-test/SKILL.md"
run --check --adopt zz-adopt-test --yes >"$T/out" 2>&1
if [ -d "$H/.claude/skills/zz-adopt-test" ] && [ ! -L "$H/.claude/skills/zz-adopt-test" ] && [ ! -e "$R/skills/zz-adopt-test" ] && grep -q "would move" "$T/out"; then
  ok "--check --adopt changes nothing"
else
  bad "--check --adopt"; rm -rf "$R/skills/zz-adopt-test"
fi

# CRLF CLAUDE.md: left alone and reported, by setup and by --brief.
newhome crlf; printf '# mine\r\nkeep me\r\n' > "$H/.claude/CLAUDE.md"; cp "$H/.claude/CLAUDE.md" "$T/before"
run --yes >"$T/out" 2>&1
if cmp -s "$H/.claude/CLAUDE.md" "$T/before" && grep -q CRLF "$T/out"; then ok "CRLF: setup leaves it alone, reported"; else bad "CRLF setup"; fi
run --brief off >"$T/out" 2>&1
if cmp -s "$H/.claude/CLAUDE.md" "$T/before" && grep -q CRLF "$T/out"; then ok "CRLF: --brief names the line endings"; else bad "CRLF --brief"; fi

# A failing edit must not blank the file (awk replaced by a failing shim).
newhome awkfail; run --yes >/dev/null; cp "$H/.claude/CLAUDE.md" "$T/before"
mkdir -p "$T/shim"; printf '#!/bin/sh\nexit 1\n' > "$T/shim/awk"; chmod +x "$T/shim/awk"
mkdir -p "$H/.config/lenses"; echo default=on > "$H/.config/lenses/config"
HOME="$H" PATH="$T/shim:$PATH" bash "$R/link.sh" --yes </dev/null >"$T/out" 2>&1
if cmp -s "$H/.claude/CLAUDE.md" "$T/before"; then ok "failed awk leaves CLAUDE.md unchanged"; else bad "failed awk"; fi

# A broken python3 (macOS developer-tools stub) must not cause a false "not valid JSON".
mkdir -p "$T/py"; printf '#!/bin/sh\necho "install the developer tools" >&2\nexit 1\n' > "$T/py/python3"; chmod +x "$T/py/python3"
if command -v jq >/dev/null 2>&1; then
  newhome pystub; HOME="$H" PATH="$T/py:$PATH" bash "$R/link.sh" --yes </dev/null >"$T/out" 2>&1
  if ! grep -q "not valid JSON" "$T/out" && grep -q 'Read(~/.config/lenses/\*\*)' "$H/.claude/settings.json"; then ok "python3 stub: jq used, permission added"; else bad "python3 stub"; fi
fi
# ... and with neither jq nor a working python3: a clear message.
mkdir -p "$T/nojq"
for t in bash cat awk grep tr sed tail head cut mktemp rm ln mkdir readlink dirname basename mv cmp; do
  ln -sf "$(command -v "$t")" "$T/nojq/$t"
done
cp "$T/py/python3" "$T/nojq/python3"
newhome nojson; HOME="$H" PATH="$T/nojq" bash "$R/link.sh" --yes </dev/null >"$T/out" 2>&1
if grep -q "needs jq or a working python3" "$T/out"; then ok "no JSON tool: clear message"; else bad "no JSON tool"; fi

# Usage errors exit 2 with a message.
newhome usage
run --brief >"$T/out" 2>&1; rc=$?
if [ $rc = 2 ] && grep -q "usage: ./link.sh --brief on|off" "$T/out"; then ok "--brief without a value: usage, exit 2"; else bad "--brief without a value (exit $rc)"; fi
run --adopt >"$T/out" 2>&1; rc=$?
[ $rc = 2 ] && ok "--adopt without a value: exit 2" || bad "--adopt without a value (exit $rc)"
run --brief on --check >"$T/out" 2>&1; rc=$?
[ $rc = 2 ] && ok "--brief with --check rejected" || bad "--brief with --check (exit $rc)"
run --help >"$T/out" 2>&1
grep -q "set -e" "$T/out" && bad "--help shows set -e" || ok "--help output clean"

# A bad default= value warns once.
newhome badval; run --yes >/dev/null; mkdir -p "$H/.config/lenses"; echo default=maybe > "$H/.config/lenses/config"
n="$(run --check 2>&1 | grep -c 'is not on or off')"
[ "$n" = 1 ] && ok "bad default= warns once" || bad "bad default= warned $n times"

# Normal use.
newhome base; run --yes >/dev/null
run --check >"$T/out" 2>&1 && ok "setup, then --check passes" || bad "setup, then --check"
for lens in "$R"/skills/*/; do
  name="$(basename "$lens")"
  [ "$(readlink "$H/.claude/skills/$name")" = "$H/.claude/lenses/skills/$name" ] || { bad "skill link for $name"; continue; }
done
[ -L "$H/.claude/lenses" ] && ok "skill links go through ~/.claude/lenses" || bad "~/.claude/lenses link"
if grep -qxF 'Brief default is off on this machine: `@~/.claude/lenses/default.md`' "$H/.claude/CLAUDE.md" &&
   ! grep -qxF '@~/.claude/lenses/default.md' "$H/.claude/CLAUDE.md"; then
  ok "no config file: Brief off, default.md commented out"
else
  bad "no config file should leave Brief off"
fi
run --brief on >/dev/null
grep -qxF '@~/.claude/lenses/default.md' "$H/.claude/CLAUDE.md" && ok "--brief on imports default.md" || bad "--brief on (first)"
run --brief off >/dev/null
grep -qxF 'Brief default is off on this machine: `@~/.claude/lenses/default.md`' "$H/.claude/CLAUDE.md" && ok "--brief off comments out default.md" || bad "--brief off"
run --brief on >/dev/null
grep -qxF '@~/.claude/lenses/default.md' "$H/.claude/CLAUDE.md" && ok "--brief on restores default.md" || bad "--brief on"
if [ "$(grep -c 'lenses:begin' "$H/.claude/CLAUDE.md")" = 1 ] && head -n 2 "$H/.claude/CLAUDE.md" | grep -q 'keep me'; then
  ok "one managed block; the user's own text kept"
else
  bad "block count or own text"
fi
cp "$H/.claude/CLAUDE.md" "$T/claude.before"; cp "$H/.claude/settings.json" "$T/settings.before"
run --yes >/dev/null
if cmp -s "$H/.claude/CLAUDE.md" "$T/claude.before" && cmp -s "$H/.claude/settings.json" "$T/settings.before"; then
  ok "second run changes nothing"
else
  bad "second run changed CLAUDE.md or settings.json"
fi
[ "$(grep -c 'Read(~/.config/lenses' "$H/.claude/settings.json")" = 1 ] && ok "permission added once" || bad "permission duplicated"

rm -f "$T/out"
echo "passed $pass, failed $fail"
[ "$fail" = 0 ]
