# Theming

Every color on the desktop comes from one **palette** (`theme/palettes/<name>.toml`).
`theme` (`~/.local/bin/theme`, from `theme/.local/bin/theme`) renders it into small colors-only
files that each app includes, then reloads the apps that can reload. Hex values live **only** in
palettes; `theme lint` fails if one shows up anywhere else in the repo.

```bash
theme list                 # palettes (* = active)
theme set solarized-light  # switch everything (also: super+shift+t picker)
theme init                 # render the active palette without reloading (install.sh)
theme lint                 # no color literals; rendered files gitignored; no secrets tracked
```

The default palette is **Moonfly** (dark): official
`terminalcolors.com/themes/moonfly/default/` and `bluz71/vim-moonfly-colors` Neovim/Vim scheme.
Midnight obsidian canvas, charcoal UI tiers (`grey7`..`grey27`), blue accent, turquoise
identifiers, sky functions, emerald types, violet keywords, khaki strings, cranberry
operators, booleans and preproc, orange constants, grey comments.

**Solarized Light** (light): official `terminalcolors.com/themes/solarized/light/` and Ethan
Schoonover's 16-color CIELAB Solarized palette (`altercation/vim-colors-solarized`, lualine
`solarized_light`). Warm parchment canvas (`base3`) with `base2` highlighted chrome, `base01`
high-contrast editor text, `base02` UI text and inverted `WildMenu` selection, `base03`
headings and keycap legends, blue normal/focus accent distinct from cyan HUD chrome, violet
links, and exact `solarized.vim` syntax groups. Templates apply `|legible` where needed so all
text stays at WCAG AA (4.5:1) contrast on its surface.

