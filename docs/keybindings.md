# Keybindings

The user session is LXQt on niri. Binds live in `lxqt/.config/lxqt/wayland/niri/keybinds.kdl` (upstream LXQt, with this desktop's commands substituted).

**Super+/** opens niri's hotkey overlay. That is the cheatsheet. Super+Shift+A does the same.

| Key | Command |
|---|---|
| Super+H/J/K/L | focus left / down / up / right; down/up past a column's last window go on to the next workspace |
| Super+Shift+H/J/K/L | move the column or window the same way (a window carries on to the next workspace too) |
| Super+1…9 | workspace N; the same key again goes back to the previous workspace |
| Alt+Tab, Super+Tab | recent windows switcher (Shift: backwards; Alt+\` / Super+\`: windows of the same app) |
| Super+M | maximize the window edge to edge (no gaps), still tiled |
| Super+Ctrl+Shift+F | windowed fullscreen: the app goes fullscreen inside its column |
| Super+Alt+H/J/K/L | focus the monitor in that direction |
| Super+T, F12 | Ghostty |
| Alt+Space | lxqt-runner |
| Super+V | float / tile the focused window |
| Super+P | pcmanfm-qt |
| Super+Alt+L, XF86PowerOff | `lxqt-leave` |
| Super+Shift+Escape | `gtklock -d` (the palette-styled lock card), the same command swayidle runs |
| Print | niri's screenshot UI |
| Shift+Print | niri `screenshot-screen` |
| Alt+Print | niri `screenshot-window` (the focused window) |
| Ctrl+Print | `gpurecord toggle` |
| XF86 audio | `wpctl` volume up, down, mute, mic mute |
| XF86 brightness | `brightnessctl` 5% up / down (floor is 1) |
| XF86 play, next, prev | playerctl |

Pointer: hovering a window focuses it without scrolling the view, keyboard focus moves the pointer
along, and the pointer hides while typing and after 3 s still.
