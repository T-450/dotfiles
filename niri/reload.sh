#!/usr/bin/env bash
# niri/reload.sh: after `theme set`, niri re-reads the rendered visual.kdl. Outside a session there
# is nothing to reload.
[[ -n ${NIRI_SOCKET:-} ]] || exit 0
exec niri msg action load-config-file
