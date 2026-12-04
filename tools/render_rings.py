"""Draws the radial menu textures of AnotherHUD (Theme.textures.ringBand /
ringLine, Theme.ringWedge(n)); the look is docs/mockups/APPROVED.md section 8
(mockup docs/mockups/8-radial.html, look 1 "line").

Writes into AnotherHUD/Media/Rings/ (uncompressed 32-bit TGA, bottom-left
origin, all white: the game tints them):

  Band.tga       256 x 256  soft ring band: alpha 0 inside 45 % of the radius,
                            0.7 at 78 % (the ring line, Theme.rings.bandLine),
                            0 at the edge; tinted panelTint
  Line.tga       256 x 256  a thin circle outline at the edge (LINE_WIDTH
                            texels, about 1 px at the ring sizes); the ring
                            lines are a stack of these, one per shade
  Wedge<n>.tga   128 x 128  n = 1..12: a sector of 360/n degrees pointing up,
                            alpha 0.5 at the centre side fading to 0.12 at the
                            edge, a hole of 19/66 of the radius in the middle;
                            tinted goldLine and turned with SetRotation

The TGA writer is AnotherHUD's tools/render_units.py. Plain Python 3, no
libraries. Run from the repo root: python tools/render_rings.py
"""
import math
import os

SUB = 4  # sub-samples per axis for the anti-aliased edges
BAND_IN, BAND_LINE, BAND_ALPHA = 0.45, 0.78, 0.7
LINE_WIDTH = 1.5
WEDGE_HOLE = 19.0 / 66.0
WEDGE_IN, WEDGE_OUT = 0.5, 0.12


def save_tga(pixels, w, h, path):
    """pixels: rows top to bottom, each a list of (r, g, b, a) bytes.
    Uncompressed 32-bit, bottom-left origin (descriptor 0x08)."""
    header = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                    w & 255, w >> 8, h & 255, h >> 8, 32, 8])
    out = bytearray(header)
    for row in reversed(pixels):
        for r, g, b, a in row:
            out += bytes((b, g, r, a))  # TGA stores BGRA
    with open(path, "wb") as f:
        f.write(bytes(out))


def byte(v):
    return max(0, min(255, int(round(v * 255))))


def image(s, alpha_at):
    """A white s x s image; alpha_at(dx, dy) with dx right, dy up from the
    centre in texels, averaged over SUB x SUB samples per pixel."""
    c = s / 2.0
    rows = []
    for y in range(s):
        row = []
        for x in range(s):
            total = 0.0
            for j in range(SUB):
                for i in range(SUB):
                    dx = x + (i + 0.5) / SUB - c
                    dy = c - (y + (j + 0.5) / SUB)
                    total += alpha_at(dx, dy)
            row.append((255, 255, 255, byte(total / (SUB * SUB))))
        rows.append(row)
    return rows, s, s


def band():
    r = 128.0

    def alpha(dx, dy):
        t = math.hypot(dx, dy) / r
        if t <= BAND_IN or t >= 1.0:
            return 0.0
        if t <= BAND_LINE:
            return BAND_ALPHA * (t - BAND_IN) / (BAND_LINE - BAND_IN)
        return BAND_ALPHA * (1.0 - t) / (1.0 - BAND_LINE)
    return image(256, alpha)


def line():
    r = 128.0

    def alpha(dx, dy):
        d = math.hypot(dx, dy)
        return 1.0 if r - LINE_WIDTH <= d <= r else 0.0
    return image(256, alpha)


def wedge(n):
    r = 64.0
    hole = r * WEDGE_HOLE
    half = math.pi / n

    def alpha(dx, dy):
        d = math.hypot(dx, dy)
        if d < hole or d > r:
            return 0.0
        if n > 1 and abs(math.atan2(dx, dy)) > half:  # angle from the top
            return 0.0
        return WEDGE_IN + (WEDGE_OUT - WEDGE_IN) * (d - hole) / (r - hole)
    return image(128, alpha)


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "AnotherHUD", "Media", "Rings")
    os.makedirs(out, exist_ok=True)
    images = {"Band": band(), "Line": line()}
    for n in range(1, 13):
        images["Wedge%d" % n] = wedge(n)
    for name, (rows, w, h) in images.items():
        save_tga(rows, w, h, os.path.join(out, name + ".tga"))
        print("wrote %s.tga %dx%d" % (name, w, h))


if __name__ == "__main__":
    main()
