# Keybindings

The user session is niri with the Noctalia shell. Binds live in `niri/.config/niri/keybinds.kdl`
(upstream niri, with this desktop's commands substituted), in groups the cheatsheet shows.

**The modifier names the group, the key the action** ([design](designs/keybindings.md)): Super goes
and opens, Super+Shift carries the focused window or column, Super+Ctrl changes layout and view, Super+Alt moves between monitors.

**Super+/** opens the cheatsheet: a searchable Noctalia panel of every bind in these groups (the community plugin `kenn/keybind-cheatsheet`, which reads `keybinds.kdl`'s `// #"Group"` lines and titles). Every bind has a `hotkey-overlay-title`: without one the cheatsheet guesses a label from the action ("Launch Miri"), and a run of number keys with matching titles folds into one row (Super 1-0: Focus workspace N). Super+Shift+A is niri's own overlay. One key per action: hardware keys (XF86, Print) and the
mouse wheel are the only second ways in.

| Key | Command |
|---|---|
| **Apps** | |
| Super+Return | Ghostty |
| Super+B | the browser: focus the open one (again: the next), else start the default ([nirius](apps/niri.md#add-ons)) |
| Super+E | Thunar: focus the open one, else start it |
| Super+P | a new Thunar window |
| **Shell** | |
| Super+D | Noctalia's launcher |
| Super+Y | clipboard history |
| Super+N | notifications (control center) |
| Super+Shift+N | do not disturb on / off |
| Super+A | control center |
| **Session** | |
| Super+X, XF86PowerOff | Noctalia's session menu (lock, suspend, log out, reboot, power off) |
| Super+Shift+Escape | Noctalia's lock screen, the same lock idle and suspend use |
| XF86Suspend | lock and suspend |
| XF86Sleep | hibernate |
| Super+Shift+E | quit niri (log out) without asking |
| Super+Shift+P | monitors off (any input wakes them) |
| Super+Escape | pass every key to the focused app (remote desktops, VMs); again to stop |
| **Capture** | |
| Print | niri's screenshot UI (select) |
| Shift+Print / Alt+Print | screenshot the screen / the focused window |
| Ctrl+Print | `gpurecord toggle` |
| **Focus** | |
| Super+H/J/K/L | focus left / down / up / right; down/up past a column's last window go on to the next workspace |
| Super+Home / End | first / last column |
| Super+O | overview |
| Super+Q | close the window |
| Alt+Tab, Super+Tab | recent windows switcher (Shift: backwards; Alt+\` / Super+\`: windows of the same app) |
| Super+Shift+V | focus between floating and tiled windows |
| **Move** | |
| Super+Shift+H/J/K/L | move the column or window the same way (a window carries on to the next workspace too) |
| Super+Ctrl+Home / End | move the column first (master-stack: promote it to master) / last |
| Super+[ / ] | the window joins the column on that side, or leaves its column |
| Super+, / . | pull the next window into this column / push the bottom one out |
| Super+Shift+[ / ] | swap the window with the one to the left / right (up and down in a column: Super+Shift+K / J) |
| **Stash** | |
| Super+Shift+Z | stash the window in the scratchpad, or bring a stashed one back |
| Super+Z | show stashed windows, one per press |
| Super+Shift+M / Super+G | mark the window / go to marked windows, one per press |
| Super+Shift+G | go to the urgent window |
| Super+Shift+T | the window follows you between workspaces (toggle) |
| **Workspaces** | |
| Super+1…9 | workspace N; the same key again goes back to the previous workspace |
| Super+0 | workspace 6, the first after the five named ones (with Shift, Alt and Alt+Shift: as 1…9) |
| Super+Shift+1…9 | move the column to workspace N |
| Super+Alt+1…9 | move just the focused window to workspace N, and follow it |
| Super+Alt+Shift+1…9 | send just the focused window to workspace N, stay here |
| Super+U / I | next / previous workspace (Super+Ctrl: carry the column; Super+Shift: move the workspace) |
| **Layout** | |
| Super+Ctrl+Space | this workspace: master-stack / scrolling columns ([miri](apps/niri.md#add-ons)) |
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
| Super+Alt+H/J/K/L | focus the monitor in that direction |
| Super+Shift+Ctrl+H/J/K/L | move the column to that monitor |
| **Media** | |
| XF86 audio | Noctalia volume up, down (5%, capped at 100%), mute, mic mute, with its OSD |
| XF86 brightness | Noctalia brightness up / down, with its OSD |
| XF86 play, next, prev | playerctl |
| **Mouse** | |
| Super+wheel | workspaces (Super+Ctrl: carry the column); sideways or Super+Shift+wheel: columns |

The bar ([noctalia](apps/noctalia.md#bar)): click the Arch A for the launcher, right-click it for
the session menu; click a workspace slot to go there, or scroll over
the slots; click the clock to fold its modules for 6 s, middle-click it for the control center,
right-click it for the launcher.

Pointer: hovering a window focuses it without scrolling the view, keyboard focus moves the pointer
along, and the pointer hides while typing and after 3 s still.

Inside apps: in Pi, Alt+M is the mascot's fidget (a lick in the music's key and a move; [pi](apps/pi.md)).
