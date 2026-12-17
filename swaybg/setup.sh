#!/usr/bin/env bash
# swaybg/setup.sh: expose the repo's wallpapers in ~/Pictures/wallpapers for wallpaper-picker and
# set ~/.local/state/wallpaper/current to the default wallpaper if none is set.
# Idempotent: a second run prints nothing. Usage: setup.sh
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

state=${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper
default_wall=$HOME/.local/share/backgrounds/reign-of-telemetry.jpg

for d in "$HOME/Pictures/wallpapers" "$state"; do
	[[ -d $d ]] && continue
	mkdir -p "$d"
	echo "mkdir   $d"
done

for w in "$HOME/.local/share/backgrounds"/*; do
	[[ -e $w ]] || continue
	dst=$HOME/Pictures/wallpapers/$(basename -- "$w")
	if [[ -L $dst && $(readlink -- "$dst") == "$w" ]]; then
		continue
	fi
	ln -sfn -- "$w" "$dst"
	echo "link    $dst -> $w"
done

if [[ ! -e $state/current && -e $default_wall ]]; then
	ln -sfn -- "$default_wall" "$state/current"
	echo "link    $state/current -> $default_wall"
fi
