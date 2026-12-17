#!/usr/bin/env bash
# waybar/reload.sh: reload waybar's CSS and clock config in place after `theme set`. Usage: reload.sh
systemctl --user -q is-active waybar.service || exit 0
exec systemctl --user reload waybar.service
