"""Make the README's section banners: docs/banner_<name>.png (1280 x 200) and docs/cf/ (840 x 131).

In the style of the classic game's own interface rather than anything bright: a dark plum-black
panel with a faint worn texture, framed in a beveled gold-brown border like the game's dialogs,
a small "BAGSY" tag, the title in the game's gold with a black shadow, a parchment-white
subtitle, and on the right a row of inventory-slot frames holding icons: the game's own where
one fits ("wow:<name>", from art_src/icons, fetched from Wowhead's icon library; World of
Warcraft icons are (c) Blizzard Entertainment), and muted vector art drawn here for the rest
(a gamepad, a mouse, arrows and so on, which the game has no icon for).

Text is Marcellus (art_src/fonts, SIL Open Font License), the closest free match for the game's
Friz Quadrata. Shapes are drawn with cairo, text with Pillow.

Run from the repository root:  python3 art_src/make_banners.py
"""
import math
import os
import random

import cairocffi as cairo
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ICON_DIR = os.path.join(ROOT, "art_src", "icons")
FONT = os.path.join(ROOT, "art_src", "fonts", "Marcellus-Regular.ttf")
OUT = os.path.join(ROOT, "docs")
W, H = 1280, 200
CF_W = 840

GOLD = (1.0, 0.82, 0.0)           # the game's title gold (#FFD100)
GOLD_DIM = (0.78, 0.62, 0.30)
FRAME_LIGHT = (0.86, 0.69, 0.36)
FRAME_DARK = (0.36, 0.25, 0.10)
PARCHMENT = (0.93, 0.89, 0.80)

# name, title, subtitle, icons (drawn right to left from the panel's right edge)
BANNERS = [
    ("bags", "Your bags", "Sections, layouts and a slide-out bag dock",
     ["wow:inv_misc_gear_01", "wow:inv_fabric_linen_01", "wow:inv_misc_bag_08"]),
    ("controller", "Made for the controller", "Every part of the bags works with a gamepad", ["move", "gamepad"]),
    ("bank", "The bank", "Move items both ways with X", ["wow:inv_misc_bag_08", "swap", "wow:inv_box_01"]),
    ("quest", "Quest items", "What your quests need, at a glance",
     ["check", "wow:inv_misc_note_01", "wow:inv_misc_questionmark"]),
    ("counters", "Ammo and reagents", "Counters, warnings and the nearest vendor",
     ["wow:inv_misc_map_01", "wow:inv_misc_rune_06", "wow:inv_ammo_arrow_02"]),
    ("onscreen", "On screen", "An inventory map, warnings and Edit Mode", ["move", "wow:inv_misc_coin_01", "grid"]),
    ("vendors", "Vendors", "Sell junk, repair and restock", ["wow:inv_misc_dust_02", "wow:inv_misc_coin_01", "tag"]),
    ("characters", "Your other characters", "Who has what, in their bags and bank",
     ["wow:race_dwarf_male", "wow:race_orc_female", "wow:race_human_male"]),
    ("install", "Install", "Two ways in", ["wow:inv_misc_bag_10", "download"]),
    ("controls", "Controls", "Controller and mouse, side by side", ["mouse", "gamepad"]),
    ("bagoptions", "Bag options", "Assign, rename, reorder and empty", ["swap", "wow:inv_feather_05", "wow:inv_misc_bag_08"]),
    ("settings", "Settings", "Every option, saved per character", ["toggle", "wow:inv_misc_gear_01"]),
    ("commands", "Commands", "Type /bagsy", ["slash"]),
    ("goodtoknow", "Good to know", "The small print, kept short", ["wow:inv_misc_candle_02"]),
    ("bug", "Reporting a problem", "Help get it fixed fast", ["wow:spell_nature_insectswarm"]),
    ("development", "Development", "Layout, art, releases and the taint rules", ["wow:inv_misc_gear_01", "wow:inv_misc_wrench_01"]),
    ("credits", "Credits", "With thanks", ["wow:spell_holy_layonhands"]),
    ("license", "License", "MIT", ["wow:inv_scroll_03"]),
]

SLOT = 104      # slot frame size
SLOT_GAP = 18


# ------------------------------------------------------------------------------------------
# Panel
# ------------------------------------------------------------------------------------------

