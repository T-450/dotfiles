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

## Keycaps

An optional `[keycaps]` table gives the keybinding cheatsheet (`mango-keys`) its keycap colors, as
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
lazygit's), Pi, Claude Code and Mousepad; without it they are `success`, `error` and `ansi4`. An
optional `info` in `[colors]` is the third diagnostic tier after error and warning (helix); without
it, `ansi4`. Moonfly sets add emerald, remove crimson, change blue, and info sky. Solarized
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
| `accent` | btop, claude, firefox, ghostty, gtk, helix, lazygit, lxqt, pi, qutebrowser, theme, vim |
| `ansi0` | ghostty, vscodium |
| `ansi1` | fastfetch, ghostty, vscodium |
| `ansi10` | ghostty, helix, mousepad, vscodium |
| `ansi11` | ghostty, helix, vscodium |
| `ansi12` | ghostty, helix, mousepad, vim, vscodium |
| `ansi13` | claude, ghostty, helix, mousepad, pi, vscodium |
| `ansi14` | ghostty, helix, mousepad, vscodium |
| `ansi15` | ghostty, vscodium |
| `ansi2` | ghostty, helix, vim, vscodium |
| `ansi3` | ghostty, helix, vscodium |
| `ansi4` | ghostty, helix, vim, vscodium |
| `ansi5` | ghostty, helix, vim, vscodium |
| `ansi6` | ghostty, helix, vim, vscodium |
| `ansi7` | ghostty, vscodium |
| `ansi8` | ghostty, vscodium |
| `ansi9` | ghostty, helix, vscodium |
| `badge` | helix, lazygit, mousepad, mpv, theme |
| `bg_desktop` | firefox, gtk, helix, hyprlock, imv, mango, mousepad, mpv, qutebrowser, theme, vim |
| `bg_hover` | claude, firefox, helix, lazygit, mousepad, theme, vim |
| `bg_surface` | claude, firefox, gtk, helix, mousepad, qutebrowser, theme, vim |
| `bg_widget` | btop, claude, firefox, gtk, helix, imv, mpv, pi, qutebrowser, theme, vim, vscodium |
| `border_hairline` | firefox, helix, pi, qutebrowser, theme, vscodium |
| `border_inactive` | claude, fastfetch, firefox, ghostty, helix, lazygit, mousepad, pi, theme, vim |
| `diff_add` | git, helix, mousepad, pi, vim |
| `diff_change` | helix, mousepad, vim |
| `diff_remove` | git, helix, mousepad, pi, vim |
| `error` | btop, claude, fastfetch, gtk, helix, lazygit, lxqt, mousepad, mpv, pi, qutebrowser, theme, vim |
| `fg_bright` | btop, claude, fastfetch, firefox, helix, mousepad, pi, qutebrowser, theme, vim |
| `fg_disabled` | btop, claude, helix, mousepad, qutebrowser, theme, vim |
| `fg_editor` | gtk, helix, mousepad, pi, theme, vim |
| `fg_muted` | btop, claude, helix, lxqt, mousepad, pi, qutebrowser, theme, vim |
| `fg_secondary` | btop, claude, firefox, helix, lazygit, mousepad, pi, qutebrowser, theme, vim, vscodium |
| `fg_text` | btop, claude, fastfetch, firefox, gtk, helix, imv, mousepad, mpv, pi, qutebrowser, theme, vim |
| `git_email` | git |
| `git_name` | git |
| `home` | helix, hyprlock, runner-up |
| `info` | btop, helix |
| `key_accent` | theme |
| `key_cap` | theme |
| `key_frame` | theme |
| `key_legend` | theme |
| `key_mod` | theme |
| `link` | btop, claude, ghostty, helix, lazygit, mousepad, mpv, pi, qutebrowser, theme, vim |
| `name` | btop, claude, fastfetch, firefox, ghostty, greeter, gtk, helix, hyprlock, lxqt, mango, mousepad, mpv, qutebrowser, swaync, swayosd, theme, vim, vscodium, walker, waybar, wlogout |
| `prefer_dark` | gtk |
| `repo` | runner-up |
| `selection_bg` | btop, firefox, ghostty, gtk, helix, mousepad, qutebrowser, theme, vim, waybar |
| `selection_fg` | btop, firefox, ghostty, gtk, helix, mousepad, qutebrowser, theme, vim, waybar |
| `shadow` | lxqt, mango, theme, vscodium |
| `slug` | fastfetch, firefox, ghostty, greeter, gtk, helix, hyprlock, lxqt, mango, mousepad, mpv, pi, swaync, swayosd, theme, walker, waybar, wlogout |
| `success` | btop, claude, fastfetch, gtk, mpv, pi, qutebrowser, theme, vim |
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
| `term_bg` | btop, claude, fastfetch, ghostty, helix, pi, theme, vim, vscodium |
| `term_cursor` | ghostty, helix, mousepad, theme, vscodium |
| `term_fg` | ghostty, theme, vscodium |
| `variant` | claude, lazygit, pi, qutebrowser, theme, vim, vscodium |
| `vp_bar` | ghostty, greeter, hyprlock, mango, swaync, swayosd, theme, walker, waybar, wlogout |
| `vp_clut0` | theme, waybar |
| `vp_clut1` | theme, waybar |
| `vp_clut10` | theme, waybar |
| `vp_clut11` | theme, waybar |
| `vp_clut12` | theme, waybar |
| `vp_clut13` | theme, waybar |
| `vp_clut14` | theme, waybar |
| `vp_clut15` | theme, waybar |
| `vp_clut2` | theme, waybar |
| `vp_clut3` | theme, waybar |
| `vp_clut4` | theme, waybar |
| `vp_clut5` | theme, waybar |
| `vp_clut6` | theme, waybar |
| `vp_clut7` | theme, waybar |
| `vp_clut8` | theme, waybar |
| `vp_clut9` | theme, waybar |
| `vp_crit` | greeter, hyprlock, mango, swaync, theme, walker, waybar, wlogout |
| `vp_cyan` | ghostty, greeter, hyprlock, mango, swaync, swayosd, theme, walker, waybar, wlogout |
| `vp_dim` | ghostty, greeter, hyprlock, mango, swaync, swayosd, theme, walker, waybar, wlogout |
| `vp_green` | swaync, theme, waybar |
| `vp_grid` | theme, waybar |
| `vp_magenta` | mango, swaync, theme, walker, waybar |
| `vp_orange` | greeter, hyprlock, mango, swaync, theme, walker, waybar |
| `vp_signal` | ghostty, greeter, hyprlock, mango, swaync, theme, walker, waybar |
| `vp_text` | ghostty, greeter, hyprlock, mango, swaync, swayosd, theme, walker, waybar, wlogout |
| `vp_warn` | greeter, hyprlock, mango, swaync, theme, waybar |
| `warning` | btop, claude, fastfetch, gtk, helix, lazygit, mousepad, pi, qutebrowser, theme, vim |
<!-- end generated -->

