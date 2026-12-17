#!/usr/bin/env bash
# quickshell/reload.sh: after `theme set`, restart quickshell.service so it picks up the atomically
# replaced Colors.json symlink target (and isoform.png when active). try-restart: outside a session
# the unit is not running and nothing happens. Usage: reload.sh
exec systemctl --user try-restart quickshell.service
