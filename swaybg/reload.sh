#!/usr/bin/env bash
# swaybg/reload.sh: re-apply the current wallpaper after theme set. Do not rewrite the link:
# a pick of the rendered wallpaper.png is a symlink, and theme set replaces that file in place.
systemctl --user -q is-active graphical-session.target || exit 0
exec "$HOME/.local/bin/wallpaper-set" --apply
