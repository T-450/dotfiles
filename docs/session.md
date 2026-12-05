# Session

**greetd** runs ReGreet in a greeter-only niri (`/etc/greetd/niri.kdl`; see [greeter](apps/greeter.md)). Logging in starts LXQt on niri (`startlxqtwayland`, `compositor=niri`).

`startlxqtwayland` execs `niri -c` (not `niri --session`, which would replace `XDG_CURRENT_DESKTOP` and ignore LXQt's kdl) and does not start `graphical-session.target`. That target refuses a manual start and stops when nothing requires it. `lxqt-session-bridge`, spawned from the niri config, imports `WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE NIRI_SOCKET` and starts `lxqt-graphical-session.service`, a remain-after-exit hold unit that requires the target. Every daemon is a user unit with `PartOf=`/`After=`/`Requisite=graphical-session.target` and `WantedBy=graphical-session.target`, so none starts outside a session: swayidle, blueman-applet, and whatever LXQt's own session starts (panel, runner, notification daemon, policykit agent, power management, pcmanfm-qt). There is **no `exec_once` autostart**, on purpose; add new daemons as units the same way.

- Environment for units: `lxqt/.config/environment.d/10-wayland.conf` (relogin). The same values are in the niri config's `environment` block, because niri's children never see `environment.d`. `QT_QPA_PLATFORMTHEME=lxqt` is in both because unit-spawned Qt apps never see `startlxqtwayland`'s export.
- Wayland is the session (`/usr/share/wayland-sessions/lxqt-wayland.desktop`). It is the only session ReGreet lists: the greeter's `XDG_DATA_DIRS` hides plain niri. GTK, SDL, Firefox and Electron pick Wayland on their own; `startlxqtwayland` sets `QT_QPA_PLATFORMTHEME=lxqt`. X11 programs need `xwayland-satellite` (niri talks to it; the package is not bundled).
- Logout is `lxqt-leave`. It ends `lxqt-session`, and the niri config then runs `lxqt-session-quit`, which stops the hold unit before quitting niri. The target refuses a manual stop and ends itself once nothing requires it. Linger keeps the user manager up. A quit that skipped the stop would leave the units on a dead display, and the next login's start would do nothing.
- The repo's units are links in `~/.config/systemd/user/`. systemd treats a linked unit file as "linked", and `systemctl --user disable` (or `reenable`) **deletes that link**. Stop units with `systemctl --user stop`; to change which units run, change the repo and run `./install.sh`. It restarts a running unit whose file changed, so the change applies at once. If a link went missing, `./install.sh --check` reports it and `./install.sh --link` restores it.
- pcmanfm-qt owns the desktop wallpaper. Nothing else paints the background.

## Idle

swayidle (`swayidle/.config/systemd/user/swayidle.service`): lock at 5 min (`gtklock -d`) and displays off at 10 min (`niri-idle sleep` holds a lid inhibitor while an external display is connected, then `niri msg action power-off-monitors`; wake powers monitors on and releases the inhibitor). logind counts only enabled external displays as docked, so with the lid closed and every display asleep it would suspend the laptop: while an external display is connected, `sleep` first starts `niri-idle-lid.service` (transient, `systemd-inhibit --what=handle-lid-switch`), which ends when `wake` has an external display on again or the last one is unplugged (then a closed lid suspends). That inhibitor blocks logind only. lxqt-powermanagement handles the lid on its own Solid/UPower path and is not given a lid action here: a lid action would still run, and the two would fight. Lock before suspend and on `loginctl lock-session` is the same `gtklock -d`. `-d` exits the parent once the session is locked, so `swayidle -w` can continue into sleep instead of waiting for unlock. `KillMode=process` keeps the forked locker alive if swayidle restarts. Every swayidle start runs `niri-idle wake`, so a restart while idle can't leave the lid inhibited. `systemd-inhibit --list` shows the inhibitor. LXQt's own lock command is `gtklock` without `-d` (`session.conf`): a single token, so it does not depend on how the session splits the value.

## Debugging

```bash
systemctl --user --failed
journalctl --user -b -u graphical-session.target
systemctl --user status graphical-session.target
systemctl --user show-environment | grep -E 'WAYLAND_DISPLAY|XDG_CURRENT_DESKTOP|NIRI_SOCKET'
busctl --user list | grep -iE 'portal|Notifications'
niri msg version
```
