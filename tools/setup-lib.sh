# shellcheck shell=bash
# tools/setup-lib.sh: helpers for <app>/setup.sh and install.sh (sourced): enable_system,
# user_bus, default_app, ufw_rule, retry, when_changed. A helper that changes state checks it first
# and acts (and prints) only on a difference, so a second run is silent.
# Usage in a setup.sh:  . "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"
set -euo pipefail
# Ctrl+C ends the run. yay and pacman catch SIGINT and exit 1, so without this bash can't tell an
# interrupt from a failure and retry() would run them again.
trap 'echo "interrupted" >&2; exit 130' INT
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)

# enable_system [--boot] UNIT...: enable system units not enabled yet, and start them unless
# --boot is given (enable without --now). A display manager (greetd.service) takes over a VT and
# must wait for the next boot: --now would hijack the active session or TTY mid-install. A unit
# that can't start because this run's pacman -Syu upgraded the kernel away (its modules are gone
# until the reboot into the new one; ufw needs netfilter's) stays enabled, so that boot starts it;
# its journal tail shows why. Any other failure to start stops the run.
enable_system() {
	local now=--now u
	if [[ ${1:-} == --boot ]]; then
		now=
		shift
	fi
	for u; do
		[[ $(systemctl is-enabled "$u" 2>/dev/null) == enabled ]] && continue
		if sudo systemctl enable ${now:+"$now"} "$u"; then
			if [[ -n $now ]]; then
				echo "enable  $u"
			else
				echo "enable  $u (at the next boot)"
			fi
		elif [[ -n $now && ! -d /usr/lib/modules/$(uname -r) && $(systemctl is-enabled "$u" 2>/dev/null) == enabled ]]; then
			sudo journalctl -b -u "$u" -n 5 --no-pager >&2 || true
			echo "enable  $u (starts at the next boot: the running kernel $(uname -r) was upgraded away)"
		else
			return 1
		fi
	done
}

# user_bus: true when a user systemd/dbus session is reachable (not in a bare VM or chroot)
user_bus() { systemctl --user show-environment &>/dev/null; }

# default_app DESKTOP TYPE...: make DESKTOP (an installed .desktop file) the default for each MIME
# type that has another default (~/.config/mimeapps.list, through GLib like every app reads it)
default_app() {
	local desktop=$1 t n=0
	shift
	for t; do
		[[ $(gio mime "$t" 2>/dev/null | head -1) == *": $desktop" ]] && continue
		gio mime "$t" "$desktop" >/dev/null && n=$((n + 1))
	done
	((n == 0)) || echo "default $desktop for $n type(s)"
}

# ufw_rule TUPLE ARGS...: add a ufw rule (`sudo ufw ARGS...`) unless /etc/ufw/user.rules already
# holds TUPLE, the "### tuple ###" line ufw writes for it. base/root/etc/ufw/ufw.conf enables ufw
# with default-drop on input and forward, so an app that serves other machines opens its port here.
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

# git has no stall timeout (pacman has one): a fetch whose server stops sending hangs forever
# instead of failing into retry (a helix grammar fetch from codeberg hung a build for an hour).
# Exported, so it reaches the git that makepkg, yay and cargo build scripts run.
export GIT_HTTP_LOW_SPEED_LIMIT=${GIT_HTTP_LOW_SPEED_LIMIT:-1000}
export GIT_HTTP_LOW_SPEED_TIME=${GIT_HTTP_LOW_SPEED_TIME:-60}

retry() { # retry CMD...: up to 3 attempts; a mirror that stalls on one file must not fail the run
	local i
	for i in 1 2 3; do
		"$@" && return 0
		((i < 3)) && echo "retry   attempt $i of 3 failed: $*; again in 15s" >&2 && sleep 15
	done
	return 1
}

# when_changed STAMP CMD...: run CMD when the inputs on stdin (file contents, `pacman -Q` lines)
# hash differently from the last run that succeeded, whose sha256 STAMP holds. A failed CMD leaves
# STAMP as it was, so the next run tries again. bash ignores set -e inside a tested command, so CMD
# chains its steps with &&.
when_changed() {
	local stamp=$1 sum
	shift
	sum=$(sha256sum | cut -d' ' -f1)
	[[ $(cat -- "$stamp" 2>/dev/null) == "$sum" ]] && return 0
	"$@" || return
	echo "$sum" >"$stamp"
}