`[terminal]` holds `fg`, `bg`, `cursor` and the 16 ANSI colors (Ghostty; zsh
follows Ghostty; helix's and vim's rendered themes take their syntax colors from them unless the palette has a `[syntax]` table, see [helix](apps/helix.md) and [vim](apps/vim.md)). VS Code themes rarely set ANSI colors, so the importer falls
back to VS Code's own defaults (`terminalColorRegistry.ts`). `meta.variant` (`dark`/`light`) drives GTK `color-scheme` and `prefer-dark` (Qt and Firefox follow
`color-scheme` through the settings portal).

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
  `|0x:33` (mango's eight-digit form), `|rgb` (`r, g, b`), `|rgba:0.9`, `|mix:<role>:<0-1>` (chainable,
  before the format). Contrast filters, also chainable: `|ink` turns a background into its text
  color (`bg_desktop` or `fg_bright`, whichever reads better, pushed to WCAG AA 4.5:1), e.g.
  `{{accent|mix:bg_surface:0.3|ink}}`; `|legible:<role>` nudges a foreground until it reads at
  4.5:1 on that role (syntax colors from the ANSI set on a light palette). Also `{{name}} {{slug}} {{variant}} {{prefer_dark}} {{color_scheme}}`.
  An unknown role or filter aborts before anything is written; all files are swapped in at once.
