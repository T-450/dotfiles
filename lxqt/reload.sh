#!/usr/bin/env bash
# niri reads the rendered kdl. Outside a niri session there is nothing to reload.
[[ -n ${NIRI_SOCKET:-} ]] || exit 0
niri msg action load-config-file
