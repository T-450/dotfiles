# Session

**greetd** runs ReGreet in a greeter-only niri (`/etc/greetd/niri.kdl`; see [greeter](apps/greeter.md)). Logging in starts [niri](apps/niri.md) through `niri-session` (`/usr/share/wayland-sessions/niri.desktop`, the only session ReGreet lists).

`niri-session` runs `niri.service` (`niri --session`): niri imports `WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE NIRI_SOCKET` into the user manager and starts `graphical-session.target`. Every daemon is a user unit with `PartOf=`/`After=`/`Requisite=graphical-session.target` and `WantedBy=graphical-session.target`, so none starts outside a session: [Waybar](apps/waybar.md), [Mako](apps/mako.md), [swaybg](apps/swaybg.md), [swayidle](apps/swayidle.md), [cliphist](apps/clipboard.md), `polkit-gnome`, `miri`, `niriusd` and `blueman-applet`. There is **no `exec_once` or `spawn-at-startup` autostart**, on purpose; add new daemons as units the same way.

- Environment for units: `niri/.config/environment.d/10-wayland.conf` (relogin). The same values are in the niri config's `environment` block, because niri's children never see `environment.d`. `TERMINAL=ghostty`, `QT_QPA_PLATFORMTHEME=lxqt` (Qt styling through `lxqt-qtplugin`, see [qt](apps/qt.md)) and `GTK_CSD=0` are in both.
- Wayland is the session. GTK, SDL, Firefox and Electron pick Wayland on their own. X11 programs need `xwayland-satellite` (niri talks to it; the package is not bundled).
- Logout is Log out in `powermenu` (Super+X), right-clicking the power pill, or Mod+Shift+E: niri quits, `niri.service` ends, and `graphical-session.target`, bound to it, stops every unit. Linger keeps the user manager up for the next login.
- The repo's units are links in `~/.config/systemd/user/`. systemd treats a linked unit file as "linked", and `systemctl --user disable` (or `reenable`) **deletes that link**. Stop units with `systemctl --user stop`; to change which units run, change the repo and run `./install.sh`. It restarts a running unit whose file changed, so the change applies at once. If a link went missing, `./install.sh --check` reports it and `./install.sh --link` restores it.
- `swaybg.service` owns the desktop wallpaper (`~/.local/state/wallpaper/current`, changed with `wallpaper-set` / `wallpaper-picker`). Nothing else paints the background.

## Idle

`swayidle.service` ([swayidle](apps/swayidle.md)): lock via `gtklock -d` at 5 min and displays off at 10 min; a playing video or any other idle inhibitor holds both off. Displays off is `niri-idle sleep` (holds a lid inhibitor while an external display is connected, then `niri msg action power-off-monitors`); `niri-idle wake` on activity powers monitors on and releases the inhibitor. logind counts only enabled external displays as docked, so with the lid closed and every display asleep it would suspend the laptop: while an external display is connected, `sleep` first starts `niri-idle-lid.service` (transient, `systemd-inhibit --what=handle-lid-switch`), which ends when `wake` has an external display on again or the last one is unplugged (then a closed lid suspends). That inhibitor blocks logind only; logind is the only lid handler. `swayidle` locks before every suspend (`before-sleep`), so a closed lid resumes locked. Every `swayidle.service` start runs `niri-idle wake`, so a restart while idle can't leave the lid inhibited. `systemd-inhibit --list` shows the inhibitor.

## Debugging

```bash
systemctl --user --failed
journalctl --user -b -u graphical-session.target
systemctl --user status graphical-session.target
systemctl --user show-environment | grep -E 'WAYLAND_DISPLAY|XDG_CURRENT_DESKTOP|NIRI_SOCKET'
busctl --user list | grep -iE 'portal|Notifications'
niri msg version
```
