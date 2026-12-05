#!/usr/bin/env bash
# keybindings: the session cheatsheet is niri's overlay, not mango-keys.
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
binds=$ROOT/lxqt/.config/lxqt/wayland/niri/keybinds.kdl
grep -q 'show-hotkey-overlay' "$binds" || fail "niri hotkey overlay bind" "$binds"
pass "niri hotkey overlay bind"
grep -q 'spawn "walker"' "$binds" || fail "launcher is walker"
pass "launcher is walker"
grep -q 'hyprlock' "$binds" || fail "lock is hyprlock"
pass "lock is hyprlock"
grep -q 'spawn "lxqt-runner"' "$binds" && fail "lxqt-runner bind remains"
pass "lxqt-runner is not bound"
