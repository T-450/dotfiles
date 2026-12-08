# Keybindings

The user session is niri with the Noctalia shell. Binds live in `niri/.config/niri/keybinds.kdl` (upstream niri, with this desktop's commands substituted).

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
| Alt+Space, Alt+F1 | Noctalia's launcher (`noctalia msg panel-toggle launcher`) |
| Super+V | float / tile the focused window |
| Super+P | Thunar |
| Super+Alt+L, XF86PowerOff | Noctalia's session menu (lock, suspend, log out, reboot, power off) |
| XF86Suspend | `noctalia msg session lock-and-suspend` |
| XF86Sleep | `systemctl hibernate` |
| Super+Shift+E, Ctrl+Alt+Delete | quit niri (log out) without asking |
| Super+Shift+Escape | Noctalia's lock screen (`noctalia msg session lock`), the same lock idle and suspend use |
| Print | niri's screenshot UI |
| Shift+Print | niri `screenshot-screen` |
| Alt+Print | niri `screenshot-window` (the focused window) |
| Ctrl+Print | `gpurecord toggle` |
| XF86 audio | Noctalia volume up, down (5%, capped at 100%), mute, mic mute, with its OSD |
| XF86 brightness | Noctalia brightness up / down, with its OSD |
| XF86 play, next, prev | playerctl |

Pointer: hovering a window focuses it without scrolling the view, keyboard focus moves the pointer
along, and the pointer hides while typing and after 3 s still.
