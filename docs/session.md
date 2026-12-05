# Session

**greetd** starts the Viewport GTK3 greeter inside mango (see [greeter](apps/greeter.md)); logging in starts LXQt on niri (`startlxqtwayland`, `compositor=niri`).

`startlxqtwayland` execs `niri -c` (not `niri --session`, which would replace `XDG_CURRENT_DESKTOP` and ignore LXQt's kdl) and does not start `graphical-session.target`. `lxqt-session-bridge`, spawned from the niri config, imports `WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE NIRI_SOCKET` into the user manager and starts the target. Every daemon is a user unit with `PartOf=`/`After=`/`Requisite=graphical-session.target` and `WantedBy=graphical-session.target`, so none starts outside a session: way-displays, swayidle, swayosd, polkit-agent, wlsunset, wl-clip-persist, elephant, walker, blueman-applet, and whatever LXQt's own session starts. There is **no `exec_once` autostart**, on purpose; add new daemons as units the same way.

- Environment for units: `mango/.config/environment.d/10-wayland.conf` (relogin). `QT_QPA_PLATFORMTHEME=lxqt` lives there because unit-spawned Qt apps never see `startlxqtwayland`'s export.
- Wayland is the session (`/usr/share/wayland-sessions/lxqt-wayland.desktop`). The greeter prefers that id. mango stays the greeter compositor only. GTK, SDL, Firefox and Electron pick Wayland on their own; `startlxqtwayland` sets `QT_QPA_PLATFORMTHEME=lxqt`. XWayland stays for X-only programs.
- Logout is `lxqt-leave`. It ends `lxqt-session`, and the niri config then runs `lxqt-session-quit`, which stops `graphical-session.target` before quitting niri. Linger keeps the user manager up. A quit that skipped the stop would leave the units on a dead display, and the next login's `start` would do nothing.
- The repo's units are links in `~/.config/systemd/user/`. systemd treats a linked unit file as "linked", and `systemctl --user disable` (or `reenable`) **deletes that link**. Stop units with `systemctl --user stop`; to change which units run, change the repo and run `./install.sh`. It restarts a running unit whose file changed, so the change applies at once. If a link went missing, `./install.sh --check` reports it and `./install.sh --link` restores it.

## Idle

swayidle (`swayidle/.config/systemd/user/swayidle.service`): dim at 4 min (dimland) → lock at 5 min (hyprlock) → displays off at 10 min (`niri-idle sleep` holds a lid inhibitor while an external display is connected, pauses `way-displays` so it cannot turn them back on, then `niri msg action power-off-monitors`; wake resumes way-displays, or powers monitors on if that daemon is not running, and releases the inhibitor). logind counts only enabled external displays as docked, so with the lid closed and every display asleep it would suspend the laptop: while an external display is connected, `sleep` first starts `niri-idle-lid.service` (transient, `systemd-inhibit --what=handle-lid-switch`), which ends when `wake` has an external display on again or the last one is unplugged (then a closed lid suspends); lock before suspend and on `loginctl lock-session`. hyprlock starts only if not already running (`pidof -q hyprlock ||`), always in the background (it runs until unlock and `swayidle -w` waits for each command), and `KillMode=process` keeps it alive if swayidle restarts. Every swayidle start runs `niri-idle wake`, so a restart while idle can't leave the lid inhibited. `systemd-inhibit --list` shows the inhibitor.

## Debugging

```bash
systemctl --user --failed
journalctl --user -b -u graphical-session.target
systemctl --user status graphical-session.target
systemctl --user show-environment | grep -E 'WAYLAND_DISPLAY|XDG_CURRENT_DESKTOP|NIRI_SOCKET'
busctl --user list | grep -iE 'portal|Notifications'
niri msg version
```
