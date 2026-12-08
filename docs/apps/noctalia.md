# noctalia

[Noctalia](https://github.com/noctalia-dev/noctalia) v5, the desktop shell: bar, launcher, notifications, OSD, session menu, polkit agent, tray, wallpaper, lock screen and idle in one native process.

`noctalia.service` starts it with the session (`Type=notify`, wanted by `graphical-session.target`). It owns `org.freedesktop.Notifications`, the tray watcher and the polkit agent (`polkit_agent = true`). Keys reach it through `noctalia msg` ([keybindings](../keybindings.md)): the launcher (`panel-toggle launcher`), the session menu (`panel-toggle session`), volume and brightness with their OSD, and lock-and-suspend.

The repo sets only what it decides; everything else is upstream's default (`example.toml` in the Noctalia repo; check a change with `noctalia config validate <file>`, which also warns about unknown keys). `config.toml` turns on the polkit agent, makes the palette's `isoform.png` the wallpaper, squares every shell corner (`corner_radius_scale = 0`) to match niri's slabs, sets Lilex (the terminal's font) and ISO dates, and turns off the first-run setup wizard (its wallpaper, mode and palette are the repo's; on a fresh install it would set Noctalia's own palette over `theme`'s). It also keeps the choices made once in the settings UI (night light, scheduled brightness, location, screen time, external IP, telemetry on, the lock screen's widget layout), and `idle.toml` locks at 5 min and turns the displays off at 10 min through `niri-idle` ([session](../session.md#idle)). The lock screen (Super+Shift+Escape, `noctalia msg session lock`) authenticates through PAM's `login` service and locks before every suspend. Colors come from `theme`: `palettes/palette.json` is the active palette in Noctalia's 16 palette roles (from the palette's Material roles, `bg_hover`, `shadow` and the terminal colors), and `theme.toml` selects it with `source = "custom"` and the palette's dark or light `mode`. Noctalia's app templates are off: `theme` themes every other app, and its niri template would write an `include` into the linked `config.kdl`. `reload.sh` restarts the unit after `theme set`, so the new palette, mode and picture apply.

**Settings UI.** Changes made in Noctalia's settings (and `noctalia msg config-set`, `wallpaper-set`, imv's Shift+W) are saved to `~/.local/state/noctalia/settings.toml`, outside the repo, and override the repo's files. `install.sh --check` does not see them. Delete that file to come back to the repo's settings.

## Bar

A clear strip (no background, blur or outline) with three square islands of one style: bar
capsule groups in `surface_container` with Noctalia's 1 px `outline_variant` edge, the same as its
panels. They hang from the screen's top edge, the outer two flush with its corners, and every icon is in the
accent (`icon_color = "primary"`). Font: the shell's, Lilex (the terminal's, built on IBM Plex Mono).

- **Start** (left island's head; `dotfiles/solid:start`, "Geometry Architect"): the Arch logo's
  A, extruded into a solid and drawn as the others are: its front in the active workspace's hue,
  its back face dashed in the quiet color. Hovering turns it to show its depth. Click: launcher;
  right-click: session menu.
- **Workspaces** (left; `dotfiles/solid:workspaces`): a slot for each of niri's five named
  workspaces on the bar's output and for any further one in use (not the empty one niri keeps
  last), each its own solid from the clock's ladder: 1 tetrahedron, 2 cube, 3 octahedron, 4
  icosahedron, 5 dodecahedron, further ones a stella octangula. The others rest small without
  their far edges: in the workspace's own hue with windows, dashed in the quiet color when
  empty, `signal` when urgent; the active one stands full size on the isometric corner view in
  its hue's gradient. Hues, by workspace: accent, cyan, magenta, green, orange, badge.
  Switching grows the new one, turns it onto that view and draws its edges in (a third of a
  second); the old one plays the same frames back. The frames are written the first time
  they show and nothing ticks at rest. Click a slot to go there; scroll for the next or previous workspace.
- **Clock** (center; `dotfiles/solid:solid`): the time, a wireframe Platonic solid wrapped around
  an analog dial after the classic plates of polyhedra nested in their duals (hidden edges
  dashed), and the ISO date over the weekday, flanked by the system as geometry: CPU
  (icosahedron), MEM (dodecahedron) and DISK (cube) on the left, NET (octahedron), TEMP
  (tetrahedron) and BAT (stella octangula) on the right. Each module has its own hue (CPU cyan,
  MEM magenta, DISK badge, NET link, TEMP orange, BAT green, `success` while charging); its small
  solid turns on its own and its edges light clockwise up to the value. Past 75% it turns
  `warning`, past 90% (or a battery ≤15% discharging) `signal`, each with a rule under the
  value. **Ambiance:** the clock's solid and the start A take the active workspace's hue. A hue
  that misses 3:1 on the islands falls back to the accent, small text to 4.5:1 (`palette.luau`). Click: the modules fold into the clock for 6 s (again:
  they open at once); middle-click: control center; right-click: launcher.
