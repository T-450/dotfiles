#!/usr/bin/env bash
# mousepad/setup.sh: syntax colors from the palette (the "mango" GtkSourceView scheme, rendered by
# theme). Mousepad keeps its settings in GSettings; needs a dbus session, skipped without one.
. "$(dirname -- "${BASH_SOURCE[0]}")/../tools/setup-lib.sh"
# Without a default, text/plain falls to Helix.desktop (Terminal=true); xdg-open runs that in the
# caller's terminal, and from a GUI caller there is none, leaving a headless helix behind.
default_app org.xfce.mousepad.desktop text/plain
if ! user_bus; then
	echo "skip    mousepad settings: no user session bus"
	exit 0
fi
schema=org.xfce.mousepad.preferences.view
if [[ $(gsettings get $schema color-scheme) != "'mango'" ]]; then
	gsettings set $schema color-scheme mango
	echo "gsettings mousepad color-scheme mango"
fi
