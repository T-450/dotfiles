#!/usr/bin/env bash
# waydroid/setup.sh: ufw rules for the waydroid0 bridge (DHCP, DNS and routed internet traffic).
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

# base/root/etc/ufw/ufw.conf enables ufw with default-drop on input and forward; waydroid-net.sh
# adds nftables rules in its own table, which ufw's filter table still drops unless waydroid0 is
# explicitly allowed. Return traffic is already accepted by ufw's RELATED,ESTABLISHED forward rule.
ufw_rule() {
	local tuple=$1
	shift
	grep -qxF "$tuple" /etc/ufw/user.rules 2>/dev/null && return 0
	if [[ ! -d /usr/lib/modules/$(uname -r) ]] && ! systemctl is-active -q ufw.service; then
		# Fresh install whose pacman -Syu upgraded the running kernel away: ufw aborts in initcaps
		# when ENABLED=yes and netfilter modules are gone. Write the rule offline; next boot loads it.
		sudo sed -i 's/^ENABLED=yes$/ENABLED=no/' /etc/ufw/ufw.conf
		sudo ufw "$@" >/dev/null || { sudo sed -i 's/^ENABLED=no$/ENABLED=yes/' /etc/ufw/ufw.conf; return 1; }
		sudo sed -i 's/^ENABLED=no$/ENABLED=yes/' /etc/ufw/ufw.conf
	else
		sudo ufw "$@" >/dev/null
	fi
	echo "ufw     $*"
}

ufw_rule '### tuple ### allow udp 67 0.0.0.0/0 any 0.0.0.0/0 in_waydroid0' \
	allow in on waydroid0 to any port 67 proto udp
ufw_rule '### tuple ### allow any 53 0.0.0.0/0 any 0.0.0.0/0 in_waydroid0' \
	allow in on waydroid0 to any port 53
ufw_rule '### tuple ### route:allow any any 0.0.0.0/0 any 0.0.0.0/0 in_waydroid0' \
	route allow in on waydroid0
