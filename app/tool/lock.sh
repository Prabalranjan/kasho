#!/usr/bin/env bash
# Machine-wide build lock (ADR-0008: 8 GB laptop, one Flutter/Gradle job at a time).
#
# Sourced by check.sh and locked.sh, so parallel agents in different worktrees
# queue up instead of running two test runs or builds at once. A lock older
# than 45 minutes is treated as stale (a crashed job) and taken over.
KASHO_LOCK_DIR="D:/dev/kasho-build.lock"

kasho_lock_acquire() {
  local waited=0
  until mkdir "$KASHO_LOCK_DIR" 2>/dev/null; do
    if [ -n "$(find "$KASHO_LOCK_DIR" -maxdepth 0 -mmin +45 2>/dev/null)" ]; then
      echo "lock: taking over a stale lock ($(cat "$KASHO_LOCK_DIR/owner" 2>/dev/null))" >&2
      rm -rf "$KASHO_LOCK_DIR"
      continue
    fi
    if [ $((waited % 60)) -eq 0 ]; then
      echo "lock: waiting for $(cat "$KASHO_LOCK_DIR/owner" 2>/dev/null || echo 'another job')..." >&2
    fi
    sleep 10
    waited=$((waited + 10))
  done
  echo "$(pwd) $*" >"$KASHO_LOCK_DIR/owner"
  trap kasho_lock_release EXIT INT TERM
}

kasho_lock_release() {
  rm -rf "$KASHO_LOCK_DIR"
}
