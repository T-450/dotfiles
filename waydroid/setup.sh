#!/usr/bin/env bash
# waydroid/setup.sh: ufw rules for the waydroid0 bridge (DHCP, DNS and routed internet traffic).
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

# waydroid-net.sh adds nftables rules in its own table, which ufw's filter table still drops unless
# waydroid0 is explicitly allowed. Return traffic is already accepted by ufw's RELATED,ESTABLISHED
# forward rule.
ufw_rule '### tuple ### allow udp 67 0.0.0.0/0 any 0.0.0.0/0 in_waydroid0' \
	allow in on waydroid0 to any port 67 proto udp
ufw_rule '### tuple ### allow any 53 0.0.0.0/0 any 0.0.0.0/0 in_waydroid0' \
	allow in on waydroid0 to any port 53
ufw_rule '### tuple ### route:allow any any 0.0.0.0/0 any 0.0.0.0/0 in_waydroid0' \
	route allow in on waydroid0
