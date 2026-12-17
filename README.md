# dotfiles: Arch + niri + Quickshell (ThinkPad T14)

An Arch Linux desktop on niri and [dhrruvsharma/shell](https://github.com/dhrruvsharma/shell) (Quickshell), login through greetd and ReGreet, themed from one switchable palette (default:
**Gemini**, `nchhillar2004/gemini.nvim`, in the rounded-isometric Isoform look). Each app has its own folder; GNU stow links them into `~/.config` and `~/.local`.

```bash
git clone https://github.com/T-450/dotfiles ~/dotfiles
~/dotfiles/install.sh            # packages, theme, links, setup, units; safe to re-run
theme set solarized-light        # recolor everything (or super+shift+t)
```

New here? Follow [Get started](docs/onboarding.md). Documentation: [docs/](docs/README.md): install, every app, session, theming, keybindings,
testing. Started from [DreamMaoMao/mango-config](https://github.com/DreamMaoMao/mango-config).
