#!/usr/bin/env bash
# lxqt/reload.sh: after `theme set`, niri re-reads the rendered kdl, and pcmanfm-qt shows the new
# palette's isoform.png when that is the desktop wallpaper (it keeps the old picture until it is
# set again); any other pick is left alone. Outside a session there is nothing to reload.
if [[ -n ${NIRI_SOCKET:-} ]]; then
	niri msg action load-config-file
fi
wall=$HOME/.local/share/backgrounds/isoform.png
pgrep -x pcmanfm-qt >/dev/null || exit 0
grep -qxF "Wallpaper=$wall" "$HOME/.config/pcmanfm-qt/lxqt/settings.conf" 2>/dev/null || exit 0
exec pcmanfm-qt --set-wallpaper "$wall"
