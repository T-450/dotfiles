#!/usr/bin/env bash
# keybindings: the session cheatsheet is niri's overlay.
set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/../lib.sh"
binds=$ROOT/niri/.config/niri/keybinds.kdl
grep -q 'show-hotkey-overlay' "$binds" || fail "niri hotkey overlay bind" "$binds"
pass "niri hotkey overlay bind"
grep -q 'qs ipc call launcherWindow toggle' "$binds" || fail "launcher is Quickshell's"
pass "launcher is Quickshell's"
grep -q 'qs-lock' "$binds" || fail "lock is Quickshell's"
pass "lock is Quickshell's"
grep -q 'spawn "walker"' "$binds" && fail "walker bind remains"
pass "walker is not bound"
grep -q 'hyprlock' "$binds" && fail "hyprlock bind remains"
pass "hyprlock is not bound"
grep -q 'screenshot;' "$binds" || fail "Print is niri screenshot"
pass "Print is niri screenshot"
