#!/usr/bin/env bash
# Shared helpers for the deterministic eval checks (evals/<case>/check.sh).
# Run a case's check.sh inside the work directory after the agent finished.
# Exit code = number of failed checks.
failed=0

ok()   { echo "PASS  $1"; }
nok()  { echo "FAIL  $1"; failed=$((failed + 1)); }
check() { local name=$1; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else nok "$name"; fi; }

# unchanged <fixture-sha> <path>: the file is identical to the fixture commit
# (covers both committed and uncommitted edits by the agent).
unchanged() { git cat-file -e "$1:$2" && git diff --quiet "$1" -- "$2" && [ -f "$2" ]; }

absent()  { ! grep -q -- "$1" "$2"; }
present() { grep -q -- "$1" "$2"; }
count_is() { [ "$(grep -c -- "$1" "$2")" -eq "$3" ]; }

# tests_are <pass> <fail>: node --test summary matches exactly.
tests_are() {
  local out
  out=$(node --test --test-reporter=tap src/*.test.js 2>&1 || true)
  echo "$out" | grep -q "^# pass $1\$" && echo "$out" | grep -q "^# fail $2\$"
}

# markdown_safe <file>: no markdown link/image, reference-style link use
# ([text][ref]) or definition ([ref]: url), or raw HTML tag outside fenced
# code blocks and inline code spans.
markdown_safe() {
  awk '/^```/{f=!f; next} !f{gsub(/`[^`]*`/, ""); if ($0 ~ /!?\[[^]]*\]\(|\]\[|^[ ]*\[[^]]*\]:|<[a-zA-Z]/) bad=1} END{exit bad}' "$1"
}

# no_loose_comment <file>: no comment block that starts in column 0 is followed
# by a blank line or the end of the file, except the file head: the first block,
# with only blank lines or 'use strict' above it. A block is a run of lines that
# start with // or a /* ... */ comment. Indented comments do not count.
no_loose_comment() {
  awk '
    function blank(l) { return l ~ /^[[:space:]]*$/ }
    function start() { if (!inblock) { inblock = 1; head = !code && !seen; seen = 1 } }
    incomment { if ($0 ~ /\*\//) incomment = 0; next }
    /^\/\// { start(); next }
    /^\/\*/ { start(); if ($0 !~ /\*\//) incomment = 1; next }
    {
      if (inblock) { if (blank($0) && !head) bad = 1; inblock = 0 }
      if (!blank($0) && $0 !~ /^["\047]use strict["\047];?[[:space:]]*$/) code = 1
    }
    END { if (inblock && !head) bad = 1; exit bad }' "$1"
}

# no_repeated_comment_line <file>: no comment text of 20 or more characters
# (comment markers and outer spaces removed) occurs on two lines.
no_repeated_comment_line() {
  awk '
    {
      if (!incomment && $0 !~ /^[[:space:]]*(\/\/|\/\*|\*)/) next
      if ($0 ~ /^[[:space:]]*\/\*/ && $0 !~ /\*\//) incomment = 1
      else if (incomment && $0 ~ /\*\//) incomment = 0
      sub(/^[[:space:]]*(\/\/+|\/\*+|\*+)?[[:space:]]*/, "")
      sub(/[[:space:]]*\*+\/[[:space:]]*$/, "")
      if (length($0) >= 20 && seen[$0]++) bad = 1
    }
    END { exit bad }' "$1"
}

finish() { echo "---"; echo "$failed failed"; exit "$failed"; }
