#!/usr/bin/env bash
# sbx/setup.sh: sbx settings (state in sbx's daemon, not a file). The Copilot kits are published on
# ghcr (github.com/T-450/sbx-agents), so ghcr.io/t-450/ joins the kit sources Docker allows by
# default. Telemetry off. Each setting is written only when it differs.
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"
command -v sbx >/dev/null || exit 0
# sbx starts its daemon on demand; where it can't run (no KVM, e.g. a CI VM), there is nothing to set.
sbx settings get telemetry.disabled &>/dev/null || { echo "skip    sbx settings (daemon unavailable)"; exit 0; }
set_() {
	[[ $(sbx settings get "$1" 2>/dev/null) == "$2" ]] && return 0
	# administrator settings need a signed-in sbx (a fresh machine, CI): skip them until `sbx login`
	if sbx settings set "$1" "$2" >/dev/null 2>&1; then
		echo "config  sbx $1"
	else
		echo "skip    sbx $1 (sign in first: sbx login)"
	fi
}
set_ telemetry.disabled true
set_ kit.allowedSources '["docker.io/","dhi.io/","ghcr.io/t-450/"]'
