#!/usr/bin/env bash
# swaybg/reload.sh: restart swaybg.service so it picks up THEME_BG_DESKTOP and isoform.png when active (run by `theme set`). Usage: reload.sh
systemctl --user -q is-active graphical-session.target || exit 0
exec systemctl --user try-restart swaybg.service
