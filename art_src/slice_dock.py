"""Cut the bag dock out of the user's dock design (dock2ref.png, 160x466):

  DockHead      top of the column with the first (see-through) bag well
  DockUnit      one more bag well (repeatable; the last well uses only its top WELL_H rows)
  DockTail      the keyring plate and the bottom ornament
  DockTailEmpty the same without the keys (when the keyring isn't shown)
  DockTab       the small tab with the backpack, which stays on the window edge
  ButtonSettings / BadgeNoQuest   the title-bar cog and the "no quest needs this" badge
  Dock*H        the same dock pieces turned sideways (transposed: the column's top becomes the
                left end, its window side the bottom), for the dock along the window's top; the
                tab's backpack is put back upright


Wells are transparent: Blizzard's own bag buttons (and their empty-slot art) show through them.
Faint stray alpha from the export is cleared. Pieces are padded to power-of-two canvases;
ArtData.lua is rewritten with their real and padded sizes.

usage (from the repo root): python3 art_src/slice_dock.py art_src/dock2ref.png Media"""
import os
import sys
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
ref = Image.open(src).convert("RGBA")

# Clear export noise (alpha below 28 is stray haze, not art).
r, g, b, a = ref.split()
a = a.point(lambda v: 0 if v < 28 else v)
ref = Image.merge("RGBA", (r, g, b, a))

X0, X1 = 34, 149          # column outer edges
HEAD = (0, 143)           # rows: top ornament + well 1 + gap
UNIT = (143, 223)         # rows: well + gap (pitch 80)
TAIL = (368, 466)         # rows: keyring plate + bottom ornament
TAB = (3, 39, 51, 98)     # x0, y0, x1, y1 of the tab (it overlaps the column border)

# Repaint the column border that the tab covers, from an identical stretch lower down.
fixed = ref.copy()
patch = ref.crop((X0, TAB[1] + 160, TAB[2] - 1, TAB[3] + 160))
fixed.paste(patch, (X0, TAB[1]))

head = fixed.crop((X0, HEAD[0], X1, HEAD[1]))
unit = ref.crop((X0, UNIT[0], X1, UNIT[1]))
tail = ref.crop((X0, TAIL[0], X1, TAIL[1]))
tab = ref.crop(TAB)

# Keyless plate: fill the plate's dark interior row by row from a blank column.
empty = ref.copy()
px = empty.load()
for y in range(382, 408):
    fill = px[62, y]
    for x in range(60, 121):
        px[x, y] = fill
tail_empty = empty.crop((X0, TAIL[0], X1, TAIL[1]))


def pot(n):
    p = 1
    while p < n:
        p *= 2
    return p


# Sideways dock (along the window's top). Transposing keeps the light coming from the top left and
# the keys still read as keys; only the tab's backpack needs turning back upright.
def sideways_tab(tab):
    src = tab.load()
    out = tab.transpose(Image.TRANSPOSE)
    px = out.load()

    def lum(p):
        return 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]

    # Clear the sideways backpack: blend each row across from the dark interior on either side.
    for y in range(12, 40):
        a, b = px[13, y], px[42, y]
        for x in range(14, 42):
            t = (x - 13) / (42 - 13)
            px[x, y] = tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3)) + (255,)
    # Lay the upright backpack back in, soft-edged by brightness.
    for y in range(14, 41):
        for x in range(14, 39):
            p = src[x, y]
            k = max(0.0, min(1.0, (lum(p) - 55) / 45))
            q = px[x + 2, y - 2]
            px[x + 2, y - 2] = tuple(int(q[i] * (1 - k) + p[i] * k) for i in range(3)) + (255,)
    return out


# Title-bar settings cog (cogref.png next to this script): trimmed and scaled to 64x64.
pieces = [("DockHead", head), ("DockUnit", unit), ("DockTail", tail),
          ("DockTailEmpty", tail_empty), ("DockTab", tab)]
pieces += [("DockHeadH", head.transpose(Image.TRANSPOSE)), ("DockUnitH", unit.transpose(Image.TRANSPOSE)),
           ("DockTailH", tail.transpose(Image.TRANSPOSE)),
           ("DockTailEmptyH", tail_empty.transpose(Image.TRANSPOSE)), ("DockTabH", sideways_tab(tab))]

cog_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cogref.png")
if os.path.exists(cog_path):
    cog = Image.open(cog_path).convert("RGBA")
    cog = cog.crop(cog.split()[3].point(lambda v: 255 if v > 24 else 0).getbbox())
    side = max(cog.size)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.alpha_composite(cog, ((side - cog.width) // 2, (side - cog.height) // 2))
    pieces.append(("ButtonSettings", square.resize((64, 64), Image.LANCZOS)))

# "No quest needs this" badge (noquestref.png): trimmed with a little room for its glow, 64x64.
badge_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "noquestref.png")
if os.path.exists(badge_path):
    badge = Image.open(badge_path).convert("RGBA")
    box = badge.split()[3].point(lambda v: 255 if v > 8 else 0).getbbox()
    badge = badge.crop(box)
    side = int(max(badge.size) * 1.08)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.alpha_composite(badge, ((side - badge.width) // 2, (side - badge.height) // 2))
    pieces.append(("BadgeNoQuest", square.resize((64, 64), Image.LANCZOS)))

    # The same "?" in gold, for quest items you're still collecting: brightness kept, hue gold.
    red = square.resize((64, 64), Image.LANCZOS)
    gold = Image.new("RGBA", red.size)
    src, dst = red.load(), gold.load()
    for y in range(red.height):
        for x in range(red.width):
            r, g, b, a = src[x, y]
            lum = min(255, int((0.55 * r + 0.35 * g + 0.10 * b) * 1.7))
            dst[x, y] = (min(255, lum + 40), min(255, int(lum * 0.86) + 20), int(lum * 0.12), a)
    pieces.append(("BadgeInProgress", gold))

sizes = {}
for name, img in pieces:
    canvas = Image.new("RGBA", (pot(img.width), pot(img.height)), (0, 0, 0, 0))
    canvas.alpha_composite(img, (0, 0))
    canvas.save(os.path.join(out, f"{name}.tga"))
    sizes[name] = (img.width, img.height, canvas.width, canvas.height)
    print(name, img.size, canvas.size)

with open(os.path.join(out, "..", "ArtData.lua"), "w") as f:
    f.write("-- Generated by art_src/slice_dock.py: real size and padded (power-of-two) size of each texture.\n")
    f.write("local _, ns = ...\nns.ART = {\n")
    for name, (w, h, pw, ph) in sorted(sizes.items()):
        f.write(f"\t{name} = {{ w = {w}, h = {h}, pw = {pw}, ph = {ph} }},\n")
    f.write("}\n")