- **Status** (right): Noctalia's own tray, notifications, network and volume widgets, with their
  own clicks, scrolling and panels (the battery is the clock island's BAT).

The solid is the readout:

| Signal | Shape |
|---|---|
| CPU load (smoothed): <15, <35, <55, <75, more | tetrahedron, cube, octahedron, icosahedron, dodecahedron; a new one draws in edge by edge, clockwise, as the old one fades |
| memory: <40, <60, <80, more | 1 to 4 levels: each nests the dual, at 0.6 scale, behind the dial's tinted glass |
| the minute | the minute hand sweeps to it |
| the active workspace | edges in its hue (the ambiance) |
| an urgent workspace, battery ≤15% discharging | edges in `signal` (TrackPoint red) |
| a player playing (MPRIS) | a stella octangula (two tetrahedra) whose vertices pulse with the sound, and a ring of spectrum bars around the dial (PipeWire, the plugin's `audio_spectrum` setting) |

With the plugin's `motion` setting on (the default) the solid is slowly alive: it turns once in
90 s and each nested dual turns against its parent, breathing on its own phase. It redraws 30
times a second only while something animates (a new shape, the sweep, music), 5 times a second
for the idle turn (under a pixel per frame), 30 during the fold, once a second with motion off,
and never writes an unchanged frame. The solids' geometry is `geometry.luau`, shared by both.

Contrast holds on every palette: `palette.luau` measures each role against `bg_desktop` and
`bg_surface` and takes the first that reaches WCAG 3:1 for lines and fills (`fg_muted`, else
`fg_secondary`; `badge`, else `accent`) and 4.5:1 for text, and no stroke is under a pixel. Frames
are SVG (librsvg) in `$XDG_RUNTIME_DIR/noctalia-solid/` (tmpfs), one file per output, renamed into
place (Noctalia caches an image by its path and reloads it when its watch fires). Colors come from
`~/.config/theme/colors.sh`, so `theme set` (which restarts the shell) restyles both.

**isoform.png** (`render.sh`, run by `theme`): the Isoform wallpaper, drawn from the palette in about a second: square-cornered beams, slabs and towers on an isometric dot floor, flat tops with sides shaded by the way they face, quiet neutral pieces plus one each in `accent`, `badge`, `link` and `warning`, and the upper left kept empty for windows and the greeter card. The layout is seeded by the palette slug, so each palette always gets the same picture; it is remade only when a color or the script changes. One copy is linked to `~/.local/share/backgrounds/isoform.png` (Noctalia's desktop and lock screen), one goes to `/usr/share/backgrounds/` (`install.sh --system`, for the greeter).

## Reference

<!-- generated by tools/docs: reference -->
**Packages** (`noctalia/packages`): `noctalia` (the shell: bar, launcher, notifications, OSD, polkit agent, session menu, lock, wallpaper), `librsvg` (rsvg-convert for render.sh (isoform.png))

**Linked into your home** (stow, `install.sh --link`):

- `~/.config/noctalia/config.toml`
- `~/.config/noctalia/idle.toml`
- `~/.config/noctalia/palettes/palette.json`
- `~/.config/noctalia/theme.toml`
- `~/.config/systemd/user/noctalia.service`
- `~/.local/share/noctalia/plugins/solid/geometry.luau`
- `~/.local/share/noctalia/plugins/solid/palette.luau`
- `~/.local/share/noctalia/plugins/solid/plugin.toml`
- `~/.local/share/noctalia/plugins/solid/solid.luau`
- `~/.local/share/noctalia/plugins/solid/start.luau`
- `~/.local/share/noctalia/plugins/solid/translations/en.json`
- `~/.local/share/noctalia/plugins/solid/workspaces.luau`

**Rendered from the palette** (`theme`):

- `noctalia/.config/noctalia/palettes/palette.json.tmpl` → `noctalia/.config/noctalia/palettes/palette.json`: `ansi0`, `ansi1`, `ansi10`, `ansi11`, `ansi12`, `ansi13`, `ansi14`, `ansi15`, `ansi2`, `ansi3`, `ansi4`, `ansi5`, `ansi6`, `ansi7`, `ansi8`, `ansi9`, `bg_hover`, `fg_text`, `m3_error`, `m3_on_error`, `m3_on_primary`, `m3_on_secondary`, `m3_on_surface`, `m3_on_surface_variant`, `m3_on_tertiary`, `m3_outline_variant`, `m3_primary`, `m3_secondary`, `m3_surface`, `m3_surface_container`, `m3_tertiary`, `selection_bg`, `selection_fg`, `shadow`, `term_bg`, `term_cursor`, `term_fg`
- `noctalia/.config/noctalia/theme.toml.tmpl` → `noctalia/.config/noctalia/theme.toml`: `name`, `slug`, `variant`

**User units** (enabled by `install.sh --units`): `noctalia.service`

**`render.sh`** (run by `theme` after rendering): isoform.png, the desktop, greeter and lock wallpaper, drawn from the palette: square-cornered beams, slabs and towers on an isometric floor, flat tops with sides shaded by the way they face, mostly neutral with a few accent pieces. Run by `theme` after rendering templates; remade only when its inputs changed. The layout is seeded by the palette slug, so a palette always gets the same picture. Usage: render.sh

**`reload.sh`** (run by `theme set`): after `theme set`, restart the shell so it reads the new palette, mode and wallpaper (isoform.png keeps its path, so nothing else tells it the picture changed). try-restart: outside a session the unit is not running and nothing happens.
<!-- end generated -->
