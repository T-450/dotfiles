# Keybindings

The user session is LXQt on niri. Binds live in `lxqt/.config/lxqt/wayland/niri/keybinds.kdl` (upstream LXQt, with this desktop's commands substituted).

**Mod+Shift+A** opens niri's hotkey overlay. That is the cheatsheet. super+/ was `mango-keys` and does not survive.

| Key | Command |
|---|---|
| Super+T, F12 | Ghostty |
| Alt+Space | Walker |
| Super+V | Walker clipboard |
| Super+Alt+T | float / tile the focused window |
| Super+P | pcmanfm-qt |
| Super+Alt+L, XF86PowerOff | `lxqt-leave` |
| Super+Shift+Escape | hyprlock, the same command swayidle runs |
| Print / Shift+Print | `screenshot full` / `screenshot region` |
| Ctrl+Print | `gpurecord toggle` |
| XF86 audio | `osd-volume` up, down, mute, micmute |
| XF86 brightness | `osd-brightness` up / down (the OSD; `bup`/`bdown` stay the 1% steps) |
| XF86 play, next, prev | playerctl |