def rounded(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def panel(ctx, seed):
    x, y, w, h, r = 6, 6, W - 12, H - 12, 14
    # Shadow under the panel.
    ctx.save()
    rounded(ctx, x + 2, y + 4, w, h, r)
    ctx.set_source_rgba(0, 0, 0, 0.45)
    ctx.fill()
    ctx.restore()
    # Plum-black body.
    rounded(ctx, x, y, w, h, r)
    g = cairo.LinearGradient(0, y, 0, y + h)
    g.add_color_stop_rgb(0, 0.15, 0.09, 0.17)
    g.add_color_stop_rgb(1, 0.06, 0.04, 0.07)
    ctx.set_source(g)
    ctx.fill_preserve()
    ctx.save()
    ctx.clip()
    # A soft lighter wash on the left, behind the text.
    rg = cairo.RadialGradient(260, 70, 10, 260, 70, 520)
    rg.add_color_stop_rgba(0, 0.32, 0.18, 0.36, 0.35)
    rg.add_color_stop_rgba(1, 0.32, 0.18, 0.36, 0.0)
    ctx.set_source(rg)
    ctx.paint()
    # Faint flourishes, like tooling on old leather.
    rnd = random.Random(seed)
    ctx.set_line_width(1.4)
    for i in range(5):
        x0 = 420 + i * 150 + rnd.uniform(-30, 30)
        y0 = rnd.uniform(40, 170)
        ctx.set_source_rgba(0.55, 0.40, 0.62, 0.07)
        ctx.move_to(x0, y0)
        ctx.curve_to(x0 + 60, y0 - 50, x0 + 120, y0 + 40, x0 + 190, y0 - 10)
        ctx.stroke()
        ctx.arc(x0 + 190, y0 - 10, 7, 0, 2 * math.pi)
        ctx.stroke()
    ctx.restore()
    # Beveled frame: dark outer line, gold, dark inner line.
    rounded(ctx, x + 1, y + 1, w - 2, h - 2, r)
    ctx.set_line_width(2.5)
    ctx.set_source_rgb(*FRAME_DARK)
    ctx.stroke()
    rounded(ctx, x + 3.5, y + 3.5, w - 7, h - 7, r - 2)
    fg = cairo.LinearGradient(0, y, 0, y + h)
    fg.add_color_stop_rgb(0, *FRAME_LIGHT)
    fg.add_color_stop_rgb(0.5, 0.62, 0.46, 0.20)
    fg.add_color_stop_rgb(1, *FRAME_LIGHT)
    ctx.set_source(fg)
    ctx.set_line_width(3)
    ctx.stroke()
    rounded(ctx, x + 6.5, y + 6.5, w - 13, h - 13, r - 4)
    ctx.set_line_width(1.2)
    ctx.set_source_rgba(0, 0, 0, 0.7)
    ctx.stroke()
    # Small gold studs in the corners.
    for cx, cy in ((x + 16, y + 16), (x + w - 16, y + 16), (x + 16, y + h - 16), (x + w - 16, y + h - 16)):
        stud(ctx, cx, cy, 4)


def stud(ctx, cx, cy, r):
    g = cairo.RadialGradient(cx - r / 3, cy - r / 3, 0.5, cx, cy, r)
    g.add_color_stop_rgb(0, 1.0, 0.92, 0.65)
    g.add_color_stop_rgb(1, 0.50, 0.36, 0.12)
    ctx.arc(cx, cy, r, 0, 2 * math.pi)
    ctx.set_source(g)
    ctx.fill()


# ------------------------------------------------------------------------------------------
# Slot frames and icons. Icons are drawn in a 100 x 100 box.
# ------------------------------------------------------------------------------------------

def slot(ctx, x, y, size, icon):
    # Frame: dark recess with a gold-brown bevel, like a bag slot.
    rounded(ctx, x - 3, y - 3, size + 6, size + 6, 8)
    ctx.set_source_rgba(0, 0, 0, 0.55)
    ctx.fill()
    rounded(ctx, x, y, size, size, 6)
    bg = cairo.LinearGradient(0, y, 0, y + size)
    bg.add_color_stop_rgb(0, 0.10, 0.08, 0.07)
    bg.add_color_stop_rgb(1, 0.03, 0.02, 0.02)
    ctx.set_source(bg)
    ctx.fill()
    # The icon, inset: the game's own (wow:<name>) or one drawn here.
    ctx.save()
    inset = 9
    if icon.startswith("wow:"):
        game_icon(ctx, icon[4:], x + inset, y + inset, size - 2 * inset)
        ctx.restore()
        bevel(ctx, x, y, size, inset)
        return
    rounded(ctx, x + inset, y + inset, size - 2 * inset, size - 2 * inset, 3)
    ctx.clip()
    ctx.translate(x + inset, y + inset)
    s = (size - 2 * inset) / 100.0
    ctx.scale(s, s)
    ICONS[icon](ctx)
    # Muted, a little dark at the edges, like the game's icons.
    vg = cairo.RadialGradient(50, 45, 20, 50, 50, 75)
    vg.add_color_stop_rgba(0, 0, 0, 0, 0)
    vg.add_color_stop_rgba(1, 0, 0, 0, 0.45)
    ctx.set_source(vg)
    ctx.paint()
    ctx.restore()
    bevel(ctx, x, y, size, inset)


def bevel(ctx, x, y, size, inset):
    rounded(ctx, x + 1.5, y + 1.5, size - 3, size - 3, 5)
    fg = cairo.LinearGradient(0, y, 0, y + size)
    fg.add_color_stop_rgb(0, *FRAME_LIGHT)
    fg.add_color_stop_rgb(1, 0.40, 0.28, 0.11)
    ctx.set_source(fg)
    ctx.set_line_width(3)
    ctx.stroke()
    rounded(ctx, x + inset - 1, y + inset - 1, size - 2 * inset + 2, size - 2 * inset + 2, 3)
    ctx.set_source_rgba(0, 0, 0, 0.85)
    ctx.set_line_width(2)
    ctx.stroke()


def game_icon(ctx, name, x, y, size):
    """One of the game's icons, scaled to fit in Pillow (sharper than cairo's filter), with the
    thin dark rim the icon files carry trimmed off, as the game does on its buttons."""
    img = Image.open(os.path.join(ICON_DIR, name + ".jpg")).convert("RGBA")
    w, h = img.size
    trim = round(w * 0.07)
    img = img.crop((trim, trim, w - trim, h - trim)).resize((round(size), round(size)), Image.LANCZOS)
    r, g, b, a = img.split()
    data = bytearray(Image.merge("RGBA", (b, g, r, a)).tobytes())
    surf = cairo.ImageSurface.create_for_data(data, cairo.FORMAT_ARGB32, img.width, img.height, img.width * 4)
    rounded(ctx, x, y, size, size, 3)
    ctx.clip()
    ctx.set_source_surface(surf, round(x), round(y))
    ctx.paint()


def fill_grad(ctx, top, bottom, y0=0, y1=100):
    g = cairo.LinearGradient(0, y0, 0, y1)
    g.add_color_stop_rgb(0, *top)
    g.add_color_stop_rgb(1, *bottom)
    ctx.set_source(g)


def outline(ctx, w=3, a=0.8):
    ctx.set_source_rgba(0.05, 0.03, 0.02, a)
    ctx.set_line_width(w)
    ctx.stroke()


def backdrop(ctx, top, bottom):
    fill_grad(ctx, top, bottom)
    ctx.paint()


def poly(ctx, pts):
    ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.close_path()


def grow(ctx, k):
    ctx.translate(50, 50)
    ctx.scale(k, k)
    ctx.translate(-50, -50)


def i_bag(ctx):
    backdrop(ctx, (0.20, 0.16, 0.12), (0.08, 0.06, 0.05))
    grow(ctx, 1.2)
    # A leather backpack.
    rounded(ctx, 22, 30, 56, 58, 14)
    fill_grad(ctx, (0.62, 0.38, 0.18), (0.35, 0.19, 0.08), 30, 88)
    ctx.fill_preserve()
    outline(ctx)
    ctx.move_to(22, 46)
    ctx.curve_to(30, 26, 70, 26, 78, 46)
    ctx.line_to(78, 58)
    ctx.curve_to(66, 64, 34, 64, 22, 58)
    ctx.close_path()
    fill_grad(ctx, (0.72, 0.46, 0.22), (0.45, 0.26, 0.11), 30, 64)
    ctx.fill_preserve()
    outline(ctx, 2.5)
    rounded(ctx, 43, 54, 14, 14, 3)
    fill_grad(ctx, (0.95, 0.80, 0.45), (0.60, 0.44, 0.15), 54, 68)
    ctx.fill_preserve()
    outline(ctx, 2)
    ctx.move_to(36, 30)
    ctx.curve_to(36, 14, 64, 14, 64, 30)
    ctx.set_source_rgb(0.30, 0.17, 0.07)
    ctx.set_line_width(5)
    ctx.stroke()


def i_cog(ctx):
    backdrop(ctx, (0.18, 0.18, 0.20), (0.06, 0.06, 0.07))
    teeth = 9
    ctx.save()
    ctx.translate(50, 50)
    for i in range(teeth):
        a = i * 2 * math.pi / teeth
        ctx.save()
        ctx.rotate(a)
        ctx.rectangle(-7, -40, 14, 16)
        ctx.restore()
    ctx.new_sub_path()
    ctx.arc(0, 0, 29, 0, 2 * math.pi)
    fill_grad(ctx, (0.85, 0.70, 0.40), (0.48, 0.34, 0.13), -40, 40)
    ctx.fill_preserve()
    outline(ctx, 2.5)
    ctx.arc(0, 0, 11, 0, 2 * math.pi)
    ctx.set_source_rgb(0.10, 0.08, 0.06)
    ctx.fill()
    ctx.restore()


def i_stack(ctx):
    backdrop(ctx, (0.16, 0.18, 0.22), (0.05, 0.06, 0.08))
    for i, (x, y) in enumerate(((20, 40), (32, 30), (44, 20))):
        rounded(ctx, x, y, 38, 38, 4)
        fill_grad(ctx, (0.55, 0.62, 0.72), (0.25, 0.30, 0.38), y, y + 38)
        ctx.fill_preserve()
        outline(ctx, 2.5)
    face = ImageText(ctx)
    face.text("x3", 74, 92, 26, GOLD, align="right")


def i_gamepad(ctx):
    backdrop(ctx, (0.16, 0.14, 0.18), (0.05, 0.04, 0.06))
    grow(ctx, 1.15)
    ctx.move_to(16, 44)
    ctx.curve_to(16, 30, 30, 28, 40, 32)
    ctx.line_to(60, 32)
    ctx.curve_to(70, 28, 84, 30, 84, 44)
    ctx.curve_to(90, 70, 82, 80, 72, 76)
    ctx.curve_to(66, 74, 62, 64, 56, 62)
    ctx.line_to(44, 62)
    ctx.curve_to(38, 64, 34, 74, 28, 76)
    ctx.curve_to(18, 80, 10, 70, 16, 44)
    ctx.close_path()
    fill_grad(ctx, (0.42, 0.40, 0.44), (0.18, 0.17, 0.20), 28, 80)
    ctx.fill_preserve()
    outline(ctx)
    ctx.set_source_rgb(0.10, 0.09, 0.10)
    ctx.rectangle(26, 43, 14, 5)
    ctx.rectangle(30.5, 38.5, 5, 14)
    ctx.fill()
    for (x, y, col) in ((68, 38, (0.85, 0.70, 0.20)), (60, 46, (0.30, 0.45, 0.75)),
                        (76, 46, (0.75, 0.25, 0.20)), (68, 54, (0.30, 0.62, 0.30))):
        ctx.arc(x, y, 4.6, 0, 2 * math.pi)
        ctx.set_source_rgb(*col)
        ctx.fill_preserve()
        outline(ctx, 1.4)


def arrowhead(ctx, x, y, angle, size):
    ctx.save()
    ctx.translate(x, y)
    ctx.rotate(angle)
    poly(ctx, [(size, 0), (-size * 0.6, -size * 0.7), (-size * 0.6, size * 0.7)])
    ctx.restore()


def i_move(ctx):
    backdrop(ctx, (0.15, 0.17, 0.15), (0.05, 0.06, 0.05))
    ctx.set_line_width(7)
    ctx.set_source_rgb(0.85, 0.72, 0.42)
    ctx.move_to(50, 30)
    ctx.line_to(50, 70)
    ctx.move_to(30, 50)
    ctx.line_to(70, 50)
    ctx.stroke()
    for x, y, a in ((50, 24, -math.pi / 2), (50, 76, math.pi / 2), (24, 50, math.pi), (76, 50, 0)):
        ctx.set_source_rgb(0.85, 0.72, 0.42)
        arrowhead(ctx, x, y, a, 11)
        ctx.fill_preserve()
        outline(ctx, 2)


def i_chest(ctx):
    backdrop(ctx, (0.18, 0.14, 0.10), (0.06, 0.05, 0.03))
    rounded(ctx, 14, 44, 72, 38, 4)
    fill_grad(ctx, (0.52, 0.32, 0.15), (0.30, 0.17, 0.07), 44, 82)
    ctx.fill_preserve()
    outline(ctx)
    ctx.move_to(14, 46)
    ctx.curve_to(14, 22, 86, 22, 86, 46)
    ctx.close_path()
    fill_grad(ctx, (0.60, 0.38, 0.18), (0.38, 0.22, 0.09), 22, 46)
    ctx.fill_preserve()
    outline(ctx)
    for x in (24, 70):
        ctx.rectangle(x, 30, 7, 52)
        fill_grad(ctx, (0.80, 0.64, 0.32), (0.45, 0.32, 0.12), 30, 82)
        ctx.fill()
    rounded(ctx, 43, 42, 14, 16, 2)
    fill_grad(ctx, (0.95, 0.80, 0.45), (0.58, 0.42, 0.14), 42, 58)
    ctx.fill_preserve()
    outline(ctx, 2)


def i_swap(ctx):
    backdrop(ctx, (0.14, 0.16, 0.20), (0.04, 0.05, 0.07))
    ctx.set_line_width(7)
    ctx.set_source_rgb(0.85, 0.72, 0.42)
    ctx.move_to(24, 38)
    ctx.line_to(68, 38)
    ctx.move_to(76, 64)
    ctx.line_to(32, 64)
    ctx.stroke()
    ctx.set_source_rgb(0.85, 0.72, 0.42)
    arrowhead(ctx, 76, 38, 0, 12)
    ctx.fill_preserve()
    outline(ctx, 2)
    ctx.set_source_rgb(0.85, 0.72, 0.42)
    arrowhead(ctx, 24, 64, math.pi, 12)
    ctx.fill_preserve()
    outline(ctx, 2)


def i_quest(ctx):
    backdrop(ctx, (0.22, 0.18, 0.10), (0.07, 0.06, 0.03))
    t = ImageText(ctx)
    t.text("?", 50, 86, 84, GOLD, align="center", stroke=4)


def i_check(ctx):
    backdrop(ctx, (0.12, 0.20, 0.12), (0.04, 0.07, 0.04))
    ctx.move_to(22, 52)
    ctx.line_to(42, 72)
    ctx.line_to(78, 30)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.set_source_rgb(0.05, 0.04, 0.03)
    ctx.set_line_width(17)
    ctx.stroke_preserve()
    ctx.set_source_rgb(0.40, 0.78, 0.32)
    ctx.set_line_width(10)
    ctx.stroke()


def i_arrow(ctx):
    backdrop(ctx, (0.16, 0.15, 0.12), (0.05, 0.05, 0.04))
    ctx.save()
    ctx.translate(50, 50)
    ctx.rotate(-math.pi / 4)
    ctx.rectangle(-36, -3, 62, 6)
    fill_grad(ctx, (0.70, 0.52, 0.30), (0.42, 0.28, 0.12), -3, 3)
    ctx.fill_preserve()
    outline(ctx, 1.6)
    poly(ctx, [(40, 0), (24, -10), (24, 10)])
    fill_grad(ctx, (0.85, 0.86, 0.88), (0.45, 0.46, 0.50), -10, 10)
    ctx.fill_preserve()
    outline(ctx, 2)
    for sgn in (-1, 1):
        poly(ctx, [(-40, 0), (-26, 0), (-34, 12 * sgn), (-46, 12 * sgn)])
        ctx.set_source_rgb(0.72, 0.22, 0.18)
        ctx.fill_preserve()
        outline(ctx, 1.6)
    ctx.restore()


def i_rune(ctx):
    backdrop(ctx, (0.16, 0.12, 0.22), (0.05, 0.04, 0.08))
    ctx.move_to(50, 14)
    ctx.curve_to(78, 18, 86, 44, 80, 66)
    ctx.curve_to(74, 86, 30, 90, 22, 68)
    ctx.curve_to(14, 44, 24, 16, 50, 14)
    ctx.close_path()
    fill_grad(ctx, (0.48, 0.46, 0.52), (0.22, 0.20, 0.26), 14, 90)
    ctx.fill_preserve()
    outline(ctx)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.move_to(50, 28)
    ctx.line_to(50, 74)
    ctx.move_to(50, 40)
    ctx.line_to(64, 30)
    ctx.move_to(50, 52)
    ctx.line_to(36, 42)
    ctx.move_to(50, 62)
    ctx.line_to(64, 72)
    ctx.set_source_rgba(0.62, 0.48, 0.95, 0.35)
    ctx.set_line_width(11)
    ctx.stroke_preserve()
    ctx.set_source_rgb(0.78, 0.68, 1.0)
    ctx.set_line_width(4.5)
    ctx.stroke()


def i_pin(ctx):
    backdrop(ctx, (0.18, 0.16, 0.12), (0.06, 0.05, 0.04))
    # A bit of map behind the pin.
    ctx.set_source_rgba(0.75, 0.66, 0.46, 0.25)
    ctx.move_to(10, 70)
    ctx.curve_to(30, 60, 50, 80, 90, 66)
    ctx.set_line_width(2)
    ctx.stroke()
    ctx.move_to(50, 88)
    ctx.curve_to(30, 60, 26, 52, 26, 40)
    ctx.arc(50, 40, 24, math.pi, 0)
    ctx.curve_to(74, 52, 70, 60, 50, 88)
    ctx.close_path()
    fill_grad(ctx, (0.80, 0.28, 0.22), (0.45, 0.12, 0.10), 16, 88)
    ctx.fill_preserve()
    outline(ctx)
    ctx.arc(50, 40, 9, 0, 2 * math.pi)
    ctx.set_source_rgb(0.95, 0.90, 0.80)
    ctx.fill()


def i_grid(ctx):
    backdrop(ctx, (0.12, 0.10, 0.14), (0.04, 0.03, 0.05))
    cols = [(0.95, 0.93, 0.88), (0.95, 0.93, 0.88), (0.25, 0.75, 0.25), (0.45, 0.42, 0.40),
            (0.95, 0.93, 0.88), (0.30, 0.50, 0.85), (0.95, 0.93, 0.88), (0.45, 0.42, 0.40),
            (0.62, 0.35, 0.85), (0.95, 0.93, 0.88), (0.45, 0.42, 0.40), (0.45, 0.42, 0.40),
            (0.95, 0.93, 0.88), (0.25, 0.75, 0.25), (0.45, 0.42, 0.40), (0.45, 0.42, 0.40)]
    for i, col in enumerate(cols):
        cx, cy = 20 + (i % 4) * 20, 20 + (i // 4) * 20
        empty = col[0] == 0.45
        ctx.arc(cx + 1, cy + 1.5, 7.5, 0, 2 * math.pi)
        ctx.set_source_rgba(0, 0, 0, 0.6)
        ctx.fill()
        g = cairo.RadialGradient(cx - 2.5, cy - 3, 0.5, cx, cy, 8)
        k = 0.55 if empty else 1.0
        g.add_color_stop_rgb(0, min(1, col[0] * k + 0.25), min(1, col[1] * k + 0.25), min(1, col[2] * k + 0.25))
        g.add_color_stop_rgb(1, col[0] * k * 0.55, col[1] * k * 0.55, col[2] * k * 0.55)
        ctx.arc(cx, cy, 7, 0, 2 * math.pi)
        ctx.set_source(g)
        ctx.fill()


def coin(ctx, x, y, w):
    ctx.save()
    ctx.translate(x, y)
    ctx.scale(1, 0.42)
    ctx.arc(0, 8, w, 0, 2 * math.pi)
    ctx.set_source_rgb(0.42, 0.30, 0.08)
    ctx.fill()
    ctx.arc(0, 0, w, 0, 2 * math.pi)
    fill_grad(ctx, (1.0, 0.86, 0.45), (0.70, 0.52, 0.15), -w, w)
    ctx.fill_preserve()
    ctx.restore()
    outline(ctx, 1.6)


def i_coins(ctx):
    backdrop(ctx, (0.18, 0.15, 0.08), (0.06, 0.05, 0.02))
    for i in range(5):
        coin(ctx, 40, 78 - i * 9, 22)
    for i in range(3):
        coin(ctx, 68, 80 - i * 9, 18)


def i_tag(ctx):
    backdrop(ctx, (0.18, 0.15, 0.12), (0.06, 0.05, 0.04))
    ctx.save()
    ctx.translate(50, 52)
    ctx.rotate(-math.pi / 6)
    poly(ctx, [(-30, -16), (18, -16), (36, 0), (18, 16), (-30, 16)])
    fill_grad(ctx, (0.88, 0.80, 0.62), (0.62, 0.52, 0.34), -16, 16)
    ctx.fill_preserve()
    outline(ctx)
    ctx.arc(18, 0, 4.5, 0, 2 * math.pi)
    ctx.set_source_rgb(0.15, 0.10, 0.06)
    ctx.fill()
    ctx.restore()
    coin(ctx, 34, 76, 11)


def i_people(ctx):
    backdrop(ctx, (0.14, 0.13, 0.18), (0.05, 0.04, 0.06))
    for (cx, col, s) in ((64, (0.45, 0.40, 0.62), 0.85), (40, (0.80, 0.64, 0.32), 1.0)):
        ctx.save()
        ctx.translate(cx, 54)
        ctx.scale(s, s)
        ctx.arc(0, -14, 13, 0, 2 * math.pi)
        fill_grad(ctx, tuple(min(1, c + 0.15) for c in col), tuple(c * 0.6 for c in col), -27, -1)
        ctx.fill_preserve()
        outline(ctx, 2.5)
        ctx.move_to(-24, 36)
        ctx.curve_to(-24, 8, 24, 8, 24, 36)
        ctx.close_path()
        fill_grad(ctx, tuple(min(1, c + 0.10) for c in col), tuple(c * 0.55 for c in col), 6, 36)
        ctx.fill_preserve()
        outline(ctx, 2.5)
        ctx.restore()


def i_download(ctx):
    backdrop(ctx, (0.14, 0.18, 0.14), (0.04, 0.06, 0.04))
    ctx.set_line_width(9)
    ctx.set_source_rgb(0.85, 0.72, 0.42)
    ctx.move_to(50, 16)
    ctx.line_to(50, 56)
    ctx.stroke()
    ctx.set_source_rgb(0.85, 0.72, 0.42)
    arrowhead(ctx, 50, 64, math.pi / 2, 17)
    ctx.fill_preserve()
    outline(ctx, 2)
    ctx.move_to(18, 66)
    ctx.line_to(18, 82)
    ctx.line_to(82, 82)
    ctx.line_to(82, 66)
    ctx.set_line_width(7)
    ctx.set_source_rgb(0.60, 0.48, 0.30)
    ctx.stroke()


def i_mouse(ctx):
    backdrop(ctx, (0.16, 0.16, 0.18), (0.05, 0.05, 0.06))
    rounded(ctx, 30, 18, 40, 64, 20)
    fill_grad(ctx, (0.62, 0.60, 0.62), (0.28, 0.27, 0.30), 18, 82)
    ctx.fill_preserve()
    outline(ctx)
    ctx.move_to(50, 18)
    ctx.line_to(50, 44)
    ctx.move_to(30, 44)
    ctx.line_to(70, 44)
    ctx.set_source_rgba(0.05, 0.04, 0.04, 0.8)
    ctx.set_line_width(2.5)
    ctx.stroke()
    rounded(ctx, 47, 24, 6, 12, 3)
    ctx.set_source_rgb(0.85, 0.72, 0.42)
    ctx.fill()


def i_quill(ctx):
    backdrop(ctx, (0.17, 0.15, 0.13), (0.06, 0.05, 0.04))
    ctx.move_to(78, 16)
    ctx.curve_to(52, 22, 34, 46, 28, 74)
    ctx.curve_to(46, 60, 70, 44, 78, 16)
    ctx.close_path()
    fill_grad(ctx, (0.92, 0.90, 0.85), (0.60, 0.56, 0.50), 16, 74)
    ctx.fill_preserve()
    outline(ctx, 2.5)
    ctx.move_to(28, 74)
    ctx.line_to(20, 86)
    ctx.set_source_rgb(0.10, 0.08, 0.06)
    ctx.set_line_width(3)
    ctx.stroke()
    ctx.arc(20, 86, 5, 0, 2 * math.pi)
    ctx.set_source_rgb(0.12, 0.10, 0.18)
    ctx.fill()


def i_toggle(ctx):
    backdrop(ctx, (0.15, 0.13, 0.17), (0.05, 0.04, 0.06))
    for y, on in ((34, True), (66, False)):
        rounded(ctx, 18, y - 11, 64, 22, 11)
        fill_grad(ctx, (0.80, 0.64, 0.30) if on else (0.30, 0.28, 0.30), (0.48, 0.36, 0.12) if on else (0.14, 0.13, 0.15),
                  y - 11, y + 11)
        ctx.fill_preserve()
        outline(ctx, 2.5)
        x = 70 if on else 30
        ctx.arc(x, y, 8.5, 0, 2 * math.pi)
        fill_grad(ctx, (0.95, 0.92, 0.86), (0.62, 0.58, 0.52), y - 9, y + 9)
        ctx.fill_preserve()
        outline(ctx, 2)


def i_slash(ctx):
    backdrop(ctx, (0.13, 0.15, 0.18), (0.04, 0.05, 0.06))
    rounded(ctx, 14, 20, 72, 50, 10)
    ctx.move_to(30, 70)
    ctx.line_to(26, 86)
    ctx.line_to(46, 70)
    fill_grad(ctx, (0.86, 0.82, 0.72), (0.58, 0.54, 0.44), 20, 86)
    ctx.fill_preserve()
    outline(ctx)
    t = ImageText(ctx)
    t.text("/bagsy", 50, 56, 22, (0.20, 0.13, 0.06), align="center", stroke=0)


def i_candle(ctx):
    backdrop(ctx, (0.16, 0.13, 0.10), (0.05, 0.04, 0.03))
    g = cairo.RadialGradient(50, 26, 2, 50, 30, 36)
    g.add_color_stop_rgba(0, 1.0, 0.85, 0.45, 0.55)
    g.add_color_stop_rgba(1, 1.0, 0.85, 0.45, 0.0)
    ctx.set_source(g)
    ctx.paint()
    rounded(ctx, 38, 40, 24, 44, 3)
    fill_grad(ctx, (0.92, 0.88, 0.76), (0.62, 0.58, 0.48), 40, 84)
    ctx.fill_preserve()
    outline(ctx, 2.5)
    ctx.move_to(50, 16)
    ctx.curve_to(60, 28, 58, 38, 50, 40)
    ctx.curve_to(42, 38, 40, 28, 50, 16)
    fill_grad(ctx, (1.0, 0.92, 0.55), (0.95, 0.50, 0.15), 16, 40)
    ctx.fill()
    rounded(ctx, 28, 82, 44, 8, 3)
    fill_grad(ctx, (0.80, 0.64, 0.32), (0.45, 0.32, 0.12), 82, 90)
    ctx.fill_preserve()
    outline(ctx, 2)


def i_bug(ctx):
    backdrop(ctx, (0.15, 0.17, 0.13), (0.05, 0.06, 0.04))
    ctx.set_line_width(3)
    ctx.set_source_rgb(0.10, 0.08, 0.06)
    for sgn in (-1, 1):
        for y, dy in ((44, -8), (56, 0), (68, 8)):
            ctx.move_to(50 + 14 * sgn, y)
            ctx.line_to(50 + 30 * sgn, y + dy)
        ctx.move_to(50 + 5 * sgn, 26)
        ctx.line_to(50 + 14 * sgn, 14)
    ctx.stroke()
    ctx.save()
    ctx.translate(50, 58)
    ctx.scale(1, 1.25)
    ctx.arc(0, 0, 20, 0, 2 * math.pi)
    ctx.restore()
    fill_grad(ctx, (0.62, 0.22, 0.18), (0.32, 0.08, 0.06), 34, 84)
    ctx.fill_preserve()
    outline(ctx)
    ctx.arc(50, 30, 10, 0, 2 * math.pi)
    ctx.set_source_rgb(0.14, 0.11, 0.09)
    ctx.fill_preserve()
    outline(ctx, 2)
    ctx.move_to(50, 38)
    ctx.line_to(50, 82)
    ctx.set_source_rgba(0, 0, 0, 0.7)
    ctx.set_line_width(2)
    ctx.stroke()


def i_wrench(ctx):
    backdrop(ctx, (0.16, 0.16, 0.18), (0.05, 0.05, 0.06))
    ctx.save()
    ctx.translate(50, 50)
    ctx.rotate(math.pi / 4)
    rounded(ctx, -6, -14, 12, 50, 5)
    fill_grad(ctx, (0.78, 0.78, 0.80), (0.40, 0.40, 0.44), -14, 36)
    ctx.fill_preserve()
    outline(ctx, 2.5)
    ctx.arc(0, -24, 16, 0, 2 * math.pi)
    fill_grad(ctx, (0.82, 0.82, 0.84), (0.44, 0.44, 0.48), -40, -8)
    ctx.fill_preserve()
    outline(ctx, 2.5)
    ctx.rectangle(-6, -44, 12, 22)
    ctx.set_source_rgb(0.08, 0.08, 0.09)
    ctx.fill()
    ctx.restore()


def i_heart(ctx):
    backdrop(ctx, (0.20, 0.10, 0.12), (0.07, 0.03, 0.04))
    ctx.move_to(50, 84)
    ctx.curve_to(14, 60, 12, 30, 32, 24)
    ctx.curve_to(42, 21, 48, 28, 50, 34)
    ctx.curve_to(52, 28, 58, 21, 68, 24)
    ctx.curve_to(88, 30, 86, 60, 50, 84)
    ctx.close_path()
    fill_grad(ctx, (0.82, 0.30, 0.28), (0.45, 0.10, 0.10), 20, 84)
    ctx.fill_preserve()
    outline(ctx)


def i_scroll(ctx):
    backdrop(ctx, (0.17, 0.15, 0.12), (0.06, 0.05, 0.04))
    rounded(ctx, 24, 20, 52, 62, 4)
    fill_grad(ctx, (0.90, 0.84, 0.68), (0.66, 0.58, 0.42), 20, 82)
    ctx.fill_preserve()
    outline(ctx)
    for y in (20, 82):
        rounded(ctx, 18, y - 6, 64, 12, 6)
        fill_grad(ctx, (0.80, 0.70, 0.50), (0.50, 0.40, 0.24), y - 6, y + 6)
        ctx.fill_preserve()
        outline(ctx, 2.5)
    ctx.set_source_rgba(0.30, 0.22, 0.12, 0.7)
    ctx.set_line_width(2.5)
    for y in (36, 46, 56, 66):
        ctx.move_to(32, y)
        ctx.line_to(68 if y != 66 else 54, y)
    ctx.stroke()


ICONS = {
    "bag": i_bag, "cog": i_cog, "stack": i_stack, "gamepad": i_gamepad, "move": i_move,
    "chest": i_chest, "swap": i_swap, "quest": i_quest, "check": i_check, "arrow": i_arrow,
    "rune": i_rune, "pin": i_pin, "grid": i_grid, "coins": i_coins, "tag": i_tag,
    "people": i_people, "download": i_download, "mouse": i_mouse, "quill": i_quill,
    "toggle": i_toggle, "slash": i_slash, "candle": i_candle, "bug": i_bug, "wrench": i_wrench,
    "heart": i_heart, "scroll": i_scroll,
}


# ------------------------------------------------------------------------------------------
# Text. Cairo draws the shapes; text goes through Pillow (FreeType) for the real font. Text
# inside an icon is queued in icon units and drawn afterwards at the icon's place.
# ------------------------------------------------------------------------------------------

PENDING = []


class ImageText:
    """Queues text drawn inside an icon, in the icon's 100 x 100 units."""

    def __init__(self, ctx):
        self.ctx = ctx

    def text(self, s, x, y, size, color, align="left", stroke=3):
        ux, uy = self.ctx.user_to_device(x, y)
        scale = self.ctx.user_to_device_distance(1, 0)[0]
        PENDING.append((s, ux, uy, size * scale, color, align, stroke * scale))


def font(size):
    return ImageFont.truetype(FONT, int(round(size)))


def draw_text(img, s, x, y, size, color, align="left", stroke=3, shadow=True, baseline=True):
    """Text with its baseline at y (or its top, when baseline is False)."""
    f = font(size)
    rgb = tuple(int(c * 255) for c in color)
    w = f.getlength(s)
    if align == "center":
        x -= w / 2
    elif align == "right":
        x -= w
    anchor = "ls" if baseline else "lt"
    if shadow:
        sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(sh)
        d.text((x + 2, y + 3), s, font=f, fill=(0, 0, 0, 230), anchor=anchor,
               stroke_width=int(stroke), stroke_fill=(0, 0, 0, 230))
        sh = sh.filter(ImageFilter.GaussianBlur(2))
        img.alpha_composite(sh)
    d = ImageDraw.Draw(img)
    d.text((x, y), s, font=f, fill=rgb + (255,), anchor=anchor,
           stroke_width=int(stroke), stroke_fill=(8, 5, 3, 255))
    return w


# ------------------------------------------------------------------------------------------

def render(name, title, subtitle, icons):
    PENDING.clear()
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    ctx = cairo.Context(surface)
    panel(ctx, sum(map(ord, name)))
    # The slots, right to left.
    x = W - 40 - SLOT
    y = (H - SLOT) / 2
    for icon in icons:
        slot(ctx, x, y, SLOT, icon)
        x -= SLOT + SLOT_GAP
    # Tag: a small gold diamond and BAGSY.
    ctx.save()
    ctx.translate(46, 40)
    ctx.rotate(math.pi / 4)
    ctx.rectangle(-5, -5, 10, 10)
    ctx.restore()
    fill_grad(ctx, (1.0, 0.90, 0.55), (0.62, 0.45, 0.14), 33, 47)
    ctx.fill_preserve()
    outline(ctx, 1.5)
    # Cairo surface (premultiplied BGRA) to Pillow.
    surface.flush()
    buf = surface.get_data()
    img = Image.frombuffer("RGBA", (W, H), bytes(buf), "raw", "BGRa", 0, 1)
    img = img.copy()
    draw_text(img, "B A G S Y", 60, 47, 17, GOLD_DIM, stroke=1, shadow=False)
    draw_text(img, title, 38, 112, 58, GOLD, stroke=3)
    draw_text(img, subtitle, 40, 156, 25, PARCHMENT, stroke=2)
    for s, ux, uy, size, color, align, stroke in PENDING:
        draw_text(img, s, ux, uy, size, color, align=align, stroke=stroke, shadow=False)
    return img


def main():
    os.makedirs(os.path.join(OUT, "cf"), exist_ok=True)
    only = os.environ.get("ONLY")
    for name, title, subtitle, icons in BANNERS:
        if only and name not in only.split(","):
            continue
        img = render(name, title, subtitle, icons)
        img.save(os.path.join(OUT, "banner_%s.png" % name))
        small = img.resize((CF_W, round(H * CF_W / W)), Image.LANCZOS)
        small.save(os.path.join(OUT, "cf", "banner_%s.png" % name))


if __name__ == "__main__":
    main()
