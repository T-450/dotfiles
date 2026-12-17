#!/usr/bin/env bash
# fuzzel-menu.sh [FUZZEL_ARGS...]: single-instance fuzzel wrapper so concurrent bar clicks drop cleanly. Usage: fuzzel-menu.sh [ARGS...]
set -euo pipefail
if pgrep -x fuzzel >/dev/null 2>&1; then
	exit 0
fi
exec fuzzel "$@"
