#!/usr/bin/env bash
# lxqt/setup.sh: mask swaync if its unit still exists, and keep pcmanfm-qt's desktop/view defaults
# clean and a wallpaper set (pcmanfm-qt rewrites settings.conf on wallpaper picks, so only these
# keys are patched).
if systemctl --user cat swaync.service &>/dev/null; then
	systemctl --user is-enabled swaync.service 2>/dev/null | grep -qx masked || systemctl --user mask swaync.service
fi

python3 -I - "$HOME/.config/pcmanfm-qt/lxqt/settings.conf" <<'EOF'
import configparser, os, pathlib, sys

path = pathlib.Path(sys.argv[1])
path.parent.mkdir(parents=True, exist_ok=True)
cfg = configparser.RawConfigParser(strict=False)
cfg.optionxform = str
if path.exists():
    cfg.read(path, encoding="utf-8")

want = {
    "Desktop": {
        "WallpaperMode": "zoom",
        "HideItems": "true",
        "Font": '"Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"',
    },
    "FolderView": {
        "ScrollPerPixel": "true",
        "SidePaneIconSize": "20",
        "ShowFullNames": "true",
    },
    # Tools > Open Current Folder in Terminal (F4) and Open in Terminal start this command in the
    # folder: Ghostty opens there (working-directory = inherit, gtk-single-instance = false)
    "System": {
        "Terminal": "ghostty",
    },
}

# the palette's isoform.png (render.sh) until a picture is picked in Desktop Preferences; a pick
# is kept
wall = cfg.get("Desktop", "Wallpaper", fallback="")
if not wall or not os.path.exists(wall):
    want["Desktop"]["Wallpaper"] = os.path.expanduser("~/.local/share/backgrounds/isoform.png")

changed = []
for sec, kvs in want.items():
    if not cfg.has_section(sec):
        cfg.add_section(sec)
    for k, v in kvs.items():
        if cfg.get(sec, k, fallback=None) != v:
            cfg.set(sec, k, v)
            changed.append(f"{sec}.{k}")

if changed:
    tmp = path.with_name(f".{path.name}.{os.getpid()}.tmp")
    with tmp.open("w", encoding="utf-8") as f:
        cfg.write(f, space_around_delimiters=False)
    os.replace(tmp, path)
    for item in changed:
        print(f"config  pcmanfm-qt {item}")
EOF
