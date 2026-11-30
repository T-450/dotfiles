# helix

Helix, a modal editor set up for every language in the toolchain (including C/C++, Rust, C#, Angular/TypeScript/HTML/CSS/SCSS, Markdown, TOML and Scheme), with the Steel plugin system enabled (`grove.hx`, `xit.hx`, `context.hx`, `who.hx`, `smooth-scroll.hx`, `splash.hx`, `microscope.hx`), custom Steel QOL commands, standalone `scooter` find-and-replace, rich IDE visual defaults, Vim and AstroNvim keys added where helix binds nothing (two named exceptions), and a 1:1 Alchemist default theme alongside per-palette and live-tracking `palette` themes.

Helix here is [mattwparas's `steel-event-system` branch](https://github.com/mattwparas/helix/tree/steel-event-system): upstream helix master with the embedded Steel Scheme plugin/event system (PR [#8675](https://github.com/helix-editor/helix/pull/8675)). Neither Arch nor the AUR ships a pinned `/usr/bin/helix` package for it (AUR's `helix-steel-git` tracks unpinned HEAD and installs `/usr/bin/hx`), so `pkg/helix-steel/PKGBUILD` builds a pinned `steel-event-system` commit (`8c381ba378`, `pkgver` 20261120.g8c381ba378) from source with `--features steel,git`, the way Arch builds helix: the commit's tarball checked by SHA-256, cargo with the locked dependencies, and helix's build script, which fetches each tree-sitter grammar at the git revision `languages.toml` pins and compiles it. The build takes about 8 minutes on this laptop; makepkg installs `cargo` and `git` for it and removes what it installed afterwards. It installs in Arch's own layout: `/usr/lib/helix-steel/hx` beside `runtime/`, `/usr/bin/helix` a link, the desktop file and completions renamed `hx` to `helix`. It replaces Arch's `helix` (`provides`/`conflicts`). Its version is the PKGBUILD's `pkgver` (`docs/reference/installed.md` lists only `packages` entries). To move to another commit, change `_commit`, `pkgver` (`YYYYMMDD.g<short>`) and the tarball's `sha256sums` together, then check `helix --health` and `config.toml`.

`steel-bin` (AUR, prebuilt) provides the companion Steel CLI tools: `steel` (REPL), `forge`, `cargo-steel-lib`, and `steel-language-server` (wired for `scheme` / `.scm` files in `languages.toml`, so editing `~/.config/helix/init.scm` and `helix.scm` gets LSP support).

On a machine that has another `helix` provider (`helix` or `helix-gj1118`), swap once by hand: `sudo pacman -Rdd helix-gj1118` (or `sudo pacman -Rns helix`), then `./install.sh` (its makepkg runs with `--noconfirm`, which would refuse to remove the conflicting package). A fresh install never has Arch's `helix`. To switch to stock Arch `helix`: `sudo pacman -Rdd helix-steel && sudo pacman -S helix`, drop `pkg/helix-steel/` and `steel-bin`, and put `helix` back in `helix/packages`.

## Steel plugins & QOL commands

`helix/setup.sh` installs seven pure-Scheme Steel plugins (and their dependencies `chuwy/notify.hx` and `ivoronin/devicons.hx`) pinned by exact GitHub commit SHA into `~/.local/share/steel/cogs/`, and compiles `xit.hx`'s tiny C tree-sitter grammar into `~/.config/helix/runtime/grammars/xit.so` alongside its highlight query. Installing directly from commit tarballs avoids `steel-bin`'s missing `steel/packages/packages.scm` in `forge pkg install` and stays 100% pure Scheme (zero Rust dylib ABI coupling against `helix-steel`'s embedded `steel-core`).

- **`grove.hx`** (`ivoronin/grove.hx`): Zed-style docked file tree with Nerd Font icons, indent guides and Git status (`space x` focuses it, `space X` toggles always-visible pinning; starts pinned on `helix -w .`).
- **`xit.hx`** (`j03-dev/xit.hx`): Helix-native Git UI buffer (`space t g` / `:Git`, `space t d` / `:git-diff`, `space t b` / `:git-branches`) with inline diff folding, hunk/selection staging, commits and branch graph.
- **`context.hx`** (`sandalbanditten/context.hx`): Tree-sitter breadcrumbs rendered in the center of the statusline.
- **`who.hx`** (`Ra77a3l3-jar/who.hx`): Inline `git blame` for the current line (`space B` / `:who-toggle`).
- **`smooth-scroll.hx`** (`thomasschafer/smooth-scroll.hx`): Smooth scrolling on `C-d`, `C-u`, `PageUp` and `PageDown`.
- **`splash.hx`** (`mattwparas/splash.hx`): Startup dashboard when Helix starts with no arguments.
- **`microscope.hx`** (`chuwy/microscope.hx`): Telescope-style custom picker framework, wired in `helix.scm` for workspace TODO/FIXME/HACK/NOTE search (`space o t`), git-tracked files (`space o g`) and directory browsing (`space o e`).

`helix/.config/helix/helix.scm` also provides custom Steel QOL commands: smart `0` (`:smart-line-start` / `:extend-smart-line-start` toggling first non-whitespace ↔ column 0), line moving (`Alt+j`/`Alt+k`), line duplication (`:duplicate-line-below` / `:duplicate-line-above`), clipboard path helpers (`:yank-path`, `:yank-abs-path`, `:yank-file-line`), `:trim-trailing-whitespace`, and `:open-in-browser` (`gh browse` at the cursor line). Project-wide interactive find-and-replace runs standalone `scooter` (from `mise`) in a floating Ghostty popup (`space t s`).

## Languages & formatting

mise installs the language servers, formatters and debuggers, except `clangd`, `jdtls` and `steel-language-server`, which pacman/AUR install. Start helix from a terminal, because only zsh puts mise's tools on `PATH` ([mise](mise.md#programs-started-outside-a-terminal-dont-see-the-tools)). Code languages enable `auto-format = true` on save; Markdown stays manual (`space l f`). `languages.toml` names servers and overrides where helix's defaults need tuning:

- **C / C++**: `clangd` with `--background-index --clang-tidy --completion-style=detailed --header-insertion=iwyu` and `lldb-dap`.
- **Rust**: `rust-analyzer` with `clippy` on save, `cargo.allFeatures = true`, proc macros and inlay hints; `lldb-dap`.
- **C#**: `roslyn-language-server` with full inlay hints, `csharpier format --write-stdout` for formatting, and `netcoredbg`.
- **Angular / TypeScript / JS / JSON / HTML / CSS / SCSS**: `typescript-language-server` (running TypeScript 6's tsserver, because TypeScript 7 ships none) + `biome lsp-proxy` for TS/JS/JSON; `vscode-html-language-server` and `vscode-css-language-server` + `prettier` for HTML/CSS/SCSS; `@angular/language-server` (`ngserver`, gated by `required-root-patterns = ["angular.json"]`) wired on `typescript` and `html` templates.
- **Python**: `ty` and `ruff`.
- **TOML / YAML / Markdown / Scheme / xit**: `tombi` for TOML, `yaml-language-server` + `yamlfmt` for YAML, `marksman` + manual `prettier` for Markdown (`prose-wrap=preserve`, fenced code untouched), `steel-language-server` for `.scm` (including `init.scm` and `helix.scm`), and `xit`'s compiled tree-sitter grammar for `*git*` buffers.
- **CMake / Meson**: `neocmakelsp` and `mesonlsp` (archived upstream at 5.0.4, still works).

Go, Zig, Java and Bash use helix's built-in servers. `theme` renders `languages.toml` from `languages.toml.tmpl` because the `tsserver`, `ngserver` and `xit` grammar paths contain your home directory.

## Theme & visual defaults

`themes/{palette}.toml.tmpl` renders one Helix theme per desktop palette (`alchemist`, `moonfly`, `solarized-light`, …) while `themes/palette.toml.tmpl` renders `palette`, which tracks `theme set`. `config.toml` defaults to `theme = "alchemist"` for a 1:1 `habamax/vim-alchemist` look matching [vscodium](vscodium.md) (bold types and function/method definitions, calm unbolded operators, warm orange cursor and active line number, dark `bg_desktop` gutter beside `term_bg` ground, teal normal-mode statusline badge, and 6-tier rainbow brackets). Switch to `:theme palette` any time to track the active desktop palette; `reload.sh` sends running editors `SIGUSR1` (`:config-reload`) on `theme set`.

Visual defaults in `config.toml` turn on relative line numbers, `cursorline`, `bufferline = "multiple"`, `color-modes = true`, `popup-border = "all"`, `rulers = [100]`, `rainbow-brackets = true`, `indent-guides` (`▏`), `whitespace.render` (`trailing`, `tab`, `nbsp`, `nnbsp`), `lsp.display-inlay-hints = true`, bar insert cursor / underline select cursor, and a full statusline (mode, LSP spinner, git branch, filename, diagnostics, selections, position, encoding, line endings and filetype, plus `context.hx` breadcrumbs in the center).

## Keys

Helix keeps its own grammar: select first, then act (`w d`, not Vim's `d w`). Keys for Vim, AstroNvim and Steel plugins are added only where upstream helix binds nothing (preserving every upstream `space` binding), with two named exceptions:

- **Ctrl+C** copies the selection to the system clipboard (helix's own Ctrl+C, toggle comments, stays on `space c`); Ghostty's Ctrl+V pastes. `space y`/`space p` still use the clipboard too.
- **`$`** goes to the line end, as in Vim. The command it replaces, `shell_keep_pipe` (keep the selections whose shell command succeeds), moves to **Alt+$**.

| Key | Does | Notes / Helix's own key |
|---|---|---|
| `$` / `0` / `^` | line end / smart line start (non-blank ↔ col 0) / first non-blank (select mode extends) | `gl` / `gh` / `gs` |
| `Alt+j` / `Alt+k` | move current line or selection down / up (normal & select) | Steel `helix.scm` |
| `C-d` `C-u` `PgUp` `PgDn` | smooth half-page / full-page scroll | `smooth-scroll.hx` |
| `C-h` `C-j` `C-k` `C-l` | focus the split to the left / below / above / right | `C-w h/j/k/l` |
| `]b` / `[b` | next / previous buffer | `gn` / `gp` |
| `space x` / `X` | focus Grove file tree / toggle always-visible pinning | `grove.hx` (`space e` native picker unchanged) |
| `space B` | toggle inline git blame on current line | `who.hx` |
| `space o t` / `g` / `e` / `b` | Microscope TODOs / git files / explorer; open file:line on GitHub | `microscope.hx` / `gh browse` |
| `space m p` `P` `l` `w` `d` `D` | yank rel/abs path, yank `file:line`, trim trailing whitespace, duplicate line below/above | Steel `helix.scm` |
| `space t t` / `f` / `l` / `s` | Ghostty (tiled / floating), lazygit, or scooter find-and-replace in working dir | `mmsg dispatch spawn` |
| `space t g` / `d` / `b` | native Git status (`:Git`), diff (`:git-diff`), branches (`:git-branches`) | `xit.hx` |
| `space l a` `r` `f` `s` `S` `d` `D` `h` `R` | code action, rename, format, symbols, diagnostics, signature help, LSP restart | AstroNvim LSP group |
| `space u w` `n` `i` `h` `d` `c` `z` | toggle soft wrap, relative numbers, indent guides, inlay hints, EOL diagnostics, auto-completion, whitespace | `:toggle` |
| `space q` / `Q` / `n` | quit split / quit helix / new scratch buffer | `:q` / `:qa` / `:new` |

Unchanged on purpose, because helix uses those keys: `space e` (file explorer), `space f` `b` `d` `g` (pickers), `space c` (comment), `space w` (window menu), `space G` (debugger). Operators (`dd`, `yy`, `cc`) are not ported: they would make helix's `d`, `y`, `c` wait for a second key. `space ?` searches every command by name.

`space t t/f/l/s` asks mango to start the window (`mmsg dispatch spawn`), so it is a new window and not a child of helix's terminal, which mango would swallow.

mango binds no Alt key but alt+esc and alt+tab, so every helix Alt command works: Alt+j/k (move lines), Alt+s (split selection on newlines), Alt+x (shrink to line bounds), Alt+a (select all siblings), Alt+e, Alt+arrows and Alt+o/i/p/n.

## Diagnostics and debugging

Diagnostics show at the end of their line from hints up (`end-of-line-diagnostics`), and in full under the cursor's line from warnings up (`[editor.inline-diagnostics]`), so a half-screen tile stays readable; `space u d` hides the end-of-line ones. Debugging uses helix's built-in templates for the debuggers mise installs (delve for Go, netcoredbg for C#; lldb-dap for Rust, C and C++ from `clang/`): `space G`.

To check a language, run `helix --health LANG` in a terminal. No language server, formatter or debugger line shows ✘, except javascript's debugger `''`, which is helix's own placeholder. `tests/unit.d/toolchain-test.sh` runs this check for every language.

## Reference

<!-- generated by tools/docs: reference -->
**Packages** (`helix/packages`): `steel-bin` (AUR: prebuilt Steel CLI (steel, forge, steel-language-server, cargo-steel-lib) for Helix plugins), `jdtls` (AUR: Java language server; no mise backend ships it (Eclipse's file names are timestamped)), `jre-openjdk` (jdtls's runtime: jdtls needs java-runtime>=21, which the headless JRE does not provide; without this yay picks jdk-openjdk)

**Built here** (`helix/pkg/*/PKGBUILD`, makepkg): `helix-steel`

**Linked into your home** (stow, `install.sh --link`):

- `~/.config/helix/config.toml`
- `~/.config/helix/helix.scm`
- `~/.config/helix/init.scm`
- `~/.config/helix/languages.toml`
- `~/.config/helix/themes/palette.toml`
- `~/.config/helix/themes/{palette}.toml`

**Rendered from the palette** (`theme`):

- `helix/.config/helix/languages.toml.tmpl` → `helix/.config/helix/languages.toml`: `home`
- `helix/.config/helix/themes/palette.toml.tmpl` → `helix/.config/helix/themes/palette.toml`: `accent`, `ansi10`, `ansi11`, `ansi12`, `ansi13`, `ansi14`, `ansi2`, `ansi3`, `ansi4`, `ansi5`, `ansi6`, `ansi9`, `badge`, `bg_desktop`, `bg_hover`, `bg_surface`, `bg_widget`, `border_hairline`, `border_inactive`, `diff_add`, `diff_change`, `diff_remove`, `error`, `fg_bright`, `fg_disabled`, `fg_editor`, `fg_muted`, `fg_secondary`, `fg_text`, `info`, `link`, `name`, `selection_bg`, `selection_fg`, `syn_boolean`, `syn_comment`, `syn_constant`, `syn_function`, `syn_keyword`, `syn_number`, `syn_operator`, `syn_preproc`, `syn_special`, `syn_string`, `syn_type`, `term_bg`, `term_cursor`, `warning`
- `helix/.config/helix/themes/{palette}.toml.tmpl` → `helix/.config/helix/themes/{palette}.toml`: `accent`, `ansi10`, `ansi11`, `ansi12`, `ansi13`, `ansi14`, `ansi2`, `ansi3`, `ansi4`, `ansi5`, `ansi6`, `ansi9`, `badge`, `bg_desktop`, `bg_hover`, `bg_surface`, `bg_widget`, `border_hairline`, `border_inactive`, `diff_add`, `diff_change`, `diff_remove`, `error`, `fg_bright`, `fg_disabled`, `fg_editor`, `fg_muted`, `fg_secondary`, `fg_text`, `info`, `link`, `name`, `selection_bg`, `selection_fg`, `slug`, `syn_boolean`, `syn_comment`, `syn_constant`, `syn_function`, `syn_keyword`, `syn_number`, `syn_operator`, `syn_preproc`, `syn_special`, `syn_string`, `syn_type`, `term_bg`, `term_cursor`, `warning`

**`setup.sh`** (run by `install.sh --setup`): install pinned pure-Scheme Steel plugins into ~/.local/share/steel/cogs and compile xit.hx's tree-sitter grammar into ~/.config/helix/runtime. Direct GitHub commit tarballs avoid steel-bin's broken `forge pkg install` (missing steel/packages/packages.scm) and keep every plugin and transitive dependency pinned by exact commit SHA.

**`reload.sh`** (run by `theme set`): running helix editors re-read config.toml and the rendered themes/palette.toml; helix reloads its config on SIGUSR1, as :config-reload does. The process is `helix` (the /usr/bin link's name), not `hx`, the binary it points to.
<!-- end generated -->
