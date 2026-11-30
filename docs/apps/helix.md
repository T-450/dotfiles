# helix

Helix, a modal editor set up for every language in the toolchain, with the Steel plugin system enabled, Vim and AstroNvim keys added where helix binds nothing (two named exceptions), inline diagnostics, and a theme rendered from the active palette, which `theme set` reloads in running editors.

Helix here is [mattwparas's `steel-event-system` branch](https://github.com/mattwparas/helix/tree/steel-event-system): upstream helix master with the embedded Steel Scheme plugin/event system (PR [#8675](https://github.com/helix-editor/helix/pull/8675)). Neither Arch nor the AUR ships a pinned `/usr/bin/helix` package for it (AUR's `helix-steel-git` tracks unpinned HEAD and installs `/usr/bin/hx`), so `pkg/helix-steel/PKGBUILD` builds a pinned `steel-event-system` commit (`8c381ba378`, `pkgver` 20261120.g8c381ba378) from source with `--features steel,git`, the way Arch builds helix: the commit's tarball checked by SHA-256, cargo with the locked dependencies, and helix's build script, which fetches each tree-sitter grammar at the git revision `languages.toml` pins and compiles it. The build takes about 8 minutes on this laptop; makepkg installs `cargo` and `git` for it and removes what it installed afterwards. It installs in Arch's own layout: `/usr/lib/helix-steel/hx` beside `runtime/`, `/usr/bin/helix` a link, the desktop file and completions renamed `hx` to `helix`. It replaces Arch's `helix` (`provides`/`conflicts`). Its version is the PKGBUILD's `pkgver` (`docs/reference/installed.md` lists only `packages` entries). To move to another commit, change `_commit`, `pkgver` (`YYYYMMDD.g<short>`) and the tarball's `sha256sums` together, then check `helix --health` and `config.toml`.

`steel-bin` (AUR, prebuilt) provides the companion Steel CLI tools: `steel` (REPL), `forge` (plugin package manager), `cargo-steel-lib` (native Rust plugin builder), and `steel-language-server` (wired for `scheme` / `.scm` files in `languages.toml`, so editing `~/.config/helix/init.scm` and `helix.scm` gets LSP support).

On a machine that has another `helix` provider (`helix` or `helix-gj1118`), swap once by hand: `sudo pacman -Rdd helix-gj1118` (or `sudo pacman -Rns helix`), then `./install.sh` (its makepkg runs with `--noconfirm`, which would refuse to remove the conflicting package). A fresh install never has Arch's `helix`. To switch to stock Arch `helix`: `sudo pacman -Rdd helix-steel && sudo pacman -S helix`, drop `pkg/helix-steel/` and `steel-bin`, and put `helix` back in `helix/packages`.

mise installs the language servers, formatters and debuggers (yamlfmt for YAML, prettier for Markdown), except clangd, jdtls and steel-language-server, which pacman/AUR install. Start helix from a terminal, because only zsh puts mise's tools on `PATH` ([mise](mise.md#programs-started-outside-a-terminal-dont-see-the-tools)). `languages.toml` names a server only where helix's built-in choice is not the one installed:

