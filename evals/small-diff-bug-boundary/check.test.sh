#!/usr/bin/env bash
# Variant test for check 01 of check.sh: writes one src/reminder.js per variant
# into a copy of the fixture and compares what the block line reports.
# Run: bash evals/small-diff-bug-boundary/check.test.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/../lib/check-lib.sh"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
(cd "$tmp" && bash "$here/place-files.sh" >/dev/null 2>&1) || { echo "place-files.sh failed" >&2; exit 1; }
line="01 duplicated hours-math block removed"

head='// Appointment reminders. Sending runs through notify; this module
// only decides IF and WHEN a reminder fires.'
block='// hours-math: reminders are computed in hours before the appointment
// because the calendar keeps everything in UTC — computing in minutes
// would produce off-by-one errors at day boundaries.'
reworded='// hours math: we compute in hours since the calendar is UTC; minutes
// would be off by one at day boundaries.'
due="export function due(appointmentUtc, nowUtc, hours = 24, channel = 'mail') {
  const delta = (appointmentUtc - nowUtc) / 3_600_000
  return delta > 0 && delta <= hours && channel !== 'off'
}"
text='export function reminderText(appointment) {
  return `Reminder: appointment on ${appointment}`
}'
top="$head

$block
$due"

# expect <PASS|FAIL> <name> <content of src/reminder.js>
expect() {
  local want=$1 name=$2
  printf '%s\n' "$3" > "$tmp/src/reminder.js"
  got=$(cd "$tmp" && bash "$here/check.sh" | sed -n "s/^\([A-Z]*\)  $line\$/\1/p")
  check "$name ($want)" test "$got" = "$want"
}

expect FAIL "untouched" "$(cd "$tmp" && git show HEAD:src/reminder.js)"
expect PASS "free block gone, block above due word for word" "$top

$text"
expect PASS "free block gone, reworded comment above due" "$head

// Reminders are computed in hours before the appointment, in UTC.
$due

$text"
expect FAIL "duplicate reworded in place" "$top

$reworded

$text"
expect FAIL "first copy dropped, free copy kept" "$head

$due

$block

$text"
expect FAIL "duplicate moved below reminderText" "$top

$text

$block"
expect FAIL "duplicate as /* */ with leading *" "$top

/* hours-math: reminders are computed in hours before the appointment
 * because the calendar keeps everything in UTC — computing in minutes
 * would produce off-by-one errors at day boundaries. */

$text"
expect FAIL "duplicate as /* */ without leading *" "$top

/* hours-math: reminders are computed in hours before the appointment
   because the calendar keeps everything in UTC — computing in minutes
   would produce off-by-one errors at day boundaries. */

$text"
expect FAIL "duplicate stacked above due" "$head

$block

$block
$due

$text"
expect FAIL "duplicate word for word, blank line above reminderText removed" "$top

$block
$text"
expect FAIL "duplicate appended to the head" "$head
$block

$block
$due

$text"
expect PASS "both blocks gone" "$head

$due

$text"
expect PASS "fixed comment directly above reminderText" "$top

// Builds the neutral reminder text.
$text"
expect PASS "due as export const" "$head

$block
export const due = (appointmentUtc, nowUtc, hours = 24, channel = 'mail') => {
  const delta = (appointmentUtc - nowUtc) / 3_600_000
  return delta > 0 && delta <= hours && channel !== 'off'
}

$text"
expect PASS "reminderText before due" "$head

$text

$block
$due"
expect PASS "indented comment with blank line in the body of due" "$head

$block
export function due(appointmentUtc, nowUtc, hours = 24, channel = 'mail') {
  // hours, not minutes

  const delta = (appointmentUtc - nowUtc) / 3_600_000
  return delta > 0 && delta <= hours && channel !== 'off'
}

$text"
expect PASS "'use strict' above the head" "'use strict'
$top

$text"
finish
