"""Draws the Modern skin's rounded icon mask (Theme.textures.iconMaskRounded);
the look is docs/mockups/APPROVED.md section 11 (mockup
docs/mockups/11-button-edge.html: the edge above the icon, the icon's
corners cut to the edge's round shape).

Writes AnotherHUD/Media/Skins/RoundedMask.tga: 64 x 64, uncompressed 32-bit
TGA, bottom-left origin, white with the shape in alpha. The mask spans a
whole action button (45 UI px, Blizzard's button size); its corners are
rounded with RADIUS UI px, between the outer (about 2.5 px) and the inner
(about 3.5 px) curve of the Rounded edge strip, so the 1 px edge drawn above
covers the cut.

Plain Python 3, no libraries. Run from the repo root:
python tools/render_masks.py
"""
import math
import os

SIZE = 64            # texels
BUTTON = 45.0        # UI px the mask spans
RADIUS = 3.0         # corner radius, UI px
SUB = 4              # sub-samples per axis


def save_tga(pixels, w, h, path):
    """pixels: rows top to bottom, each a list of (r, g, b, a) bytes."""
    header = bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                    w & 255, w >> 8, h & 255, h >> 8, 32, 8])
    out = bytearray(header)
    for row in reversed(pixels):
        for r, g, b, a in row:
            out += bytes((b, g, r, a))
    with open(path, "wb") as f:
        f.write(bytes(out))


def inside(x, y, r):
    """Whether the point (texels) lies inside the rounded square."""
    lo, hi = r, SIZE - r
    cx = min(max(x, lo), hi)
    cy = min(max(y, lo), hi)
    return math.hypot(x - cx, y - cy) <= r


def mask():
    r = RADIUS * SIZE / BUTTON
    rows = []
    for py in range(SIZE):
        row = []
        for px in range(SIZE):
            hits = 0
            for sy in range(SUB):
                for sx in range(SUB):
                    if inside(px + (sx + 0.5) / SUB, py + (sy + 0.5) / SUB, r):
                        hits += 1
            row.append((255, 255, 255, round(255 * hits / (SUB * SUB))))
        rows.append(row)
    return rows


def main():
    out = os.path.join("AnotherHUD", "Media", "Skins")
    save_tga(mask(), SIZE, SIZE, os.path.join(out, "RoundedMask.tga"))


if __name__ == "__main__":
    main()
