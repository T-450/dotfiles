#!/usr/bin/env bash
# waypaper/reload.sh: after `theme set`, show the new palette's isoform.png when it is the desktop
# wallpaper (pcmanfm-qt keeps the old picture until it is set again); any other pick is left alone.
wall=$HOME/.local/share/backgrounds/isoform.png
conf=$HOME/.config/pcmanfm-qt/lxqt/settings.conf
pgrep -x pcmanfm-qt >/dev/null || exit 0
grep -qxF "Wallpaper=$wall" "$conf" 2>/dev/null || exit 0
exec pcmanfm-qt --set-wallpaper "$wall"
