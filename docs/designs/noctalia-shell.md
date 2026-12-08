# Noctalia shell: niri plus one native shell in place of LXQt

*   **Author:** T-450
*   **Date:** 2026-12-07
*   **Status:** approved 2026-12-07; M1 and M2 built on branch `noctalia-shell`, desktop-vm pending

## Overview

The desktop is LXQt on niri (since 2026-12-04, `63c7836`). LXQt supplies the session, panel,
runner, notifications, power management, polkit agent, logout dialog and (through pcmanfm-qt)
the wallpaper. This design keeps niri and replaces all of those with
[Noctalia](https://github.com/noctalia-dev/noctalia) v5, a native C++ Wayland shell with no Qt.
It is packaged in Arch `extra` as `noctalia` (5.6.0 on 2026-12-07) and is the default shell of
CachyOS's niri desktop. CachyOS's `cachyos-niri-noctalia` config is used as a reference while
writing the config, not as a dependency.

The change touches the session start, a new `noctalia/` app, a new `niri/` app (the niri config
moves out of `lxqt/`), `greeter/` (which session ReGreet lists), `swayidle/` (removed in M2),
`qt/` (keeps LXQt's Qt platform plugin) and their docs.

## Key terms

*   **Shell:** the bar, launcher, notification daemon, OSD, lock screen, idle handling, session
    menu, polkit agent and wallpaper: everything drawn around the windows.
*   **Repo layer / state layer:** Noctalia reads every `*.toml` in `~/.config/noctalia/` (the
    repo layer, stow links) and then `~/.local/state/noctalia/settings.toml` (the state layer,
    written by its settings UI and by `config-set` / `wallpaper-set`). The state layer wins.
*   **IPC:** `noctalia msg <command>` over a socket in `$XDG_RUNTIME_DIR`.
*   **Legacy roles:** the palette roles every palette has (`bg_surface`, `fg_text`, `accent`, ...).
    Only `space` and `space-light` also carry Material 3 roles.

## The Problem

*   **Two session systems glued together.** `startlxqtwayland` runs `niri -c`, not
    `niri --session`, so `graphical-session.target` never starts on its own. The repo works around
    this with `lxqt-session-bridge` (imports the environment, starts a hold unit) and
    `lxqt-session-quit` (stops the hold unit before niri quits, or the next login's units do
    nothing). Logout depends on getting that order right.
*   **Many small daemons, each themed separately.** Ten processes make up the shell, using
    209 MiB RSS on this T14 Gen 1 (measured 2026-12-07 with `ps -eo rss`: lxqt-panel 39,
    pcmanfm-qt 41, blueman 48, the other LXQt daemons 78, swayidle 3). Each one has its own `.qss`
    template (7 templates under `lxqt/.local/share/lxqt/themes/palette/`), and gtklock has its
    own CSS template.
*   **Two lid handlers.** lxqt-powermanagement acts on the lid through Solid/UPower while
    swayidle/`niri-idle` hold a logind inhibitor; `docs/session.md` records that the two must not
    both be given a lid action.

## Goals

*   **One shell process** for the bar, launcher, notifications, OSD, session menu, polkit agent,
    wallpaper, lock and idle, run as a user unit under `graphical-session.target`.
*   **Plain niri session:** login runs `niri-session` (`niri.service`), which starts
    `graphical-session.target` itself. `lxqt-session-bridge`, `lxqt-session-quit` and the hold
    unit are deleted.
*   **`theme` stays the only source of colors.** Noctalia reads a palette file rendered from the
    active palette; its own app templates are off, so it writes into no other app's config.
*   **The repo owns the config.** The stow-linked `*.toml` files define the shell;
    `install.sh --check` reports drift in them.
*   **Same keys.** Every existing binding keeps its key; only the command behind it changes.
*   **Less memory:** shell RSS below the 209 MiB baseline, measured the same way in desktop-vm.
*   **Repo checks pass:** `niri validate`, `noctalia config validate`, `theme lint`,
    `tools/docs --check`, `tools/docs --drift`, `./install.sh --check`, `tests/run`,
    `desktop-vm check`.

## Non-Goals

*   **The greeter.** ReGreet in its own niri stays; only the session it lists changes. Noctalia's
    greeter is a later design if wanted.
*   **Noctalia's compositor (Umbriel) or file manager (Luciole).** niri and Thunar stay.
*   **Fingerprint unlock.** `fprintd` is installed but no PAM stack includes `pam_fprintd` today,
    so gtklock has no fingerprint either. Noctalia's lock uses the `login` PAM service, so adding
    fingerprint later is a PAM change, not a shell change.
*   **Bluetooth.** blueman stays as it is; dropping its tray applet for Noctalia's Bluetooth panel
    is a follow-up.
*   **Noctalia plugins, the wallpaper picker, wallpaper-driven colors.**
*   **Noctalia v4** (`noctalia-shell`, Quickshell). The earlier rule against Quickshell does not
    apply to v5, which does not use it.

## Decisions (need approval)

| # | Decision | Recommended | Alternative |
|---|---|---|---|
| 1 | Session | Plain `niri-session`; LXQt session removed | Keep `lxqt-session` and run Noctalia as an LXQt module (keeps the bridge and quit glue, two settings systems) |
| 2 | Lock and idle | Noctalia owns them in M2; swayidle and gtklock removed | Keep swayidle and gtklock, Noctalia's lock and idle off |
| 3 | Settings UI writes | Allowed; they land in the state layer, documented as local overrides | Forbid: `setup.sh` empties `settings.toml` on every install (loses the user's tweaks) |
| 4 | pcmanfm-qt | Removed; Thunar is the file manager (`Mod+P` opens Thunar) | Kept as a second file manager |
| 5 | Qt styling | Keep `lxqt-qtplugin` and `lxqt.conf` (moved to `qt/`); `QT_QPA_PLATFORMTHEME=lxqt` unchanged | Switch to qt6ct (a new package, a new template) |
| 6 | New package | `noctalia` from Arch `extra` | none |

Decision 6 and the `greeter/root/` change fall under the approval gate (new package, `root/`
system file).

## Critical User Journeys (CUJs)

### CUJ 1: Log in

*   **Given**: ReGreet lists one session, `niri`.
*   **When**: The user logs in.
*   **Then**: `niri.service` starts `graphical-session.target`; `noctalia.service` starts after it
    and draws the bar and wallpaper on eDP-1. `systemctl --user --failed` is empty.

### CUJ 2: Launch, notify, adjust

*   **Given**: A running session.
*   **When**: The user presses Alt+Space, types `ghostty`, Enter; runs `notify-send hi`; presses
    the volume and brightness keys.
*   **Then**: The launcher opens and starts Ghostty; Noctalia shows the notification (it owns
    `org.freedesktop.Notifications`); each key changes the level and shows Noctalia's OSD.

### CUJ 3: Lock, idle, lid (M2)

*   **Given**: A running session on battery, no external display.
*   **When**: The user presses Super+Shift+Escape; later leaves the laptop idle; later closes the
    lid.
*   **Then**: The lock appears and unlocks with the password; idle locks at 5 min and turns the
    displays off at 10 min; the lid suspends (logind) and the screen is locked on resume
    (`lock_before_suspend`). A playing browser video holds idle off (idle inhibitor).

### CUJ 4: Change the palette

*   **Given**: The `gemini` palette is active.
*   **When**: The user runs `theme set solarized-light`.
*   **Then**: The bar, launcher, notifications, OSD and lock switch to Solarized Light without a
    re-login, and `git status` shows no change to tracked files.

### CUJ 5: Log out

*   **Given**: A running session.
*   **When**: The user opens the session menu (Super+Alt+L) and picks Log out.
*   **Then**: niri quits, `graphical-session.target` stops with it, ReGreet returns, and the next
    login starts every unit again (CUJ 1).

## Technical Plan

### Session

`niri/` becomes the compositor app: `.config/niri/config.kdl` (from `lxqt-niri.kdl`, minus the two
`spawn-sh-at-startup` lines and the LXQt comments) and `.config/niri/*.kdl` includes, moved with
`git mv` from `lxqt/.config/lxqt/wayland/niri/`. The `environment` block and
`.config/environment.d/10-wayland.conf` move too. `niri-idle` moves to `niri/.local/bin/`.
`/usr/share/wayland-sessions/niri.desktop` (from the `niri` package) runs `niri-session`.

`greeter/root/etc/greetd/regreet/wayland-sessions/` stops hiding `niri.desktop` and hides
`lxqt-wayland.desktop` instead, so ReGreet still lists one session.

`niri msg action quit` ends `niri.service`; the target ends with it (it is `BindsTo=` niri), so
logout needs no helper.

### Noctalia

```
noctalia/
  packages                                   noctalia
  .config/systemd/user/noctalia.service      repo unit (below)
  .config/noctalia/config.toml               polkit agent, wallpaper (everything else: upstream defaults)
  .config/noctalia/idle.toml                 [idle] (M2)
  .config/noctalia/theme.toml                [theme] source = "custom", custom_palette = "palette";
                                             [theme.templates] enable_builtin_templates = false,
                                             enable_community_templates = false
  .config/noctalia/palettes/palette.json.tmpl  rendered to palette.json (gitignored)
  render.sh                                  wallpaper art (moved from lxqt/)
  reload.sh                                  after theme set
  .gitignore
```

**Unit.** Based on the upstream `/usr/share/noctalia/assets/noctalia.service` (`Type=notify`), with
this repo's rule: `PartOf=`, `After=`, `Requisite=graphical-session.target`,
`WantedBy=graphical-session.target`. Upstream orders it `Before=` the target; that is dropped,
because every repo daemon starts after the target and nothing in the session waits for the shell.

**Colors.** `palette.json.tmpl` maps legacy roles, which every palette has, to Noctalia's settable
roles (`surface` = `bg_surface`, `on_surface` = `fg_text`, `primary` = `accent`,
`surface_container` = `bg_widget`, `outline_variant` = `border_inactive`, `error` = `error`,
`hover` = `bg_hover`, ...). It fills `dark` or `light` from the palette's `variant`, plus the
`terminal` object from `[terminal]`. No color literal is written. Templates off means Noctalia
never writes into `~/.config/niri/` (its niri template would add an `include` to the stow-linked
`config.kdl`).

**Wallpaper.** `[wallpaper.default] path` points at the palette's rendered Isoform image.

**reload.sh.** Noctalia watches its config directory and applies changes about 150 ms after a
write. Whether it also watches `palettes/` is not documented; `reload.sh` is a no-op if the M1 VM
check shows the palette applies on its own, otherwise it restarts `noctalia.service`.

**State layer.** `~/.local/state/noctalia/settings.toml` is outside the repo and outside
`install.sh --check`. `docs/apps/noctalia.md` says so and gives the reset: delete the file, and
the repo layer applies.

### Keybindings (same keys, new commands)

| Key | Now | After |
|---|---|---|
| Alt+Space | `lxqt-runner` | `noctalia msg panel-toggle launcher` |
| Alt+F1 | `lxqt-qdbus openmenu` | `noctalia msg panel-toggle launcher` |
| Super+Alt+L, XF86PowerOff | `lxqt-leave` | `noctalia msg panel-toggle session` |
| XF86Suspend | `lxqt-leave --suspend` | `noctalia msg session lock-and-suspend` |
| XF86Sleep | `lxqt-leave --hibernate` | `systemctl hibernate` |
| Super+Shift+Escape | `gtklock -d` | `noctalia msg session lock` (M2) |
| Mod+Shift+E, Ctrl+Alt+Delete | `lxqt-session-quit` | `niri msg action quit --skip-confirmation` |
| Mod+P | `pcmanfm-qt` | `thunar` |
| Volume keys | `wpctl ...` | `noctalia msg volume-up` / `volume-down` / `volume-mute` |
| Brightness keys | `brightnessctl set 5%±` | `noctalia msg brightness-up` / `brightness-down` |

Media keys (`playerctl`), screenshots and `gpurecord` are unchanged. `docs/keybindings.md` is
updated in the same commit.

### Idle and lock (M2)

As built: `noctalia/.config/noctalia/idle.toml` (lock 300 s, screen-off 600 s through
`niri-idle sleep` / `wake`). `lock_before_suspend` is Noctalia's default (on), so the repo does
not set it. `noctalia.service` runs `niri-idle wake` before every start, as swayidle did.

`niri-idle` keeps its job: power off the monitors, and hold the logind lid inhibitor while an
external display is connected. The lid itself stays logind's (`HandleLidSwitch` unchanged), so
there is one lid handler. Noctalia's `switch-events` lid lock, which needs logind to ignore the
lid, is not used. `swayidle/` (service, gtklock config and CSS template, packages) is deleted.

## Milestones

1.  **M1: session and shell.** `niri/` app, `noctalia/` app with the bar, launcher,
    notifications, OSD, session menu, polkit agent and wallpaper; greeter session swap;
    keybindings; LXQt packages removed except `lxqt-qtplugin` (moved to `qt/`, with `lxqt.conf`);
    `lxqt/` deleted. swayidle and gtklock keep running unchanged. Verified with CUJ 1, 2, 4, 5 in
    desktop-vm.
2.  **M2: lock and idle.** `idle.toml`, keybinding for lock, `swayidle/` deleted. Verified with
    CUJ 3 in desktop-vm (lid close through `desktop-vm exec` and a logind suspend).
3.  **M3: docs and measurement.** `docs/session.md`, `docs/apps/{niri,noctalia}.md`, removal of
    `docs/apps/{lxqt,swayidle}.md`, `tools/docs`, `tools/docs --snapshot`; RSS measured in the VM
    against the 209 MiB baseline and recorded under Evidence.

Each milestone is one or more commits on branch `noctalia-shell`, merged to `main` only after
`desktop-vm check` passes.

## Evidence

*   Baseline: 209 MiB RSS for the LXQt shell set on the live session, 2026-12-07.
*   Target: Noctalia's v5 announcement reports about one sixth of v4's ~300 MB per monitor; one
    user report gives 54 MiB with ps_mem. To be measured in M3.

## Alternatives Considered

*   **Dux Shell (ex DankMaterialShell).** More settings in its UI and a greeter, but Quickshell
    and Qt, a required background service, and it changes other apps' configs. Rejected for
    weight and for owning files the repo owns.
*   **Hyprland rices (end-4, Caelestia, HyDE, Omarchy).** Each one installs and owns the whole
    home directory and its own theme system. Rejected: conflicts with stow, `theme` and
    `install.sh --check`.
*   **XFCE on Wayland.** 4.22 reaches its first prerelease on 2026-12-15; its Wayland session runs
    on labwc and is experimental. Rejected.
*   **`cachyos-niri-noctalia` as a dependency.** It is a CachyOS package, not in Arch, and it
    would own config files this repo must own. Used as a reference only.
*   **`spawn-at-startup "noctalia"`** (upstream's documented default). Rejected: the repo starts
    daemons as user units only.

## Risks

*   **Young release line.** v5 went stable on 2026-09-03; 5.5 renamed config keys. Mitigation:
    `noctalia config validate` in verification; the package is pinned by Arch's release cadence.
*   **State layer drift.** A setting changed in the UI silently overrides the repo. Mitigation:
    decision 3, documented reset.
*   **Polkit agent.** Upstream compiles it in only when polkit's development files are present at
    build time; Arch's package depends on `polkit`, but this is unconfirmed. M1 checks it with a
    `pkexec true` prompt in the VM; if missing, `lxqt-policykit` stays as its own unit.
*   **Lid lock reports.** One CachyOS user reports no lock on lid close; others report it works.
    CUJ 3 checks it in the VM before gtklock is removed.
*   **Memory for desktop-vm.** desktop-vm needs 6 GB; the host had 3.8 GiB available on
    2026-12-07. Verification may need the user to free memory or run `desktop-vm up` themselves.

## Rollback

Each milestone is a merge commit on `main`; `git revert -m 1 <merge>` and `./install.sh` bring
back the previous session. ReGreet lists whichever session the reverted `greeter/` files expose.
