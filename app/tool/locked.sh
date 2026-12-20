#!/usr/bin/env bash
# Run any heavy command (flutter build/install/test, build_runner, gradle) under
# the machine-wide build lock, with Flutter on PATH:
#
#   bash app/tool/locked.sh flutter build apk --debug
#   bash app/tool/locked.sh dart run build_runner build
#
# Run it from the app/ folder of your worktree.
set -uo pipefail
export PATH="/d/dev/flutter/bin:$PATH" PUB_CACHE="D:/dev/pub-cache"
# shellcheck source=lock.sh
source "$(dirname "$0")/lock.sh"
kasho_lock_acquire "$*"
"$@"
