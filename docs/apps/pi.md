# pi

Pi, the coding agent (`pi`), with the LazyPi extension catalog and a theme for every palette.

Pi comes from AUR (`pi-coding-agent-bin`, the release binary), so LazyPi doesn't install it with `npm -g`. `setup.sh` runs `npx @robzolkos/lazypi --yes` (pinned, through mise's node) to install the whole catalog through `pi install`: sub-agents, ask-user, web access, memory, plan, simplify, add-dir, prompt templates, the Claude Code CLI provider, plannotator, diff review, powerbar, usage, raw paste, tasks, side chat, shell overlays, the research loops, Compound Engineering (skipped without bun) and three theme packs. It runs again only when the pinned version changes (`pi/lazypi.stamp`); `npx @robzolkos/lazypi status`, `update`, `remove ID` and `doctor` manage it by hand.

Instructions: `~/.pi/agent/APPEND_SYSTEM.md` links to `claude/.claude/CLAUDE.md`, so Pi and Claude Code follow the same global rules; `~/.pi/agent/AGENTS.md` stays the compound plugin's file.

Themes: `{palette}.json.tmpl` renders once per palette into `~/.pi/agent/themes/` (`alchemist`, `moonfly`, `solarized-light`, `space`, `space-light`). `setup.sh` sets Pi's `theme` to `moonfly`, and `reload.sh` switches it to the active palette on `theme set`; Pi hot-reloads it, and any other palette's theme is one `/settings` pick away.

Look: Claude Code's, from `pi-claude-code-ui` (pinned; `setup.sh` installs it after the catalog). Consecutive tool calls fold into one line (`Read 2 files, ran 1 shell command`; Ctrl+O expands), edits show a syntax-highlighted diff with word-level marks, finished thinking collapses to `Thought for Ns`, prompts carry a `❯`, and the spinner names what runs. Bash rows show a label the model writes with each call (`bashIntent: model`, a few output tokens per call; `/cc-tools intent off` turns it off). `setup.sh` sets `terminalTheme: false` before the extension first loads, because it would otherwise switch Pi to its `system` theme over the palette pair, plus `themeAdaptive: true` so its diffs, connectors and spinner take the pair's colors, and `quietStartup: "header"` so a session opens on Pi's header without the list of every loaded resource.

Footer: the shell prompt (`lambda-footer`, the zsh theme cdimascio-lambda): `λ dotfiles git:(main) ✗` on the left, in the same palette roles as zsh's, from `~/.config/theme/colors.sh` (re-read when `theme set` rewrites it): a bold `success` λ, `error` after a failed tool as after a failed command; the directory's last component `fg_bright`; `git:(` `)` `fg_text`, the branch `link`, an `error` `✗` when `git status --porcelain` lists anything; the model, thinking level, context and session cost dim on the right. LazyPi's powerbar, whose meters are block glyphs, stays installed but its `settings.json` entry loads no extensions (`"extensions": []`), so a LazyPi run doesn't bring it back; `setup.sh` sets that.

The themes keep hue for meaning, each color pushed to a 4.5:1 contrast on the background: your messages sit on an accent-tinted band; the `!` bash mode and the spinner's verb are the accent (`spinnerVerbColor: bashMode`: what is active now); headings and tool titles are bright, list bullets and custom-message labels muted, quote bars the border grey; links and search matches use `link`; success, warning and error mark outcomes. Code is the one place with a full color set, where hue is the token's type: the palette's `syn_*` roles, the same as vim's and helix's (on Moonfly: keywords violet, preproc and operators cranberry, types emerald, functions sky, strings khaki, constants orange); diffs use the palette's `diff_*` colors. The theme brightens the editor border with the thinking level (border grey, muted, secondary, text, bright, then `warning` for xhigh and max), but the mascot overrides it with its mode border (below); bash mode keeps the theme's.

Mascot: Zero (Mega Man X5) stands at the left end of the row above the editor, facing in, and acts out the run: idle while Pi waits for you, catching his breath while the model thinks, walking while it writes, charging his buster when a tool asks for you, dashing for read/grep/find/ls, the W-Shredder for bash, saber slashes for edit, a three-hit combo for write, a jump for web tools, the spinning slash for subagents and the ice dive for any other tool. One-off moments play over that: he beams in when Pi starts, sheathes his saber when a run starts, takes a hit when a tool fails, drops to one knee when you abort a run, fires his giga attack when the context is compacted, and strikes his victory pose when a run finishes. `~/.pi/agent/extensions/mascot/index.ts` draws him with the Kitty graphics protocol (one image id, each frame replaces the last); a terminal without image support shows nothing. `/mascot` hides or shows him, `/mascot POSE` previews a pose, `PI_MASCOT_ROWS` sets his height (6 rows), `PI_MASCOT_SIDE=right` moves him to the right end.

