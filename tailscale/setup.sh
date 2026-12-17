#!/usr/bin/env bash
# tailscale/setup.sh: tailscaled, the daemon that keeps this laptop on your tailnet.
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

# Joining the tailnet is a sign-in, so it stays a manual step: `sudo tailscale up` once.
# tailscaled remembers it across reboots.
enable_system tailscaled.service
