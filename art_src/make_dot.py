"""Make the inventory map's bubble dots: Media/Dot.tga and Media/DotShine.tga.

Dot.tga: a shaded sphere, 64 x 64 RGBA. Grey levels light it from the upper left (bright there,
darker toward the lower right edge), so tinting it with SetVertexColor gives a coloured bubble.
The alpha channel holds the disc, its edge anti-aliased (16 x 16 samples per pixel), with a
2-pixel clear margin so the smaller mip levels don't bleed into the edge.

DotShine.tga: the bubble's highlight, drawn on top untinted: a soft white oval near the upper
left, so the shine stays white whatever colour the dot is.

Run from the repository root:  python3 art_src/make_dot.py
"""
import math
import os

from PIL import Image

SIZE = 64
RADIUS = SIZE / 2 - 2
SAMPLES = 16
LIGHT = (-0.38, -0.42)   # where the light hits, as a share of the radius from the centre
DARKEST = 0.52           # the grey at the far (lower right) edge
SHINE_CENTRE = (-0.36, -0.42)
SHINE_SIZE = (0.34, 0.24)  # the highlight oval's half width and height, as a share of the radius
SHINE_ALPHA = 0.85


def coverage(px, py):
    cx = cy = SIZE / 2
    inside = 0
    for sy in range(SAMPLES):
        for sx in range(SAMPLES):
            x = px + (sx + 0.5) / SAMPLES - cx
            y = py + (sy + 0.5) / SAMPLES - cy
            if x * x + y * y <= RADIUS * RADIUS:
                inside += 1
    return inside / (SAMPLES * SAMPLES)


def centre(px, py):
    """The pixel's centre, as a share of the radius from the disc's centre."""
    return (px + 0.5 - SIZE / 2) / RADIUS, (py + 0.5 - SIZE / 2) / RADIUS


def shade(px, py):
    x, y = centre(px, py)
    # Distance from the lit spot, 0 there to about 1.4 at the far edge.
    d = math.hypot(x - LIGHT[0], y - LIGHT[1]) / 1.42
    d = min(1.0, d)
    lum = 1.0 - (1.0 - DARKEST) * (d ** 1.6)
    # A little darker right at the rim, so the edge reads as round.
    r = math.hypot(x, y)
    if r > 0.82:
        lum *= 1.0 - 0.18 * min(1.0, (r - 0.82) / 0.18)
    return lum


def shine(px, py):
    x, y = centre(px, py)
    dx = (x - SHINE_CENTRE[0]) / SHINE_SIZE[0]
    dy = (y - SHINE_CENTRE[1]) / SHINE_SIZE[1]
    d = math.hypot(dx, dy)
    if d >= 1:
        return 0.0
    return SHINE_ALPHA * (1 - d * d) ** 1.5


def main():
    media = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media"))
    dot = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    glint = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    dp, gp = dot.load(), glint.load()
    for y in range(SIZE):
        for x in range(SIZE):
            cov = coverage(x, y)
            g = round(255 * shade(x, y))
            dp[x, y] = (g, g, g, round(255 * cov))
            gp[x, y] = (255, 255, 255, round(255 * shine(x, y) * cov))
    dot.save(os.path.join(media, "Dot.tga"))
    glint.save(os.path.join(media, "DotShine.tga"))


if __name__ == "__main__":
    main()