- Python uses ty and ruff.
- TypeScript, TSX, JavaScript, JSX, JSON and JSONC format with biome (`biome lsp-proxy`). typescript-language-server and vscode-json-language-server still give hover, completion and diagnostics, with formatting off.
- typescript-language-server runs TypeScript 6's tsserver, because TypeScript 7 ships none. `tsc` on `PATH` is TypeScript 7.
- C# uses roslyn-language-server, TOML uses tombi, YAML uses yaml-language-server, Markdown uses marksman, and Scheme (`.scm`, including Steel plugin configs) uses `steel-language-server`. Markdown formats with prettier on `space l f` (tables and lists; prose wrapping and fenced code stay as written).
- CMake uses neocmakelsp; Meson (helix's built-in choice) uses mesonlsp. Both come from mise. mesonlsp's upstream was archived in August 2026 at 5.0.4; it still works, and no other Meson server exists.

Go, Rust, Zig, C, C++, Java and Bash use helix's built-in servers. `theme` renders `languages.toml` from `languages.toml.tmpl`, because the tsserver path contains your home directory.

Theme: `themes/palette.toml.tmpl` renders the active palette into a helix theme named `palette` (`theme = "palette"` in `config.toml`), with native `rainbow-brackets = true` colored from the palette's lighter shades. Syntax comes from the palette's `syn_*` roles (its `[syntax]` table, see [Theming](../theming.md#syntax)); without one, text and punctuation keep the palette's greys and the syntax takes the terminal's hues, each made legible on the terminal's background `term_bg`, which is also helix's own, so it meets Ghostty's padding, so a light palette darkens them: keywords `ansi5`, types `ansi13`, functions `ansi12`, strings `ansi2`, constants `ansi3`, attributes and escapes `ansi6`, lifetimes and labels `ansi9`, comments `fg_muted`. The cursor is `accent`; selections, the picker's row and the selected menu item are `selection_bg`; popups sit on `bg_widget` with `border_inactive` borders. `reload.sh` sends running editors SIGUSR1 (helix's `:config-reload`), so `theme set` recolors them at once. The mode name (NOR/INS/SEL) stays uncolored because `color-modes` is off.

## Keys

Helix keeps its own grammar: select first, then act (`w d`, not Vim's `d w`). Keys for Vim and AstroNvim habits are added only where upstream helix binds nothing, so every helix key still does what helix's docs and `:tutor` say, with two named exceptions:

- **Ctrl+C** copies the selection to the system clipboard (helix's own Ctrl+C, toggle comments, stays on `space c`); Ghostty's Ctrl+V pastes. `space y`/`space p` still use the clipboard too.
- **`$`** goes to the line end, as in Vim. The command it replaces, `shell_keep_pipe` (keep the selections whose shell command succeeds), moves to **Alt+$**.

| Key | Does | AstroNvim | Helix's own key |
|---|---|---|---|
| `$` / `0` / `^` | line end / line start / first non-blank (select mode extends) | `$` `0` `^` | `gl` / `gh` / `gs` |
| `C-h` `C-j` `C-k` `C-l` | focus the split to the left / below / above / right | same | `C-w h/j/k/l` |
| `]b` / `[b` | next / previous buffer | same | `gn` / `gp` |
| `space l a` `r` `f` | code action, rename, format | `<leader>la` `lr` `lf` | `space a`, `space r`, `=` |
| `space l s` `S` | document / workspace symbols | `<leader>ls` | `space s` `space S` |
| `space l d` `D` | file / workspace diagnostics | `<leader>lD` | `space d` `space D` |
| `space l h` / `R` | signature help / restart the language servers | `<leader>lh` / `lR` | `:lsp-restart` |
| `space u w` `n` `i` `h` `d` `c` `z` | toggle soft wrap, relative numbers, indent guides, inlay hints, end-of-line diagnostics, auto-completion, whitespace | `<leader>uw` `un` `ui` `uh` `ud` `uc` | `:toggle` |
| `space t t` / `f` / `l` | a Ghostty (tiled / floating) or lazygit in helix's working directory | `<leader>th` `tf` `tl` | none |
| `space q` / `Q` | quit the split / quit helix | `<leader>q` / `Q` | `:q` / `:qa` |
| `space n` | new scratch buffer | `<leader>n` | `:new` |

Unchanged on purpose, because helix uses those keys: `space e` (file explorer, the same key as AstroNvim's), `space f` `b` `d` `g` (pickers), `space c` (comment), `space w` (window menu), `space G` (debugger). Operators (`dd`, `yy`, `cc`) are not ported: they would make helix's `d`, `y`, `c` wait for a second key. `space ?` searches every command by name.

`space t` asks mango to start the window (`mmsg dispatch spawn`), so it is a new window and not a child of helix's terminal, which mango would swallow.

mango binds no Alt key but alt+esc and alt+tab, so every helix Alt command works: Alt+s (split selection on newlines), Alt+x (shrink to line bounds), Alt+a (select all siblings), Alt+e, Alt+arrows and Alt+o/i/p/n.

## Diagnostics and debugging

Diagnostics show at the end of their line from hints up (`end-of-line-diagnostics`), and in full under the cursor's line from warnings up (`[editor.inline-diagnostics]`), so a half-screen tile stays readable; `space u d` hides the end-of-line ones. Debugging uses helix's built-in templates for the debuggers mise installs (delve for Go, netcoredbg for C#; lldb-dap for Rust, C and C++ from `clang/`): `space G`.

To check a language, run `helix --health LANG` in a terminal. No language server, formatter or debugger line shows ✘, except javascript's debugger `''`, which is helix's own placeholder. `tests/unit.d/toolchain-test.sh` runs this check for every language.

## Reference

<!-- generated by tools/docs: reference -->
**Packages** (`helix/packages`): `steel-bin` (AUR: prebuilt Steel CLI (steel, forge, steel-language-server, cargo-steel-lib) for Helix plugins), `jdtls` (AUR: Java language server; no mise backend ships it (Eclipse's file names are timestamped)), `jre-openjdk` (jdtls's runtime: jdtls needs java-runtime>=21, which the headless JRE does not provide; without this yay picks jdk-openjdk)

**Built here** (`helix/pkg/*/PKGBUILD`, makepkg): `helix-steel`

**Linked into your home** (stow, `install.sh --link`):

- `~/.config/helix/config.toml`
- `~/.config/helix/languages.toml`
- `~/.config/helix/themes/palette.toml`

**Rendered from the palette** (`theme`):

- `helix/.config/helix/languages.toml.tmpl` → `helix/.config/helix/languages.toml`: `home`
- `helix/.config/helix/themes/palette.toml.tmpl` → `helix/.config/helix/themes/palette.toml`: `accent`, `ansi10`, `ansi11`, `ansi12`, `ansi13`, `ansi2`, `ansi3`, `ansi4`, `ansi5`, `ansi6`, `ansi9`, `bg_desktop`, `bg_hover`, `bg_surface`, `bg_widget`, `border_inactive`, `diff_add`, `diff_change`, `diff_remove`, `error`, `fg_bright`, `fg_disabled`, `fg_editor`, `fg_muted`, `fg_secondary`, `fg_text`, `info`, `name`, `selection_bg`, `selection_fg`, `syn_boolean`, `syn_comment`, `syn_constant`, `syn_function`, `syn_keyword`, `syn_number`, `syn_operator`, `syn_preproc`, `syn_special`, `syn_string`, `syn_type`, `term_bg`, `warning`

**`reload.sh`** (run by `theme set`): running helix editors re-read config.toml and the rendered themes/palette.toml; helix reloads its config on SIGUSR1, as :config-reload does. The process is `helix` (the /usr/bin link's name), not `hx`, the binary it points to.
<!-- end generated -->
