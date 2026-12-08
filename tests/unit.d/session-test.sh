#!/usr/bin/env bash
# a live session: every repo unit is active (or skipped by its condition), and the theme reloads
# cleanly.
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
require_session
failed=$(systemctl --user --failed --no-legend --plain | awk '{print $1}')
[[ -z $failed ]] || fail "no failed user units" "$failed"
pass "no failed user units"
for f in "$ROOT"/*/.config/systemd/user/*.service; do
	u=$(basename "$f")
	[[ $u == runner-up.service ]] && continue
	# a unit whose condition was checked and rules this machine out (no Bluetooth adapter) is
	# skipped, not down; a unit never started reads ConditionResult=no too, with no timestamp
	cond=$(systemctl --user show -P ConditionResult -P ConditionTimestampMonotonic "$u" | paste -sd' ')
	[[ $cond == "no "[1-9]* ]] && continue
	systemctl --user -q is-active "$u" || fail "$u is active"
done
pass "every session unit is active"
