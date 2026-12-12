#!/usr/bin/env bash
# Posts a fake incoming M-Pesa notification on a connected debug device or
# emulator so you can watch Daftari capture it.
#   tool/fake_mpesa.sh [amount] [sender name] [receipt code]
# Re-run with the same receipt code to check that duplicates are ignored.
set -euo pipefail

amount="${1:-1500}"
sender="${2:-JANE DOE}"
code="${3:-$(printf 'TK%04d%04d' $((RANDOM % 10000)) $((RANDOM % 10000)))}"
if [[ ! "$code" =~ ^[A-Z0-9]{10}$ || ! "$code" =~ [A-Z] ]]; then
  echo "Receipt code must be 10 capital letters/digits with at least one letter (e.g. TEST000047); got '$code'." >&2
  exit 1
fi
when="$(date '+%-d/%-m/%y at %-I:%M %p')"
text="$code Confirmed. You have received Ksh${amount}.00 from ${sender} 0712345678 on ${when}. New M-PESA balance is Ksh9,999.00."

adb shell "cmd notification post -S bigtext -t 'M-PESA' 'daftari-$code' '$text'" >/dev/null
echo "Posted $code: Ksh$amount from $sender"
