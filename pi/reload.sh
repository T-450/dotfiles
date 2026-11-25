#!/usr/bin/env bash
# pi/reload.sh: switch Pi's active theme to the new palette (run by `theme set`); Pi hot-reloads settings.json.
set -euo pipefail
agent=${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}
settings=$agent/settings.json
[[ -f $settings && -e $agent/themes/$THEME_SLUG.json ]] || exit 0
new=$(jq --tab --arg t "$THEME_SLUG" '.theme = $t' "$settings")
[[ $new == "$(jq --tab . "$settings")" ]] && exit 0
printf '%s\n' "$new" >"$settings.tmp" && mv "$settings.tmp" "$settings"
