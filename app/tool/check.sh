#!/usr/bin/env bash
# Definition-of-Done gate in one command (docs/process/ENGINEERING_PROCESS.md §4).
#
#   bash app/tool/check.sh            # analyze + format + all tests + coverage
#   bash app/tool/check.sh test/data  # same, tests limited to a path
#
# Prints only failures and a short summary, so agents don't burn context on
# thousands of lines of test output.
set -uo pipefail
cd "$(dirname "$0")/.."
export PATH="/d/dev/flutter/bin:$PATH" PUB_CACHE="D:/dev/pub-cache"
# One Flutter job at a time across all worktrees (ADR-0008).
source "$(dirname "$0")/lock.sh"
kasho_lock_acquire check "$@"

status=0
echo "== analyze"
out=$(flutter analyze 2>&1) || status=1
echo "$out" | grep -E "issues? found|No issues|error|warning|info -" | head -30

echo "== format"
dart format --set-exit-if-changed --output=none lib test >/dev/null 2>&1 \
  && echo "clean" || { echo "NOT formatted: run 'dart format lib test'"; status=1; }

echo "== test ${*:-all}"
out=$(flutter test --coverage "$@" 2>&1) || status=1
echo "$out" | grep -E "\[E\]|Expected:|Actual:|Which:|Error:|reason:" | head -40
echo "$out" | tail -1

echo "== coverage (line %)"
python - <<'PY'
import collections
hit, tot, cur = collections.Counter(), collections.Counter(), ""
areas = ["lib/core", "lib/domain/budget", "lib/domain/goals",
         "lib/domain/persona", "lib/domain/capture", "lib/data/repositories"]
for line in open("coverage/lcov.info"):
    if line.startswith("SF:"):
        cur = line[3:].strip().replace(chr(92), "/")
    elif line.startswith("DA:"):
        h = int(line[3:].split(",")[1])
        for a in areas:
            if a in cur:
                tot[a] += 1
                hit[a] += h > 0
for a in areas:
    if tot[a]:
        print(f"{a:24} {100 * hit[a] / tot[a]:5.1f}%  ({hit[a]}/{tot[a]})")
PY
exit $status
