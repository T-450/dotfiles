#!/usr/bin/env bash
# noctalia/reload.sh: after `theme set`, restart the shell so it reads the new palette, mode and
# wallpaper (isoform.png keeps its path, so nothing else tells it the picture changed).
# try-restart: outside a session the unit is not running and nothing happens.
exec systemctl --user try-restart noctalia.service
