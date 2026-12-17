#!/usr/bin/env bash
# dns/setup.sh: systemd-resolved as the system resolver (encrypted DNS to AdGuard), with
# /etc/resolv.conf on its stub and NetworkManager feeding it.
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

enable_system systemd-resolved.service

stub=/run/systemd/resolve/stub-resolv.conf
if [[ $(readlink /etc/resolv.conf) != "$stub" ]]; then
	sudo ln -sf "$stub" /etc/resolv.conf
	echo "link    /etc/resolv.conf -> $stub"
fi

# A running NetworkManager reads conf.d/50-dns-resolved.conf only on reload.
if systemctl is-active -q NetworkManager.service &&
	[[ $(busctl get-property org.freedesktop.NetworkManager /org/freedesktop/NetworkManager/DnsManager \
		org.freedesktop.NetworkManager.DnsManager Mode 2>/dev/null) != 's "systemd-resolved"' ]]; then
	sudo nmcli general reload conf,dns-full
	echo "reload  NetworkManager (DNS through systemd-resolved)"
fi
