#!/usr/bin/env bash
# network-control.sh: fuzzel menu for NetworkManager WiFi toggle, scan, saved connections, and nmtui. Usage: network-control.sh
set -euo pipefail
fuzzel_menu=$HOME/.config/waybar/scripts/fuzzel-menu.sh

notify_status() { notify-send "Network Manager" "$1"; }

toggle_wifi() {
	if [[ $(nmcli radio wifi) == enabled ]]; then
		nmcli radio wifi off
		notify_status "WiFi Disabled"
	else
		nmcli radio wifi on
		notify_status "WiFi Enabled"
	fi
}

scan_menu() {
	notify_status "Scanning for networks..."
	nmcli dev wifi rescan >/dev/null 2>&1 || true
	local networks opt_back="󰌍 Back" sel ssid sec pass
	networks=$(nmcli -t -f BARS,SSID,SECURITY dev wifi list | awk -F: '$2 != "" && !seen[$2]++ {print $1"  "$2" ("$3")"}')
	sel=$(printf '%s\n%s\n' "$opt_back" "$networks" | "$fuzzel_menu" --dmenu --prompt="Select Network: " --width 50 || true)
	[[ -n $sel ]] || exit 0
	[[ $sel == "$opt_back" ]] && { main_menu; return; }

	ssid=$(sed -E 's/^[^ ]+  //; s/ \([^)]*\)$//' <<<"$sel")
	if nmcli connection show "$ssid" >/dev/null 2>&1; then
		notify_status "Connecting to $ssid..."
		nmcli connection up "$ssid" && notify_status "Connected to $ssid" || notify_status "Failed to connect to $ssid"
	else
		sec=$(grep -o '([^)]*)$' <<<"$sel" || true)
		if [[ $sec == *--* || $sec == "()" ]]; then
			notify_status "Connecting to open network: $ssid"
			nmcli dev wifi connect "$ssid" && notify_status "Connected to $ssid" || notify_status "Failed to connect to $ssid"
		else
			pass=$(printf '' | "$fuzzel_menu" --dmenu --prompt="Password for $ssid: " --password --width 40 || true)
			[[ -n $pass ]] || return 0
			notify_status "Connecting to $ssid..."
			nmcli dev wifi connect "$ssid" password "$pass" && notify_status "Connected to $ssid" || notify_status "Connection failed"
		fi
	fi
}

saved_menu() {
	local saved opt_back="󰌍 Back" sel
	saved=$(nmcli -t -f NAME,TYPE connection show | awk -F: '$2 == "802-11-wireless" {print $1}' | sort)
	sel=$(printf '%s\n%s\n' "$opt_back" "$saved" | "$fuzzel_menu" --dmenu --prompt="Saved Networks: " --width 40 || true)
	[[ -n $sel ]] || exit 0
	[[ $sel == "$opt_back" ]] && { main_menu; return; }
	notify_status "Connecting to $sel..."
	nmcli connection up "$sel" && notify_status "Connected to $sel" || notify_status "Failed to connect"
}

main_menu() {
	local wifi_status eth_con wifi_icon wifi_opt cur status_msg="" opt_toggle opt_scan opt_saved opt_nmtui choice
	wifi_status=$(nmcli radio wifi)
	eth_con=$(nmcli -t -f TYPE,STATE,CONNECTION dev status | awk -F: '$1=="ethernet" && $2=="connected" {print $3; exit}')
	[[ -n $eth_con ]] && status_msg="Eth: $eth_con  "

	if [[ $wifi_status == enabled ]]; then
		wifi_icon="󰤨"
		wifi_opt="Disable WiFi"
		cur=$(nmcli -t -f ACTIVE,SSID dev wifi | awk -F: '$1=="yes" {print $2; exit}')
		if [[ -n $cur ]]; then status_msg+="WiFi: $cur"; else status_msg+="WiFi: On"; fi
	else
		wifi_icon="󰤭"
		wifi_opt="Enable WiFi"
		status_msg+="WiFi: Off"
	fi

	opt_toggle="$wifi_icon $wifi_opt"
	opt_scan="󰂰 Scan for Networks"
	opt_saved="󰯂 Saved Connections"
	opt_nmtui="󰐝 Open NMTUI"

	choice=$(printf '%s\n%s\n%s\n%s\n' "$opt_toggle" "$opt_scan" "$opt_saved" "$opt_nmtui" |
		"$fuzzel_menu" --dmenu --prompt="Network ($status_msg): " --width 45 || true)
	[[ -n $choice ]] || exit 0

	case "$choice" in
	"$opt_toggle") toggle_wifi; main_menu ;;
	"$opt_nmtui") ghostty -e nmtui & ;;
	"$opt_scan") scan_menu ;;
	"$opt_saved") saved_menu ;;
	esac
}

main_menu
