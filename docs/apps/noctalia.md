# noctalia

[Noctalia](https://github.com/noctalia-dev/noctalia) v5, the desktop shell: bar, launcher, notifications, OSD, session menu, polkit agent, tray, wallpaper, lock screen and idle in one native process.

`noctalia.service` starts it with the session (`Type=notify`, wanted by `graphical-session.target`). It owns `org.freedesktop.Notifications`, the tray watcher and the polkit agent (`polkit_agent = true`). Keys reach it through `noctalia msg` ([keybindings](../keybindings.md)): the launcher (`panel-toggle launcher`), the session menu (`panel-toggle session`), volume and brightness with their OSD, and lock-and-suspend.

The repo sets only what it decides; everything else is upstream's default (`example.toml` in the Noctalia repo; check a change with `noctalia config validate <file>`, which also warns about unknown keys). `config.toml` turns on the polkit agent, makes the palette's `isoform.png` the wallpaper, squares every shell corner (`corner_radius_scale = 0`) to match niri's slabs, sets IBM Plex Mono and ISO dates. It also keeps the choices made once in the settings UI (night light, scheduled brightness, location, screen time, external IP, telemetry on, the lock screen's widget layout), and `idle.toml` locks at 5 min and turns the displays off at 10 min through `niri-idle` ([session](../session.md#idle)). The lock screen (Super+Shift+Escape, `noctalia msg session lock`) authenticates through PAM's `login` service and locks before every suspend. Colors come from `theme`: `palettes/palette.json` is the active palette in Noctalia's 16 palette roles (from the palette's Material roles, `bg_hover`, `shadow` and the terminal colors), and `theme.toml` selects it with `source = "custom"` and the palette's dark or light `mode`. Noctalia's app templates are off: `theme` themes every other app, and its niri template would write an `include` into the linked `config.kdl`. `reload.sh` restarts the unit after `theme set`, so the new palette, mode and picture apply.

**Settings UI.** Changes made in Noctalia's settings (and `noctalia msg config-set`, `wallpaper-set`, imv's Shift+W) are saved to `~/.local/state/noctalia/settings.toml`, outside the repo, and override the repo's files. `install.sh --check` does not see them. Delete that file to come back to the repo's settings.

## Bar

The bar is a clear strip (no background, blur or outline) holding one square island, drawn by the
repo's own plugin `dotfiles/solid` (`.local/share/noctalia/plugins/solid/`, enabled in
`config.toml`) and sized to what it holds: a wireframe Platonic solid wrapped around an analog clock,
after the classic plates of polyhedra nested in their duals (hidden edges dashed), at the island's
exact center, the time to its left and the date to its right, the system modules split evenly in
equal slots on both sides, margins at both ends, and a hard slab side (`accent` sunk 60% into
`bg_desktop`, offset down right) like niri's windows:

| Signal | Shape |
|---|---|
| CPU load (smoothed): <15, <35, <55, <75, more | tetrahedron, cube, octahedron, icosahedron, dodecahedron; a new one draws in edge by edge, clockwise, as the old one fades |
| memory: <40, <60, <80, more | 1 to 4 levels: each nests the dual, at 0.6 scale, behind the dial's tinted glass |
| the clock | the dial; the minute hand sweeps to each new minute; time and date beside it |
| workspaces | the island's first module, at its far left: an isometric tile each (two rows past two), the active one filled in `accent`, one with windows outlined, an empty one dashed, an urgent one in `signal`; `active/count` beside them. Scroll over the bar for the next or previous workspace |
| an urgent workspace, battery ≤15% discharging | edges in `signal` (TrackPoint red) |
| a player playing (MPRIS) | a stella octangula (two tetrahedra) whose vertices pulse with the sound, and a ring of spectrum bars around the dial (PipeWire, the plugin's `audio_spectrum` setting) |

After the workspaces, one solid per metric (CPU icosahedron, memory dodecahedron, disk cube,
network octahedron, temperature tetrahedron, battery stella) whose edges light clockwise like a
gauge, with the value and a label; a `signal` rule under the value at 90% or a low battery. It is
always slowly alive: the solids turn once in 90 s, each nested dual turns against its parent at its
own rate and breathes on its own phase. **Click** folds the island into the object alone for 6 s (a
second click unfolds it): the row grows out of the object and folds back into it; middle-click: control center; right-click: launcher.

Contrast holds on every palette: the plugin measures each role against `bg_desktop` and
`bg_surface` and takes the first that reaches WCAG 3:1 for lines (`fg_muted`, else `fg_secondary`;
`badge`, else `accent`) and 4.5:1 for text; there are no faded edges. Every frame is an SVG (librsvg)
written to `$XDG_RUNTIME_DIR/noctalia-solid/solid.svg` (tmpfs) and renamed into place, 30 a second
(Noctalia caches an image by its path and reloads it when its watch fires); the stats are read every second.
Colors come from `~/.config/theme/colors.sh`, so `theme set` (which restarts the shell) restyles it.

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
- `~/.local/share/noctalia/plugins/solid/plugin.toml`
- `~/.local/share/noctalia/plugins/solid/solid.luau`
- `~/.local/share/noctalia/plugins/solid/translations/en.json`

**Rendered from the palette** (`theme`):

- `noctalia/.config/noctalia/palettes/palette.json.tmpl` → `noctalia/.config/noctalia/palettes/palette.json`: `ansi0`, `ansi1`, `ansi10`, `ansi11`, `ansi12`, `ansi13`, `ansi14`, `ansi15`, `ansi2`, `ansi3`, `ansi4`, `ansi5`, `ansi6`, `ansi7`, `ansi8`, `ansi9`, `bg_hover`, `fg_text`, `m3_error`, `m3_on_error`, `m3_on_primary`, `m3_on_secondary`, `m3_on_surface`, `m3_on_surface_variant`, `m3_on_tertiary`, `m3_outline_variant`, `m3_primary`, `m3_secondary`, `m3_surface`, `m3_surface_container`, `m3_tertiary`, `selection_bg`, `selection_fg`, `shadow`, `term_bg`, `term_cursor`, `term_fg`
- `noctalia/.config/noctalia/theme.toml.tmpl` → `noctalia/.config/noctalia/theme.toml`: `name`, `slug`, `variant`

**User units** (enabled by `install.sh --units`): `noctalia.service`

**`render.sh`** (run by `theme` after rendering): isoform.png, the desktop, greeter and lock wallpaper, drawn from the palette: square-cornered beams, slabs and towers on an isometric floor, flat tops with sides shaded by the way they face, mostly neutral with a few accent pieces. Run by `theme` after rendering templates; remade only when its inputs changed. The layout is seeded by the palette slug, so a palette always gets the same picture. Usage: render.sh

**`reload.sh`** (run by `theme set`): after `theme set`, restart the shell so it reads the new palette, mode and wallpaper (isoform.png keeps its path, so nothing else tells it the picture changed). try-restart: outside a session the unit is not running and nothing happens.
<!-- end generated -->