Briefing: while Pi plans (its active tools have neither `edit` nor `write`, which is how pi-plan's read-only `/plan` mode looks from outside), a darkened close-up portrait replaces the sprite at the right end of that row, drawn in truecolor half-blocks (`▀`, two pixels per cell: plain text, no image protocol). Its mouth moves while the model writes the plan and it blinks every 3-6 s; terminals narrower than 100 columns keep the sprite. The frames come from `~/Projects/ascii-motion-projects/zero-brief/brief.json` (`PI_MASCOT_BRIEF` overrides it), built by that local project's `build.py [COLS]` from a portrait image and kept out of this repo like the sprites; `PI_MASCOT_ARMOR` picks the palette (`crimson`, `obsidian`). `/mascot brief` toggles a preview outside plan mode.

Mode border: the mascot extension draws the input editor's border as a heavy line (`━`) in a bright terminal color from his armor, so the mode reads at a glance: bright cyan (the helmet gem) while planning, the armor color otherwise (bright red for `crimson`, bright magenta for `obsidian`). They are ANSI colors 91/95/96, so the terminal palette sets the exact shade. It patches pi-tui's `Editor.render`, which every editor goes through (Pi's own, pi-raw-paste's, pi-claude-code-ui's wrapper), so extension load order doesn't matter. A `!` bash command keeps Pi's bash-mode border.

The sprites are Capcom's, so they never enter this public repo: `pi-mascot-import SHEET` cuts them from The Spriters Resource's 1490x4504 X5 Zero sheet (PNG, saved from a browser: the site refuses scripted downloads) into `~/.local/share/pi-mascot/zero/` (`frames/*.png`, `poses.json`). Every pose comes from that one lossless sheet, so Zero has one palette, pixel size and outline throughout. The script holds each pose's frame boxes on the sheet and keys out the backdrop and box colors by palette index (exact colors: no flood fill, no halo). Every frame lands on one shared canvas (112x64 sprite pixels): his feet on one baseline, his armor centered on one line and nudged to overlap the previous frame, so effects move around a body that stays put; the frames are flipped to face right. Each frame is upscaled 4x with ffmpeg's xBR pixel-art filter (`xbr=4`: smooth contours, crisp highlights), the color and the alpha mask separately, after the edge colors are bled into the transparent area so edges take no fringe. Pi reads the frames at startup: `/reload` after an import. Without the import, the extension stays off.

Key: Pi reads the Anthropic key from `$ANTHROPIC_API` (`auth.json`: `"key": "!printenv ANTHROPIC_API"`, set by `setup.sh` unless `/login` already saved one). The key itself lives in `~/.config/zsh/private.zsh` (see [zsh](zsh.md)), so a Pi started outside a zsh session has none. Pi writes `settings.json` and `auth.json` itself, so the repo doesn't link them; `setup.sh` only sets those two keys.

## Reference

<!-- generated by tools/docs: reference -->
**Packages** (`pi/packages`): `pi-coding-agent-bin` (Pi, the coding agent (AUR: the npm release as one binary)), `ripgrep` (Pi's faster in-repository search (its optional dependency)), `python-pillow` (pi-mascot-import cuts the mascot's sprite sheet), `ffmpeg` (pi-mascot-import upscales the sprites with its xBR filter)

**Linked into your home** (stow, `install.sh --link`):

- `~/.local/bin/pi-mascot-import`
- `~/.pi/agent/APPEND_SYSTEM.md`
- `~/.pi/agent/extensions/lambda-footer/index.ts`
- `~/.pi/agent/extensions/mascot/index.ts`
- `~/.pi/agent/themes/{palette}.json`

**Rendered from the palette** (`theme`):

- `pi/.pi/agent/themes/{palette}.json.tmpl` → `pi/.pi/agent/themes/{palette}.json`: `accent`, `ansi13`, `bg_widget`, `border_hairline`, `border_inactive`, `diff_add`, `diff_remove`, `error`, `fg_bright`, `fg_editor`, `fg_muted`, `fg_secondary`, `fg_text`, `link`, `slug`, `success`, `syn_comment`, `syn_function`, `syn_keyword`, `syn_number`, `syn_operator`, `syn_string`, `syn_type`, `term_bg`, `variant`, `warning`

**`setup.sh`** (run by `install.sh --setup`): Pi's extensions (the LazyPi catalog), its theme pair (the repo's palettes, rendered into ~/.pi/agent/themes) and its Anthropic key source. Pi writes settings.json and auth.json itself (/settings, /login, pi install), so the repo sets only these keys in them.

**`reload.sh`** (run by `theme set`): switch Pi's active theme to the new palette; Pi hot-reloads settings.json.
<!-- end generated -->
