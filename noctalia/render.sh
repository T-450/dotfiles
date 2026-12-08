#!/usr/bin/env bash
# noctalia/render.sh: isoform.png, the desktop, greeter and lock wallpaper, drawn from the palette:
# square-cornered beams, slabs and towers on an isometric floor, flat tops with sides shaded by the
# way they face, mostly neutral with a few accent pieces. Run by `theme` after rendering templates;
# remade only when its inputs changed. The layout is seeded by the palette slug, so a palette
# always gets the same picture. Usage: render.sh
set -euo pipefail
self=$(realpath "$0") # before the cd: $0 may be relative
cd "$(dirname "$self")"
colors=../theme/.config/theme/colors.sh
home_png=.local/share/backgrounds/isoform.png
root_png=root/usr/share/backgrounds/isoform.png # the greeter can't read a home
stamp=render.stamp # sha256 of what the picture is made from
. "$colors"
if ! command -v rsvg-convert >/dev/null; then
	echo "skip    noctalia: no rsvg-convert (install.sh --packages)" >&2
	exit 0
fi
inputs=$({ grep '^THEME_' "$colors"; cat "$self"; } | sha256sum | cut -d' ' -f1)
[[ -f $home_png && -f $root_png && $(cat "$stamp" 2>/dev/null) == "$inputs" ]] && exit 0

mkdir -p "$(dirname "$home_png")" "$(dirname "$root_png")"
svg=$(mktemp --suffix=.svg)
trap 'rm -f "$svg"' EXIT
python3 -I - "$THEME_SLUG" "$THEME_BG_DESKTOP" "$THEME_FG_TEXT" "$THEME_SHADOW" \
	"$THEME_ACCENT" "$THEME_BADGE" "$THEME_LINK" "$THEME_WARNING" >"$svg" <<'EOF'
import math, random, sys

slug, bg, fg, shadow, *accents = sys.argv[1:]
W, H, UNIT = 1920, 1080, 34          # px per floor unit
COLS, ROWS = 70, 70                  # floor grid in units: its diamond covers the frame
ORIGIN = (W * 0.5, H * 0.5 - 35 * UNIT)  # the grid's center on the frame's center


def rgb(c):
    return [int(c[i:i + 2], 16) for i in (1, 3, 5)]


def mix(a, b, f):
    a, b = rgb(a), rgb(b)
    return "#%02x%02x%02x" % tuple(round(x + (y - x) * f) for x, y in zip(a, b))


def iso(x, y, z=0.0):
    c, s = math.cos(math.pi / 6), math.sin(math.pi / 6)
    return (ORIGIN[0] + (x - y) * c * UNIT, ORIGIN[1] + (x + y) * s * UNIT - z * UNIT)


def outline(x, y, w, d, r, steps=10):
    """A rounded rectangle on the floor, counter-clockwise, as (point, outward normal) pairs."""
    r = min(r, w / 2, d / 2)
    corners = ((x + w - r, y + d - r, 0), (x + r, y + d - r, 90), (x + r, y + r, 180), (x + w - r, y + r, 270))
    pts = []
    for cx, cy, a0 in corners:
        for i in range(steps + 1):
            a = math.radians(a0 + 90 * i / steps)
            n = (math.cos(a), math.sin(a))
            pts.append(((cx + r * n[0], cy + r * n[1]), n))
    return pts


def path(points):
    return "M" + "L".join(f"{px:.1f},{py:.1f}" for px, py in points) + "Z"


def solid(x, y, w, d, h, r, top):
    ring = outline(x, y, w, d, r)
    out = [f'<path d="{path(iso(px, py, -0.15) for (px, py), _ in ring)}" fill="{shadow}" '
           f'opacity="0.35" filter="url(#soft)" transform="translate({UNIT * 0.5:.0f},{UNIT * 0.35:.0f})"/>']
    # side faces: those whose normal points at the viewer (+x or +y), shaded by how far they
    # turn from the light (upper left): the left side stays near the top color, the right darkens
    for i in range(len(ring)):
        (p, n), (q, m) = ring[i], ring[(i + 1) % len(ring)]
        nx, ny = (n[0] + m[0]) / 2, (n[1] + m[1]) / 2
        if nx + ny <= 0:
            continue
        turn = (nx - ny + 1.5) / 3          # 0 facing left .. 1 facing right
        face = mix(top, shadow, 0.28 + 0.34 * turn)
        quad = [iso(*p, 0), iso(*q, 0), iso(*q, h), iso(*p, h)]
        out.append(f'<path d="{path(quad)}" fill="{face}" stroke="{face}" stroke-width="0.6"/>')
    out.append(f'<path d="{path(iso(px, py, h) for (px, py), _ in ring)}" fill="{top}"/>')
    return out


rnd = random.Random(slug)
taken = set()
neutral = mix(bg, fg, 0.13)
pieces = []
for _ in range(2000):
    if len(pieces) == 18:
        break
    # straight edges only, like the windows and the shell: r = 0 is a plain box
    kind = rnd.choice(("beam", "beam", "slab", "tower"))
    if kind == "beam":
        long, short = rnd.choice((3, 4, 5, 6)), rnd.choice((1, 2))
        w, d = (long, short) if rnd.random() < 0.5 else (short, long)
    elif kind == "slab":
        w, d = rnd.choice(((2, 2), (3, 2), (2, 3), (3, 3)))
    else:
        w = d = rnd.choice((1, 2))
    r = 0
    x, y = rnd.randrange(1, COLS - w - 1), rnd.randrange(1, ROWS - d - 1)
    cells = {(i, j) for i in range(x - 1, x + w + 1) for j in range(y - 1, y + d + 1)}
    sx, sy = iso(x + w / 2, y + d / 2)
    # leave the upper left calm: it is where windows and the greeter card sit
    if cells & taken or not (W * 0.08 < sx < W * 0.98 and H * 0.12 < sy < H * 0.98) or (sx < W * 0.45 and sy < H * 0.5):
        continue
    taken |= cells
    h = rnd.choice((0.5, 1, 1, 1.5, 2)) if kind != "tower" else rnd.choice((1.5, 2.5))
    pieces.append([x + y, x, y, w, d, h, r, neutral])
# few colored pieces, many quiet ones: the maze reads as structure, the accents as points
for piece, color in zip(rnd.sample(pieces, len(accents)), accents):
    piece[7] = color

print(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
print(f'<defs><filter id="soft" x="-50%" y="-50%" width="200%" height="200%">'
      f'<feGaussianBlur stdDeviation="{UNIT * 0.35:.0f}"/></filter></defs>')
print(f'<rect width="{W}" height="{H}" fill="{bg}"/>')
dot = mix(bg, fg, 0.08)
for i in range(COLS + 1):
    for j in range(ROWS + 1):
        if (i + j) % 2 == 0:
            px, py = iso(i, j)
            if 0 <= px <= W and 0 <= py <= H:
                print(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="1.4" fill="{dot}"/>')
for _, x, y, w, d, h, r, top in sorted(pieces):   # far to near
    print("\n".join(solid(x, y, w, d, h, r, top)))
print("</svg>")
EOF
rsvg-convert -w 1920 -h 1080 -o "$home_png" "$svg"
cp "$home_png" "$root_png"
echo "$inputs" >"$stamp"
echo "render  noctalia: isoform.png ($THEME_SLUG)"
