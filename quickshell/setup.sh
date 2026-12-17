#!/usr/bin/env bash
# quickshell/setup.sh: wire /usr/share/dhrruvsharma-shell into ~/.config/quickshell (copying the
# three root QML entrypoints so Quickshell.shellDir resolves to ~/.config/quickshell, symlinking
# read-only QML dirs), seed missing runtime state from defaults/, expose repo wallpapers in
# ~/Pictures/wallpapers, set the default wallpaper if none is set, and build ipc-commands.json.
# Idempotent: a second run prints nothing. Usage: setup.sh
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"

pkg=/usr/share/dhrruvsharma-shell
cfg=${XDG_CONFIG_HOME:-$HOME/.config}/quickshell
state=${XDG_STATE_HOME:-$HOME/.local/state}/quickshell
default_wall=$HOME/.local/share/backgrounds/reign-of-telemetry.jpg

[[ -d $pkg ]] || { echo "quickshell/setup.sh: $pkg missing (run install.sh --packages)" >&2; exit 1; }

ensure_dir() {
	local d
	for d; do
		[[ -d $d ]] && continue
		mkdir -p "$d"
		echo "mkdir   $d"
	done
}

ensure_link() {
	local target=$1 link=$2
	if [[ -L $link && $(readlink -- "$link") == "$target" ]]; then
		return 0
	fi
	ln -sfn -- "$target" "$link"
	echo "link    $link -> $target"
}

ensure_copy() {
	local src=$1 dst=$2
	if [[ -f $dst && ! -L $dst ]] && cmp -s -- "$src" "$dst"; then
		return 0
	fi
	cp -f -- "$src" "$dst"
	echo "install $dst"
}

ensure_dir "$cfg" "$cfg/colors" "$cfg/config" "$state" \
	"$HOME/Pictures/wallpapers" "$HOME/Pictures/avatars" \
	"$HOME/Pictures/Screenshots" "$HOME/Videos/recordings" \
	"$HOME/.cache/quickshell" "$HOME/.local/share/quickshell"

# Copy the three top-level entrypoints so Quickshell.shellDir is ~/.config/quickshell (writable),
# never /usr/share/dhrruvsharma-shell (root-owned read-only).
for f in shell.qml Lock.qml LockPreview.qml; do
	ensure_copy "$pkg/$f" "$cfg/$f"
done

# Read-only QML trees and assets from the package.
for d in aikira components Core defaults files firefox modules Osd quotes scripts services settings shaders utils Widgets; do
	ensure_link "$pkg/$d" "$cfg/$d"
done

# Writable subdirs that mix packaged QML with runtime/themed files (colors/Colors.json is stowed by
# install.sh --link; config/workspacedisc.json is written by the Customizer).
for f in Colors.qml qmldir; do
	ensure_link "$pkg/colors/$f" "$cfg/colors/$f"
done
for f in Appearance.qml AppearanceConfig.qml; do
	ensure_link "$pkg/config/$f" "$cfg/config/$f"
done

# Seed runtime state files once from defaults/ (skipping colors/Colors.json, owned by theme).
# Default desktop theme and lock screen start on "hud" to pair with the military/cyberwarfare
# wallpapers; the user can switch across all 17 themes anytime in the Customizer.
if [[ ! -e $cfg/desktoptheme.json ]]; then
	cat >"$cfg/desktoptheme.json" <<'JSON'
{
    "appliedTheme": "hud",
    "lastTheme": "hud",
    "matchLock": true,
    "screenEffect": "subtle",
    "theme": "hud"
}
JSON
	echo "config  $cfg/desktoptheme.json"
fi
if [[ ! -e $cfg/lockscreen.json ]]; then
	cat >"$cfg/lockscreen.json" <<'JSON'
{
    "active": [
        "hud"
    ],
    "last": "",
    "shuffle": false
}
JSON
	echo "config  $cfg/lockscreen.json"
fi

while IFS= read -r -d '' src; do
	rel=${src#"$pkg/defaults/"}
	[[ $rel == colors/Colors.json || $rel == desktoptheme.json || $rel == lockscreen.json ]] && continue
	dst=$cfg/$rel
	[[ -e $dst ]] && continue
	mkdir -p "$(dirname "$dst")"
	cp -- "$src" "$dst"
	[[ $rel == lyrics.json ]] && chmod 600 "$dst"
	echo "config  $dst"
done < <(find "$pkg/defaults" -type f -print0 | sort -z)

# Expose the repo's wallpapers in ~/Pictures/wallpapers for the Swatch Deck picker.
for w in "$HOME/.local/share/backgrounds"/*; do
	[[ -e $w ]] || continue
	ensure_link "$w" "$HOME/Pictures/wallpapers/$(basename -- "$w")"
done

# Default wallpaper on first install (preserved once the user picks another).
if [[ -e $default_wall ]]; then
	[[ -e $HOME/.cache/current_wallpaper ]] || ensure_link "$default_wall" "$HOME/.cache/current_wallpaper"
	[[ -e $HOME/.cache/current_wallpaper_source ]] || ensure_link "$default_wall" "$HOME/.cache/current_wallpaper_source"
fi

# GitHub contributions widget starts disabled until the user sets a username via IPC.
if [[ ! -e $HOME/.local/share/quickshell/github.json ]]; then
	printf '{\n    "username": ""\n}\n' >"$HOME/.local/share/quickshell/github.json"
	echo "config  $HOME/.local/share/quickshell/github.json"
fi

# Generate ipc-commands.json for the notes drawer and edge line's Commands tile when inputs change.
[[ -s $cfg/ipc-commands.json ]] || rm -f "$state/ipc-commands.stamp"
{
	pacman -Q dhrruvsharma-shell 2>/dev/null || true
	cat "${XDG_CONFIG_HOME:-$HOME/.config}/niri"/*.kdl 2>/dev/null || true
} | when_changed "$state/ipc-commands.stamp" \
	bash -c 'python3 "$1/scripts/gen-ipc-commands.py" && echo "config  $2/ipc-commands.json"' _ "$pkg" "$cfg"
