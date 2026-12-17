#!/usr/bin/env bash
# mako/reload.sh: re-read ~/.config/mako/config after `theme set`. Usage: reload.sh
systemctl --user -q is-active mako.service || exit 0
exec systemctl --user reload mako.service
