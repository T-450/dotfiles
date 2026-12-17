#!/usr/bin/env bash
# ladder/setup.sh: Ladder's login (~/.config/ladder/ladder.env), port 8080 in ufw for the home
# network and the tailnet only, and ladder.service started in a running session.
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

# The login is generated once per machine and never stored in the repo. Ladder reads
# USERPASS=user:password and answers 401 without it.
env=$HOME/.config/ladder/ladder.env
if [[ ! -s $env ]]; then
	mkdir -p -- "${env%/*}"
	(
		umask 077
		printf 'USERPASS=ladder:%s\n' "$(head -c 24 /dev/urandom | base64 | tr -d '/+=')" >"$env"
	)
	echo "config  $env (new Ladder login)"
fi

# 192.168.100.0/24 is the home network behind the Huawei ONT. Another network that happens to use
# the same range still meets the login.
ufw_rule '### tuple ### allow tcp 8080 0.0.0.0/0 any 192.168.100.0/24 in' \
	allow from 192.168.100.0/24 to any port 8080 proto tcp
ufw_rule '### tuple ### allow tcp 8080 0.0.0.0/0 any 0.0.0.0/0 in_tailscale0' \
	allow in on tailscale0 to any port 8080 proto tcp

# Quadlet generates ladder.service from the linked .container file at daemon-reload; boot starts
# it through WantedBy=default.target (linger is on). Start it now too, so it serves before the
# next boot. --no-block: the first start pulls the image, and apps run alphabetically, before
# podman/setup.sh on a fresh install; a failure shows in `systemctl --user --failed`, not here.
if user_bus && ! systemctl --user is-active -q ladder.service; then
	systemctl --user daemon-reload
	systemctl --user start --no-block ladder.service
	echo "start   ladder.service"
fi
