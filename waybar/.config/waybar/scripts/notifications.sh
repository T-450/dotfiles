#!/usr/bin/env bash
# notifications.sh: emit Waybar custom/notifications JSON from makoctl mode and active count. Usage: notifications.sh
set -euo pipefail
modes=$(makoctl mode 2>/dev/null || true)
count=$(makoctl list -j 2>/dev/null | jq -r 'if type == "array" then length else (.data[0] | length) end' 2>/dev/null || echo 0)
[[ $count =~ ^[0-9]+$ ]] || count=0

if grep -qx 'do-not-disturb' <<<"$modes"; then
	jq -nc --arg text "󰂛" --arg class "dnd" --arg tooltip "Do Not Disturb ($count unread)" \
		'{text: $text, class: $class, tooltip: $tooltip}'
elif ((count > 0)); then
	jq -nc --arg text "󰵅 $count" --arg class "has-notifications" --arg tooltip "$count notification(s)" \
		'{text: $text, class: $class, tooltip: $tooltip}'
else
	jq -nc --arg text "󰂚" --arg class "empty" --arg tooltip "No notifications" \
		'{text: $text, class: $class, tooltip: $tooltip}'
fi
