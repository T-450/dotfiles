#!/usr/bin/env bash
# volume-control.sh: fuzzel menu for PipeWire sink volume, mute, and default output selection. Usage: volume-control.sh
set -euo pipefail
fuzzel_menu=$HOME/.config/waybar/scripts/fuzzel-menu.sh

vol_info=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)
vol_level=$(awk '{printf "%.0f", $2 * 100}' <<<"$vol_info")
if grep -q "MUTED" <<<"$vol_info"; then
	status="Muted"
else
	status="${vol_level}%"
fi

sinks=$(pactl list sinks short 2>/dev/null | awk '{print $2}' || true)
opt_mute="󰝟 Toggle Mute"
opt_100=" Set Volume 100%"
opt_50=" Set Volume 50%"
opt_0=" Set Volume 0%"

menu=$(printf '%s\n%s\n%s\n%s' "$opt_mute" "$opt_100" "$opt_50" "$opt_0")
if [[ -n $sinks ]]; then
	menu="$menu"$'\n'"──────────────────"$'\n'"$sinks"
fi

choice=$(printf '%s\n' "$menu" | "$fuzzel_menu" --dmenu --prompt="Volume ($status): " --width 45 || true)
[[ -n $choice ]] || exit 0

case "$choice" in
"$opt_mute") wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
"$opt_100") wpctl set-volume @DEFAULT_AUDIO_SINK@ 1.0 ;;
"$opt_50") wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.5 ;;
"$opt_0") wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.0 ;;
"──────────────────") ;;
*)
	if pactl set-default-sink "$choice" 2>/dev/null; then
		notify-send "Audio" "Switched output to $choice"
	fi
	;;
esac
