#!/usr/bin/env bash
# vscodium/reload.sh: ask for a window reload when VSCodium is running (run by `theme set`).
# VSCodium reads its extension color themes when the window loads.
pidof -q codium || exit 0
exec notify-send -a theme "Theme: VSCodium" "Reload the window to apply ${THEME_NAME}"
