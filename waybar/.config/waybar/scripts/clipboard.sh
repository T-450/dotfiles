#!/usr/bin/env bash
# clipboard.sh [--show|--clear]: show cliphist picker or clear clipboard history. Usage: clipboard.sh {--show|--clear}
set -euo pipefail
case "${1:-}" in
--show) exec "$HOME/.local/bin/clipboard-history" ;;
--clear)
	cliphist wipe
	notify-send "Clipboard" "History cleared"
	;;
*)
	echo "Usage: $0 {--show|--clear}" >&2
	exit 1
	;;
esac