- Reload hooks: every `<app>/reload.sh` runs in parallel after `theme set`, with `THEME_NAME
  THEME_SLUG THEME_VARIANT THEME_ROOT`; a failure shows a critical notification.
- `~/.config/theme/colors.sh` is the palette as `THEME_*` shell variables, for scripts
  (`. ~/.config/theme/colors.sh`) and units (`EnvironmentFile=%h/.config/theme/colors.sh`).
- The active palette's name is in `~/.local/state/theme/current` (default `moonfly`).

| app | how it gets colors | applies |
|---|---|---|
| mango | `source=./colors.conf` | reload (`mango/reload.sh`) |
| Ghostty | `config-file = colors.ghostty`; tabs: `gtk-custom-css = tabs.css` | open windows reload both (`ghostty/reload.sh`, SIGUSR2) |
| waybar | `@import "colors.css"` | `systemctl --user reload waybar` (`waybar/reload.sh`) |
| wlogout, swayosd, GTK 3/4 | `@import "colors.css"` | swayosd restart (hook); wlogout next launch; GTK: apps started after the switch (GTK reads gtk.css once per process). The Thunar daemon, which owns every Thunar window, restarts when none is open (`thunar/reload.sh`); otherwise a notification asks to close them and set the theme again |
| swaync | `@import "colors.css"` | `swaync-client -rs` (`swaync/reload.sh`) |
| walker | `@import "colors.css"` in `themes/viewport/style.css` | `walker.service` restart (`walker/reload.sh`) |
| swaylock | whole `config` rendered (no include support) | next lock |
| swaybg | `~/.config/swaybg/wallpaper.png` (`swaybg/render.sh`: the image on dark palettes, the desktop color on light ones), shown unless a waypaper pick replaced it | swaybg restart (hook) |
| slurp | `~/.config/theme/colors.sh` | next use |
| qutebrowser | `config.source("colors.py")` | `:config-source` in a running browser (hook) |
| Firefox | `chrome/userChrome.css` in the profile | restart Firefox (`firefox/reload.sh` says so while it runs) |
| fastfetch | `config.jsonc` rendered (group labels, icons, tree, bars) and `logo.svg`, which `fastfetch/render.sh` rasterizes to `logo.png` | next run |
| lazygit | `config.yml` rendered (borders, selection, cherry-pick and rebase marks; `colorScheme` and delta's `--dark`/`--light` from `variant`) | next start |
| zsh, vim | terminal ANSI colors (Ghostty) | at once (Ghostty reloads) |
| helix | `themes/palette.toml` rendered (syntax from the `syn_*` roles, interface from the roles), selected as `theme = "palette"` | at once (`helix/reload.sh`: SIGUSR1, helix's `:config-reload`) |
| Claude Code | `~/.claude/themes/mango.json` (linked), selected in the linked `settings.json` | next session (`claude/reload.sh` says so while one runs) |
| Pi | one theme per palette, `~/.pi/agent/themes/<slug>.json` (linked); `pi/setup.sh` selects `moonfly` | at once (`pi/reload.sh` switches `settings.json`; Pi hot-reloads) |
| VSCodium | `~/.vscode-oss/extensions/habamax.alchemist-0.0.1/themes/<slug>-color-theme.json` (linked); `package.json` registers Alchemist | window reload (`vscodium/reload.sh` says so while it runs) |

To theme a new app: add `NAME.tmpl` in its folder, the output to its `.gitignore`, an include
line in its config, and a `reload.sh`: one that reloads it live, or, for an app that reads its colors
only at startup, one that sends a notification while it runs.

Fonts: IBM Plex Sans (UI), Lilex Nerd Font (the terminal), JetBrains Mono Nerd Font (the rest of the character grid: bar, lock screen, notifications). They are not part of the palette.
