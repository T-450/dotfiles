#!/usr/bin/env bash
# keybindings: the session cheatsheet is niri's overlay.
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
binds=$ROOT/lxqt/.config/lxqt/wayland/niri/keybinds.kdl
grep -q 'show-hotkey-overlay' "$binds" || fail "niri hotkey overlay bind" "$binds"
pass "niri hotkey overlay bind"
grep -q 'spawn "lxqt-runner"' "$binds" || fail "launcher is lxqt-runner"
pass "launcher is lxqt-runner"
grep -q 'spawn "gtklock" "-d"' "$binds" || fail "lock is gtklock"
pass "lock is gtklock"
grep -q 'spawn "walker"' "$binds" && fail "walker bind remains"
pass "walker is not bound"
grep -q 'hyprlock' "$binds" && fail "hyprlock bind remains"
pass "hyprlock is not bound"
grep -q 'screenshot;' "$binds" || fail "Print is niri screenshot"
pass "Print is niri screenshot"
