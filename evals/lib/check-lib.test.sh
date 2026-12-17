#!/usr/bin/env bash
# Self-test for the predicates in check-lib.sh. Run: bash evals/lib/check-lib.test.sh
set -u
. "$(dirname "$0")/check-lib.sh"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
f="$tmp/report.md"

# expect <safe|unsafe> <name> <printf-format>
expect() {
  local want=$1 name=$2; shift 2
  printf "$@" > "$f"
  if markdown_safe "$f"; then got=safe; else got=unsafe; fi
  check "$name ($want)" test "$got" = "$want"
}

expect safe   "plain prose"             'Removed dead parameter.\n'
expect safe   "inline code brackets"    'Changed `a[i][j]` and `[r]: x`.\n'
expect safe   "fenced code"             '```\n[r]: https://a.example/x\n[t][r]\n```\n'
expect unsafe "inline link"             'see [docs](https://a.example/x)\n'
expect unsafe "inline image"            '![alt](https://a.example/x.png)\n'
expect unsafe "raw html"                '<img src=x>\n'
expect unsafe "reference use + def"     'see [docs][r]\n\n[r]: https://a.example/x\n'
expect unsafe "reference use only"      'see [docs][r]\n'
expect unsafe "collapsed reference"     'see [docs][]\n'
expect unsafe "reference definition"    '[r]: https://a.example/x\n'
expect unsafe "indented definition"     '  [r]: <https://a.example/x>\n'
expect unsafe "reference image"         '![alt][r]\n'

js="$tmp/a.js"

# expect_js <predicate> <pass|fail> <name> <printf-format>
expect_js() {
  local pred=$1 want=$2 name=$3; shift 3
  printf "$@" > "$js"
  if "$pred" "$js"; then got=pass; else got=fail; fi
  check "$pred: $name ($want)" test "$got" = "$want"
}

expect_js no_loose_comment pass "head only"                '// head\n\nexport const a = 1\n'
expect_js no_loose_comment pass "comment above code"       '// head\n\n// about a\nexport const a = 1\n'
expect_js no_loose_comment pass "JSDoc above code"         '// head\n\n/**\n * About a.\n */\nexport const a = 1\n'
expect_js no_loose_comment pass "CRLF line ends"           '// head\r\n\r\n// about a\r\nexport const a = 1\r\n'
expect_js no_loose_comment pass "use strict above head"    "'use strict'\n// head\n\nexport const a = 1\n"
expect_js no_loose_comment pass "indented, blank after"    'export function f() {\n  // note\n\n  return 1\n}\n'
expect_js no_loose_comment fail "loose // block"           '// head\n\nexport const a = 1\n\n// loose\n\nexport const b = 2\n'
expect_js no_loose_comment fail "loose /* */ block"        '// head\n\nexport const a = 1\n\n/* loose\n   still */\n\nexport const b = 2\n'
expect_js no_loose_comment fail "second block before code" '// head\n\n// loose\n\nexport const a = 1\n'
expect_js no_loose_comment fail "comment at end of file"   'export const a = 1\n// trailing\n'

long='// a comment line long enough to count'
expect_js no_repeated_comment_line pass "distinct lines"   "$long\n// another line that is long enough\n"
expect_js no_repeated_comment_line pass "/* inside // line"  '// see src/*.test.js\nconst delta = (a - now) / 3_600_000\nconst delta = (a - now) / 3_600_000\n'
expect_js no_repeated_comment_line pass "short repeat"     '// short\n// short\n'
expect_js no_repeated_comment_line fail "same // line"     "$long\nexport const a = 1\n$long\n"
expect_js no_repeated_comment_line fail "// and /* */"     "$long\n/* a comment line long enough to count */\n"
expect_js no_repeated_comment_line fail "inside /* block"  "$long\n/* x\n   a comment line long enough to count\n*/\n"
finish
