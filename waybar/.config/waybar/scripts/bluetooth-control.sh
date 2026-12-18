#!/usr/bin/env bash
# bluetooth-control.sh: fuzzel menu for Bluetooth power, scan, pair, connect, trust, and removal. Usage: bluetooth-control.sh
set -euo pipefail
fuzzel_menu=$HOME/.config/waybar/scripts/fuzzel-menu.sh

if ! bluetoothctl show 2>/dev/null | grep -q "Powered: yes"; then
	choice=$(printf 'Yes\nNo\n' | "$fuzzel_menu" --dmenu --prompt="Bluetooth is OFF. Turn ON? " --lines 2 --width 30 || true)
	[[ $choice == Yes ]] || exit 0
	bluetoothctl power on
	sleep 1
fi

device_list=$(bluetoothctl devices | sed 's/^Device //' || true)
opt_scan="󰂰 Scan for new devices"
if [[ -n $device_list ]]; then
	full_list="$opt_scan"$'\n'"$device_list"
else
	full_list="$opt_scan"
fi

selected=$(printf '%s\n' "$full_list" | "$fuzzel_menu" --dmenu --prompt="Bluetooth Devices: " --width 50 || true)
[[ -n $selected ]] || exit 0

if [[ $selected == "$opt_scan" ]]; then
	notify-send "Bluetooth" "Scanning for 10 seconds..."
	bluetoothctl --timeout 10 scan on >/dev/null 2>&1 || true
	exec "$0"
fi

mac=${selected%% *}
dev_name=${selected#* }

action=$(printf 'Connect\nPair\nDisconnect\nTrust\nUntrust\nRemove\n' |
	"$fuzzel_menu" --dmenu --prompt="$dev_name Action: " --lines 6 --width 30 || true)
[[ -n $action ]] || exit 0

case "$action" in
Connect)
	notify-send "Bluetooth" "Connecting to $dev_name..."
	bluetoothctl connect "$mac" && notify-send "Bluetooth" "Connected to $dev_name" || notify-send "Bluetooth" "Failed to connect to $dev_name"
	;;
Pair)
	notify-send "Bluetooth" "Pairing with $dev_name..."
	bluetoothctl pair "$mac" && notify-send "Bluetooth" "Paired with $dev_name" || notify-send "Bluetooth" "Failed to pair with $dev_name"
	;;
Disconnect)
	bluetoothctl disconnect "$mac"
	notify-send "Bluetooth" "Disconnected $dev_name"
	;;
Trust)
	bluetoothctl trust "$mac"
	notify-send "Bluetooth" "Trusted $dev_name"
	;;
Untrust)
	bluetoothctl untrust "$mac"
	notify-send "Bluetooth" "Untrusted $dev_name"
	;;
Remove)
	bluetoothctl remove "$mac"
	notify-send "Bluetooth" "Removed $dev_name"
	;;
esac
