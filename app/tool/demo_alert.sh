#!/usr/bin/env bash
# Kasho Demo (WP 1f-01): posts an invented HDFC bank SMS on the phone over
# USB, for filming automatic tracking. Only the Kasho Demo app reads it; the
# real Kasho ignores alerts from the shell. Every name and number is made up.
#
#   bash tool/demo_alert.sh spend 250 "SAMPLE CAFE"
#   bash tool/demo_alert.sh in 2000 "PRIYA SAMPLE"
set -euo pipefail
kind=${1:?spend or in}
amount=${2:?amount in rupees}
who=${3:-SAMPLE STORE}
today=$(date +%d/%m/%y)
ref=6000$(date +%H%M%S)00
tag="kasho-demo-$(date +%s)"
case "$kind" in
  spend)
    text="Sent Rs.${amount}.00
From HDFC Bank A/C *1234
To ${who}
On ${today}
Ref ${ref}
Not You?
Call 18002586161/SMS BLOCK UPI to 7308080808" ;;
  in)
    text="Credit Alert!
Rs.${amount}.00 credited to HDFC Bank A/c XX1234 on $(date +%d-%m-%y) from ${who} (UPI ${ref})" ;;
  *) echo "kind must be spend or in" >&2; exit 2 ;;
esac
adb shell cmd notification post -S bigtext -t "HDFCBK" "$tag" "'${text//\'/}'" >/dev/null
echo "posted: $kind ₹$amount ($who)"
