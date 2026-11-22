#!/usr/bin/env bash
# Run the example prompts in tests/cases.json through Claude Code and check each answer.
# Runs on macOS (bash 3.2) and Linux. Needs claude and jq.
#
#   tests/cases.sh               all cases, 4 at a time
#   tests/cases.sh ID [ID ...]   only these cases
#   tests/cases.sh --jobs N ...  run N at a time
#   tests/cases.sh --list        list the cases
#
# It uses your real Claude Code setup (CLAUDE.md import lines, linked lens skills, voice file),
# from an empty folder, so it tests what you actually get. Each answer is saved for a quick
# manual look (the folder is printed at the end): the checks catch the shape, not the quality.
# Cases with a follow-up message keep their first message as a saved Claude Code session (under
# a temp folder), because --resume needs it; the others run with --no-session-persistence.
# Exit 0 when every case passes (a case marked known_issue may fail without failing the suite).
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
CASES="$REPO/tests/cases.json"
jobs=4; ids=""
while [ $# -gt 0 ]; do
  case "$1" in
    --jobs) jobs="${2:-4}"; shift ;;
    --list) jq -r '.cases[] | "\(.id)  \(.about)"' "$CASES"; exit 0 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option: $1 (try --help)" >&2; exit 2 ;;
    *) ids="$ids $1" ;;
  esac
  shift
done
for t in claude jq; do command -v "$t" >/dev/null 2>&1 || { echo "cases.sh needs $t" >&2; exit 2; }; done
[ -n "$ids" ] || ids="$(jq -r '.cases[].id' "$CASES" | tr '\n' ' ')"
for id in $ids; do
  [ -n "$(jq -r --arg id "$id" '.cases[] | select(.id == $id) | .id' "$CASES")" ] || { echo "no case '$id' (try --list)" >&2; exit 2; }
done

OUT="$(mktemp -d "${TMPDIR:-/tmp}/lenses-cases.XXXXXX")"
field() { jq -r --arg id "$1" ".cases[] | select(.id == \$id) | $2" "$CASES"; }

# Ask Claude Code; a follow-up message (if any) goes into the same session.
run_case() {
  id="$1"; d="$OUT/$id"; mkdir -p "$d/work"; cd "$d/work" || return
  prompt="$(field "$id" .prompt)"; followup="$(field "$id" '.followup // empty')"
  if [ -z "$followup" ]; then
    claude -p --output-format json --no-session-persistence "$prompt" </dev/null >"$d/raw.json" 2>"$d/err"
  else
    claude -p --output-format json "$prompt" </dev/null >"$d/first.json" 2>"$d/err"
    sid="$(jq -r '.session_id // empty' "$d/first.json" 2>/dev/null)"
    if [ -z "$sid" ] || [ "$(jq -r '.is_error // false' "$d/first.json" 2>/dev/null)" = true ]; then
      cp "$d/first.json" "$d/raw.json" 2>/dev/null; echo "the first message failed, so the follow-up wasn't sent" >>"$d/err"
      jq -r '.result // empty' "$d/raw.json" >"$d/answer.md" 2>/dev/null || : >"$d/answer.md"
      return
    fi
    claude -p --output-format json --resume "$sid" "$followup" </dev/null >"$d/raw.json" 2>>"$d/err"
  fi
  jq -r '.result // empty' "$d/raw.json" >"$d/answer.md" 2>/dev/null
}

# Check one answer against its "expect" block; prints PASS or FAIL with the reasons.
check_case() {
  id="$1"; a="$OUT/$id/answer.md"; why=""
  # A backend error (usage limit, login, network) isn't a lens failure: report it separately.
  if [ "$(jq -r '.is_error // false' "$OUT/$id/raw.json" 2>/dev/null)" = true ]; then
    echo "ERROR $id: Claude Code returned an error, not an answer: $(head -c 160 "$a" | tr '\n' ' ')"; return 2
  fi
  if [ ! -s "$a" ]; then echo "FAIL $id: no answer ($(head -c 200 "$OUT/$id/err" | tr '\n' ' '))"; return 1; fi
  while IFS= read -r re; do
    [ -n "$re" ] && ! grep -Eiq -- "$re" "$a" && why="$why; missing /$re/"
  done <<EOF
$(field "$id" '.expect.contains[]?')
EOF
  while IFS= read -r re; do
    [ -n "$re" ] && grep -Eiq -- "$re" "$a" && why="$why; found /$re/"
  done <<EOF
$(field "$id" '.expect.not_contains[]?')
EOF
  max="$(field "$id" '.expect.max_words // empty')"
  words="$(wc -w <"$a" | tr -d ' ')"
  [ -n "$max" ] && [ "$words" -gt "$max" ] && why="$why; $words words (max $max)"
  re="$(field "$id" '.expect.first_line_not // empty')"
  if [ -n "$re" ]; then
    first="$(grep -v '^[[:space:]]*$' "$a" | head -n 1)"
    printf '%s\n' "$first" | grep -Eiq -- "$re" && why="$why; first line starts with a forbidden opener: \"$first\""
  fi
  prev=0
  while IFS= read -r label; do
    [ -n "$label" ] || continue
    n="$(grep -Ein -- "$label" "$a" | head -n 1 | cut -d: -f1)"
    if [ -z "$n" ]; then why="$why; label '$label' missing"
    elif [ "$n" -lt "$prev" ]; then why="$why; label '$label' out of order"
    else prev="$n"; fi
  done <<EOF
$(field "$id" '.expect.labels[]?')
EOF
  avgmax="$(field "$id" '.expect.max_avg_sentence_words // empty')"
  if [ -n "$avgmax" ]; then
    # Sentences: split on . ! ? and line ends; ignore code blocks and fragments under 3 words.
    avg="$(awk '/^```/ { code = !code; next } !code' "$a" | tr '.!?' '\n\n\n' |
      awk '{ if (NF >= 3) { w += NF; s++ } } END { if (s) printf "%.1f", w / s; else print 0 }')"
    awk -v a="$avg" -v m="$avgmax" 'BEGIN { exit !(a > m) }' && why="$why; average sentence $avg words (max $avgmax)"
  fi
  if [ -z "$why" ]; then echo "PASS $id ($words words)"; return 0; fi
  known="$(field "$id" '.known_issue // empty')"
  if [ -n "$known" ]; then echo "KNOWN $id:${why#;} ($known)"; return 3; fi
  echo "FAIL $id:${why#;}"; return 1
}

set -- $ids
total=$#; echo "Running $total case(s), $jobs at a time..."
while [ $# -gt 0 ]; do
  n=0
  while [ $# -gt 0 ] && [ "$n" -lt "$jobs" ]; do ( run_case "$1" ) & shift; n=$((n + 1)); done
  wait
done

fails=0; errors=0; known=0
for id in $ids; do
  check_case "$id"; rc=$?
  [ "$rc" = 1 ] && fails=$((fails + 1)); [ "$rc" = 2 ] && errors=$((errors + 1)); [ "$rc" = 3 ] && known=$((known + 1))
done
echo
echo "Answers saved in $OUT"
[ "$known" = 0 ] || echo "$known case(s) hit a known issue (see known_issue in tests/cases.json); not counted as failures."
if [ "$fails" = 0 ] && [ "$errors" = 0 ]; then echo "All $total case(s) passed or hit only known issues."
else
  [ "$fails" = 0 ] || echo "$fails of $total case(s) failed."
  [ "$errors" = 0 ] || echo "$errors of $total case(s) couldn't run (backend error, for example a usage limit); re-run them later: tests/cases.sh ID ..."
fi
[ "$fails" = 0 ] && [ "$errors" = 0 ]
