# Keybindings

The user session is niri with the Noctalia shell. Binds live in `niri/.config/niri/keybinds.kdl`
(upstream niri, with this desktop's commands substituted), in groups the cheatsheet shows.

**The modifier names the group, the key the action** ([design](designs/keybindings.md)): Super goes
and opens, Super+Shift carries the focused window or column (Super+Ctrl too: niri's own move
layer), Super+Ctrl changes layout and view, Super+Alt moves between monitors.

**Super+/** opens the cheatsheet (niri's hotkey overlay: every titled bind). Super+Shift+A does the same.

| Key | Command |
|---|---|
| **Apps** | |
| Super+Return, Super+T, F12 | Ghostty |
| Super+B | the default web browser |
| Super+E, Super+P | Thunar |
| **Shell** | |
| Super+D, Alt+Space, Alt+F1 | Noctalia's launcher |
| Super+Y | clipboard history |
| Super+N | notifications (control center) |
| Super+Shift+N | do not disturb on / off |
| Super+A | control center |
| **Session** | |
| Super+X, XF86PowerOff | Noctalia's session menu (lock, suspend, log out, reboot, power off) |
| Super+Shift+Escape | Noctalia's lock screen, the same lock idle and suspend use |
| XF86Suspend | lock and suspend |
| XF86Sleep | hibernate |
| Super+Shift+E, Ctrl+Alt+Delete | quit niri (log out) without asking |
| Super+Shift+P | monitors off (any input wakes them) |
| Super+Escape | pass every key to the focused app (remote desktops, VMs); again to stop |
| **Capture** | |
| Print, Super+Shift+S | niri's screenshot UI (select) |
| Shift+Print / Alt+Print | screenshot the screen / the focused window |
| Ctrl+Print | `gpurecord toggle` |
| **Focus** | |
| Super+H/J/K/L, arrows | focus left / down / up / right; down/up past a column's last window go on to the next workspace |
| Super+Home / End | first / last column |
| Super+O | overview |
| Super+Q | close the window |
| Alt+Tab, Super+Tab | recent windows switcher (Shift: backwards; Alt+\` / Super+\`: windows of the same app) |
| Super+Shift+V | focus between floating and tiled windows |
| **Move** | |
| Super+Shift+H/J/K/L (or Super+Ctrl) | move the column or window the same way (a window carries on to the next workspace too) |
| Super+Ctrl+Home / End | move the column first / last |
| Super+[ / ] | the window joins the column on that side, or leaves its column |
| Super+, / . | pull the next window into this column / push the bottom one out |
| **Workspaces** | |
| Super+1…9 | workspace N; the same key again goes back to the previous workspace |
| Super+Shift+1…9 (or Super+Ctrl) | move the column to workspace N |
| Super+U / I | next / previous workspace (Super+Ctrl: carry the column; Super+Shift: move the workspace) |
| **Layout** | |
| Super+Ctrl+Return | master-stack: the focused window becomes the master (first column, 60%), the rest stack beside it (`niri-master`) |
| Super+R / Super+Shift+R | cycle the column width / window height presets; Super+Ctrl+R resets the height |
| Super+- / = | column width -10% / +10% (with Shift: window height) |
| Super+F / Super+Ctrl+F | maximize the column / fill the remaining width |
| Super+M | maximize the window edge to edge (no gaps), still tiled |
| Super+Shift+F | fullscreen |
| Super+Ctrl+Shift+F | windowed fullscreen: the app goes fullscreen inside its column |
| Super+C / Super+Ctrl+C | center the column / the visible columns |
| Super+W | tabbed column |
| Super+V | float / tile the focused window |
| **Monitors** | |
| Super+Alt+H/J/K/L, Super+Shift+arrows | focus the monitor in that direction |
| Super+Shift+Ctrl+H/J/K/L or arrows | move the column to that monitor |
| **Media** | |
| XF86 audio | Noctalia volume up, down (5%, capped at 100%), mute, mic mute, with its OSD |
| XF86 brightness | Noctalia brightness up / down, with its OSD |
| XF86 play, next, prev | playerctl |
| **Mouse** | |
| Super+wheel | workspaces (Super+Ctrl: carry the column); sideways or Super+Shift+wheel: columns |

The bar is one object ([noctalia](apps/noctalia.md#bar)): click it for the control center,
right-click for the launcher.

Pointer: hovering a window focuses it without scrolling the view, keyboard focus moves the pointer
along, and the pointer hides while typing and after 3 s still.
