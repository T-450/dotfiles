#!/usr/bin/env bash
# mediaplayer.sh: emit Waybar custom/player JSON for the active MPRIS player. Usage: mediaplayer.sh
set -euo pipefail
status=$(playerctl status 2>/dev/null || true)
player=$(playerctl -l 2>/dev/null | head -n1 || true)

if [[ -z $status || $status == Stopped ]]; then
	jq -nc --arg text "" --arg class "stopped" --arg tooltip "No media playing" \
		'{text: $text, class: $class, tooltip: $tooltip}' 2>/dev/null || true
	exit 0
fi

artist=$(playerctl metadata artist 2>/dev/null || true)
title=$(playerctl metadata title 2>/dev/null || true)
if [[ -n $artist && -n $title ]]; then
	text="$artist - $title"
else
	text=${title:-${artist:-$player}}
fi
if ((${#text} > 50)); then
	text="${text:0:47}..."
fi
if [[ $status == Playing ]]; then
	icon="󰐊"
	cls="playing"
else
	icon="󰏤"
	cls="paused"
fi
jq -nc --arg text "$icon $text" --arg class "$cls" --arg tooltip "$player: $status" \
	'{text: $text, class: $class, tooltip: $tooltip}' 2>/dev/null || true