**Dark 2026** (dark) and **VS Code Dark 2026** (dark): two ports of VS Code's "2026 Dark" default
theme. Dark 2026 (`D0nw0r/dark2026.nvim`) pairs the nvim scheme's roles with ghostty's Dark 2026
terminal (VS Code's own default ANSI slots). VS Code Dark 2026 (`lewisblackburn/vscode-dark-2026`)
takes its UI keys from the theme JSON and maps the syntax colors onto its terminal palette.

**Alchemist** (dark): faithful port of [`habamax/vim-alchemist`](https://github.com/habamax/vim-alchemist)
(`colortemplate/alchemist.colortemplate`, by Maxim Kim). Mid-contrast charcoal grounds (darkest
gutter/chrome, charcoal editor canvas, raised cursor line, slate popups/splits), muted teal HUD
chrome, warm gold keywords and focus signal, apricot cursor, sky-blue functions and selections,
sage strings, terracotta constants, lavender types, and brick errors.

**Alabaster** (dark) and **Alabaster Light**: [`dchinmay2/alabaster.nvim`](https://github.com/dchinmay2/alabaster.nvim)
and Helix's wolf-alabaster themes ([#15102](https://github.com/helix-editor/helix/pull/15102)).
Four syntax classes only. Dark: blue-black canvas, light grey text, cool space grey accent/cursor/comments (replacing Alabaster's yellow with high-contrast titanium slate), green strings,
magenta constants, blue definitions; keywords, types and identifiers stay the
editor foreground. The 16 terminal slots follow the nvim dark scheme with space grey in the yellow slots. Light:
the nvim light slots on a near-white canvas, with red comments, green strings, magenta constants
and blue definitions. The shared editor templates still bold function names and italicize comments.

## Keycaps

An optional `[keycaps]` table gives a keybinding cheatsheet its keycap colors, as
roles `key_mod`, `key_cap`, `key_accent`, `key_legend`, `key_frame` (and `THEME_KEY_*` in
`colors.sh`). `key_accent` is the one lit cap, under the selected row's action key only. A cap may
be translucent (eight-digit hex with alpha): `theme` composites it over `bg_desktop`. `theme`
fails a palette whose legend reads below WCAG AA (4.5:1) on any cap. A palette without the table
derives the caps from its own roles: modifiers on its hover grey, the selected row's action key
on its accent. Neither current palette sets `[keycaps]`, so both derive their caps that way and
pass WCAG AA (4.5:1) legibility.

## Syntax

An optional `[syntax]` table gives the editors (vim, helix) their syntax colors, as roles
`syn_keyword`, `syn_preproc`, `syn_type`, `syn_function`, `syn_identifier`, `syn_string`,
`syn_constant`, `syn_number`, `syn_boolean`, `syn_special`, `syn_operator`, `syn_comment`: for a
palette taken from an editor scheme that maps syntax its own way (Moonfly: keywords violet,
preproc, operators and booleans cranberry, types emerald, functions sky, identifiers turquoise,
strings khaki, constants and numbers orange, comments grey; Solarized Light: keywords and
operators green, preproc orange, types yellow, functions and identifiers blue, strings,
constants, numbers and booleans cyan, special red, comments `base1`). The templates still push
each to 4.5:1 on `term_bg` (`|legible`). A palette without the table takes them from its terminal hues
and greys: keyword `ansi5`, type `ansi13`, function `ansi12`, string `ansi2`, constant `ansi3`,
special `ansi6`, identifier `fg_editor`, operator `fg_secondary`, comment `fg_muted`; preproc
follows keyword, number and boolean follow constant.

## Diff and info

An optional `[diff]` table (`add`, `remove`, `change`; roles `diff_add`, `diff_remove`,
`diff_change`) colors added, removed and changed lines in vim, helix, delta (git's pager and
lazygit's), Pi and Mousepad; without it they are `success`, `error` and `ansi4`. An
optional `info` in `[colors]` is the third diagnostic tier after error and warning (helix); without
it, `ansi4`. An optional `signal` in `[colors]` is the one "look here now" color on the desktop
chrome (niri's urgent and screencast windows); without it, `error`. Every palette sets it to the
ThinkPad TrackPoint red, the desktop's personal mark, not a color from the scheme. Moonfly sets add emerald, remove crimson, change blue, and info sky. Solarized
Light sets add green, remove red, change blue, and info blue. Every editor (vim, helix,
Mousepad, Pi) takes its syntax from the `syn_*` roles.

## Roles

A palette names colors by what they do, not by app. The VS Code key is where
`theme import-vscode` reads each role from.

| role | VS Code key |
| --- | --- |
| `bg_desktop` | `editor.background` |
| `bg_surface` | `statusBar.background` |
| `bg_widget` | `quickInput.background` |
| `bg_hover` | `statusBarItem.hoverBackground` |
| `border_hairline` | `widget.border` |
| `border_inactive` | `input.border` |
| `fg_text` | `foreground` |
| `fg_editor` | `editor.foreground` |
| `fg_secondary` | `descriptionForeground` |
| `fg_muted` | `editorLineNumber.foreground` |
| `fg_bright` | `list.activeSelectionForeground` |
| `fg_disabled` | `disabledForeground` |
| `accent` | `focusBorder` (alpha dropped) |
| `badge` | `badge.background` |
| `selection_bg` / `selection_fg` | `quickInputList.focusBackground` / `focusForeground` |
| `link` | `textLink.foreground` |
| `error` | `errorForeground` |
| `warning` | `list.warningForeground` |
| `success` | `gitDecoration.addedResourceForeground` |
| `shadow` | (constant black) |

Which apps use each role (generated from the templates):

<!-- generated by tools/docs: roles -->
| role / word | used by |
|---|---|
| `accent` | btop, firefox, ghostty, greeter, gtk, helix, lazygit, niri, pi, quickshell, qutebrowser, theme, vim |
| `ansi0` | ghostty |
| `ansi1` | fastfetch, ghostty |
| `ansi10` | ghostty, helix, mousepad |
| `ansi11` | ghostty, helix |
| `ansi12` | ghostty, helix, mousepad, vim |
| `ansi13` | ghostty, helix, mousepad, pi |
| `ansi14` | ghostty, helix, mousepad |
| `ansi15` | ghostty |
| `ansi2` | ghostty, helix, vim |
| `ansi3` | ghostty, helix |
| `ansi4` | ghostty, helix, vim |
| `ansi5` | ghostty, helix, qt, vim |
| `ansi6` | ghostty, helix, vim |
| `ansi7` | ghostty |
| `ansi8` | ghostty |
| `ansi9` | ghostty, helix |
| `badge` | helix, lazygit, mousepad, mpv, niri, theme |
| `bg_desktop` | firefox, greeter, gtk, helix, imv, mousepad, mpv, niri, qt, qutebrowser, theme, vim |
| `bg_hover` | firefox, greeter, helix, lazygit, mousepad, theme, vim |
| `bg_surface` | firefox, greeter, gtk, helix, mousepad, qt, qutebrowser, theme, vim |
| `bg_widget` | btop, firefox, greeter, gtk, helix, imv, mpv, pi, qt, qutebrowser, theme, vim |
| `border_hairline` | firefox, greeter, gtk, helix, niri, pi, qutebrowser, theme |
| `border_inactive` | fastfetch, firefox, ghostty, greeter, gtk, helix, lazygit, mousepad, niri, pi, theme, vim |
| `dark` | greeter |
| `diff_add` | git, helix, mousepad, pi, vim |
| `diff_change` | helix, mousepad, vim |
| `diff_remove` | git, helix, mousepad, pi, vim |
| `error` | btop, fastfetch, greeter, gtk, helix, lazygit, mousepad, mpv, pi, qutebrowser, theme, vim |
| `fg_bright` | btop, fastfetch, firefox, helix, mousepad, pi, qutebrowser, theme, vim |
| `fg_disabled` | btop, gtk, helix, mousepad, qutebrowser, theme, vim |
| `fg_editor` | gtk, helix, mousepad, pi, qt, theme, vim |
| `fg_muted` | btop, helix, mousepad, pi, qutebrowser, theme, vim |
| `fg_secondary` | btop, firefox, greeter, gtk, helix, lazygit, mousepad, pi, qutebrowser, theme, vim |
| `fg_text` | btop, fastfetch, firefox, greeter, gtk, helix, imv, mousepad, mpv, pi, qt, qutebrowser, theme, vim |
| `git_email` | git |
| `git_name` | git |
| `home` | helix, runner-up |
| `info` | btop, helix |
| `key_accent` | theme |
| `key_cap` | theme |
| `key_frame` | theme |
| `key_legend` | theme |
| `key_mod` | theme |
| `link` | btop, ghostty, helix, lazygit, mousepad, mpv, pi, qt, qutebrowser, theme, vim |
| `m3_error` | quickshell |
| `m3_error_container` | quickshell |
| `m3_inverse_on_surface` | quickshell |
| `m3_inverse_primary` | quickshell |
| `m3_inverse_surface` | quickshell |
| `m3_on_error` | quickshell |
| `m3_on_error_container` | quickshell |
| `m3_on_primary` | quickshell |
| `m3_on_primary_container` | quickshell |
| `m3_on_primary_fixed` | quickshell |
| `m3_on_primary_fixed_variant` | quickshell |
| `m3_on_secondary` | quickshell |
| `m3_on_secondary_container` | quickshell |
| `m3_on_secondary_fixed` | quickshell |
| `m3_on_secondary_fixed_variant` | quickshell |
| `m3_on_surface` | quickshell |
| `m3_on_surface_variant` | quickshell |
| `m3_on_tertiary` | quickshell |
| `m3_on_tertiary_container` | quickshell |
| `m3_on_tertiary_fixed` | quickshell |
| `m3_on_tertiary_fixed_variant` | quickshell |
| `m3_outline` | quickshell |
| `m3_outline_variant` | quickshell |
| `m3_primary` | quickshell |
| `m3_primary_container` | quickshell |
| `m3_primary_fixed` | quickshell |
| `m3_primary_fixed_dim` | quickshell |
| `m3_scrim` | quickshell |
| `m3_secondary` | quickshell |
| `m3_secondary_container` | quickshell |
| `m3_secondary_fixed` | quickshell |
| `m3_secondary_fixed_dim` | quickshell |
| `m3_shadow` | quickshell |
| `m3_surface` | quickshell |
| `m3_surface_bright` | quickshell |
| `m3_surface_container` | quickshell |
| `m3_surface_container_high` | quickshell |
| `m3_surface_container_highest` | quickshell |
| `m3_surface_container_low` | quickshell |
| `m3_surface_container_lowest` | quickshell |
| `m3_surface_dim` | quickshell |
| `m3_tertiary` | quickshell |
| `m3_tertiary_container` | quickshell |
| `m3_tertiary_fixed` | quickshell |
| `m3_tertiary_fixed_dim` | quickshell |
| `name` | btop, fastfetch, firefox, ghostty, greeter, gtk, helix, mousepad, mpv, niri, qt, qutebrowser, theme, vim |
| `prefer_dark` | gtk |
| `repo` | runner-up |
| `selection_bg` | btop, firefox, ghostty, gtk, helix, mousepad, niri, qt, qutebrowser, theme, vim |
| `selection_fg` | btop, firefox, ghostty, gtk, helix, mousepad, qt, qutebrowser, theme, vim |
| `shadow` | greeter, theme |
| `shape_corner_extra_large` | greeter |
| `shape_corner_full` | greeter, gtk |
| `shape_corner_large` | greeter, gtk |
| `shape_corner_medium` | gtk |
| `shape_corner_none` | niri |
| `signal` | niri, theme |
| `slug` | fastfetch, firefox, ghostty, greeter, gtk, helix, mousepad, mpv, niri, pi, qt, theme |
| `success` | btop, fastfetch, gtk, mpv, pi, qutebrowser, theme, vim |
| `syn_boolean` | helix, mousepad, vim |
| `syn_comment` | helix, mousepad, pi, vim |
| `syn_constant` | fastfetch, helix, mousepad, vim |
| `syn_function` | helix, mousepad, pi, vim |
| `syn_identifier` | mousepad, vim |
| `syn_keyword` | fastfetch, helix, mousepad, pi, vim |
| `syn_number` | helix, mousepad, pi, vim |
| `syn_operator` | helix, pi, vim |
| `syn_preproc` | helix, mousepad, vim |
| `syn_special` | fastfetch, helix, mousepad, vim |
| `syn_string` | helix, mousepad, pi, vim |
| `syn_type` | helix, mousepad, pi, vim |
| `term_bg` | btop, fastfetch, ghostty, helix, pi, theme, vim |
| `term_cursor` | ghostty, helix, mousepad, theme |
| `term_fg` | ghostty, theme |
| `variant` | greeter, lazygit, pi, qutebrowser, theme, vim |
| `vp_bar` | ghostty, theme |
| `vp_clut0` | theme |
| `vp_clut1` | theme |
| `vp_clut10` | theme |
| `vp_clut11` | theme |
| `vp_clut12` | theme |
| `vp_clut13` | theme |
| `vp_clut14` | theme |
| `vp_clut15` | theme |
| `vp_clut2` | theme |
| `vp_clut3` | theme |
| `vp_clut4` | theme |
| `vp_clut5` | theme |
| `vp_clut6` | theme |
| `vp_clut7` | theme |
| `vp_clut8` | theme |
| `vp_clut9` | theme |
| `vp_crit` | theme |
| `vp_cyan` | ghostty, theme |
| `vp_dim` | ghostty, theme |
| `vp_green` | theme |
| `vp_grid` | theme |
| `vp_magenta` | theme |
| `vp_orange` | theme |
| `vp_signal` | ghostty, theme |
| `vp_text` | ghostty, theme |
| `vp_warn` | theme |
| `warning` | btop, fastfetch, gtk, helix, lazygit, mousepad, pi, qutebrowser, theme, vim |
<!-- end generated -->

`[terminal]` holds `fg`, `bg`, `cursor` and the 16 ANSI colors (Ghostty; zsh
follows Ghostty; helix's and vim's rendered themes take their syntax colors from them unless the palette has a `[syntax]` table, see [helix](apps/helix.md) and [vim](apps/vim.md)). VS Code themes rarely set ANSI colors, so the importer falls
back to VS Code's own defaults (`terminalColorRegistry.ts`). `meta.variant` (`dark`/`light`) drives GTK `color-scheme` and `prefer-dark` (Qt and Firefox follow
`color-scheme` through the settings portal).

## Isoform

The desktop's shape language, after minimalist isometric art: flat surfaces, straight edges on
niri's windows (square-cornered slabs with a hard side face along the 30° iso axis), and an
optional generated picture of isometric blocks (`quickshell/render.sh`). Inside apps (GTK, the
greeter) the rounded radii below still apply.

- Radii come from `theme/tokens.toml`, never a number in a config: niri windows, the tab
  indicator and the window switcher `{{shape_corner_none}}` (0), GTK popups and cards
  `{{shape_corner_large}}` (16), lock and greeter cards `{{shape_corner_extra_large}}` (28), rows
  and inputs `{{shape_corner_medium}}` (12), entries and buttons on the lock and greeter
  `{{shape_corner_full}}` (pill).
- Used by niri (`visual.kdl.tmpl`), GTK (`gtk.css.tmpl`) and ReGreet.
- The picture is `quickshell/render.sh`'s isoform.png: drawn from the palette, so every palette has
  its own (see [quickshell](apps/quickshell.md)).
- Type is Inter; icons are Tela circle recolored to `accent`; the cursor is Bibata.

## Adding a theme

```bash
theme import-vscode <theme.json file or URL> solarized-light
theme import-omarchy <colors.toml file or URL> moonfly
theme import-base24 <base16/base24 YAML file or URL> catppuccin-mocha
```

Imports follow VS Code `include` chains and flatten alpha onto the right background.
Missing tiers are derived with `mix`. Or copy `moonfly.toml` and edit by hand.

## How it fits together

- Templates: any `<app>/**/NAME.tmpl` renders to `NAME` beside it (listed in `<app>/.gitignore`)
  from the active palette. A `NAME` with `{palette}` in it renders once per palette instead, each
  from its own palette, with the slug in place of `{palette}`: for an app that keeps a theme per
  palette and picks one itself (Pi's `{palette}.json.tmpl` → `moonfly.json`, `solarized-light.json`).
  `{{role}}` becomes a six-digit hex. Filters: `|bare` (hex without the mark), `|hex:88` / `|bare:88` (alpha), `|0x` /
  `|0x:33` (eight-digit `0x` form), `|rgb` (`r, g, b`), `|rgba:0.9`, `|mix:<role>:<0-1>` (chainable,
  before the format). Contrast filters, also chainable: `|ink` turns a background into its text
  color (`bg_desktop` or `fg_bright`, whichever reads better, pushed to WCAG AA 4.5:1), e.g.
  `{{accent|mix:bg_surface:0.3|ink}}`; `|legible:<role>` nudges a foreground until it reads at
  4.5:1 on that role (syntax colors from the ANSI set on a light palette). Also `{{name}} {{slug}} {{variant}} {{prefer_dark}} {{color_scheme}}`.
  An unknown role or filter aborts before anything is written; all files are swapped in at once.
- Reload hooks: every `<app>/reload.sh` runs in parallel after `theme set`, with `THEME_NAME
  THEME_SLUG THEME_VARIANT THEME_ROOT`; a failure shows a critical notification.
- `~/.config/theme/colors.sh` is the palette as `THEME_*` shell variables, for scripts
  (`. ~/.config/theme/colors.sh`) and units (`EnvironmentFile=%h/.config/theme/colors.sh`).
- The active palette's name is in `~/.local/state/theme/current` (default `gemini`).

| app | how it gets colors | applies |
|---|---|---|
| niri | `visual.kdl` rendered from the palette | niri reads the kdl (`niri/reload.sh`) |
| Quickshell | `~/.config/quickshell/colors/Colors.json` (rendered from the palette's 45 Material 3 roles) | the shell restarts (`quickshell/reload.sh`) |
| Qt 6 | `~/.config/lxqt/lxqt.conf` (`[Palette]`, Fusion, fonts) | at once (`lxqt-qtplugin` watches `lxqt.conf`) |
| Ghostty | `config-file = colors.ghostty`; tabs: `gtk-custom-css = tabs.css` | open windows reload both (`ghostty/reload.sh`, SIGUSR2) |
| GTK 3/4 | `@import "colors.css"` | apps started after the switch (GTK reads gtk.css once per process) |
| slurp | `~/.config/theme/colors.sh` | next use |
| qutebrowser | `config.source("colors.py")` | `:config-source` in a running browser (hook) |
| Firefox | `chrome/userChrome.css` in the profile | restart Firefox (`firefox/reload.sh` says so while it runs) |
| fastfetch | `config.jsonc` rendered (group labels, icons, tree, bars) and `logo.svg`, which `fastfetch/render.sh` rasterizes to `logo.png` | next run |
| lazygit | `config.yml` rendered (borders, selection, cherry-pick and rebase marks; `colorScheme` and delta's `--dark`/`--light` from `variant`) | next start |
| zsh, vim | terminal ANSI colors (Ghostty) | at once (Ghostty reloads) |
| helix | `themes/palette.toml` rendered (syntax from the `syn_*` roles, interface from the roles), selected as `theme = "palette"` | at once (`helix/reload.sh`: SIGUSR1, helix's `:config-reload`) |
| Pi | one theme per palette, `~/.pi/agent/themes/<slug>.json` (linked); `pi/setup.sh` selects `moonfly` | at once (`pi/reload.sh` switches `settings.json`; Pi hot-reloads) |

To theme a new app: add `NAME.tmpl` in its folder, the output to its `.gitignore`, an include
line in its config, and a `reload.sh`: one that reloads it live, or, for an app that reads its colors
only at startup, one that sends a notification while it runs.

Fonts: Inter (UI, greeter, lock screen), Lilex Nerd Font (the terminal), JetBrains Mono Nerd Font (the rest of the character grid: workspace numbers, clock). They are not part of the palette.
