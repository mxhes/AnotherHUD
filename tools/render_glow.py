"""Draws the proc glow of AnotherHUD (Theme.textures.halo); the look is
docs/mockups/APPROVED.md section 9 (mockup docs/mockups/9-glow.html, choice 1
"gold pulse, drawn smooth").

Writes AnotherHUD/Media/Glow/Halo.tga: 128 x 128, uncompressed 32-bit TGA,
bottom-left origin, all white (the game tints it goldLine). The image is the
glow around a box, at 2 texels per UI pixel, cut into nine parts in the game
(Skin/Glow.lua): corners of MARGIN texels stay as drawn, the edges stretch
along the button, the middle stays empty.

Geometry in UI pixels from the outer edge of the glow frame (the frame is the
button plus 15 px on every side, Theme.button.glow out + outer):
  - the line: 2 px at 10..12 px, its corners rounded (LINE_RADIUS);
  - the outer glow: outside the line, 75 % falling off softly to 0 at the
    frame edge;
  - the inner glow: inside the line, 60 % falling off to 0 by 10 px in.

Plain Python 3, no libraries. Run from the repo root:
python tools/render_glow.py
"""
import math
import os

SIZE = 128          # texels
SCALE = 2.0         # texels per UI pixel
MARGIN = 48         # texels kept as corners (24 UI px), Theme.button.glow.slice
SUB = 4             # sub-samples per axis

LINE_AT = 11.0      # UI px from the frame edge to the line's middle
LINE_HALF = 1.0     # half the 2 px line
LINE_RADIUS = 8.0   # corner radius of the line's middle, UI px
OUTER_ALPHA, OUTER_SIGMA, OUTER_SPREAD = 0.75, 4.0, 1.5
INNER_ALPHA, INNER_SIGMA, INNER_SPREAD = 0.6, 3.5, 1.0
FRAME_EDGE = LINE_AT  # distance from the line's middle to the frame edge
INNER_END = 10.0      # the inner glow is gone this far inside the line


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


def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def soft(d, spread, sigma):
    """A blurred edge: 1 up to `spread` px away, then a Gaussian falloff."""
    return 0.5 * math.erfc((d - spread) / (sigma * math.sqrt(2.0)))


def distance(px, py):
    """Signed distance (UI px, > 0 outside) from the line's middle, a rounded
    box inset LINE_AT from the frame edge. (px, py) in UI px from the
    image's top left; the image stands for a frame SIZE / SCALE px wide."""
    w = SIZE / SCALE
    half = w / 2.0 - LINE_AT
    qx = abs(px - w / 2.0) - (half - LINE_RADIUS)
    qy = abs(py - w / 2.0) - (half - LINE_RADIUS)
    outside = math.hypot(max(qx, 0.0), max(qy, 0.0))
    inside = min(max(qx, qy), 0.0)
    return outside + inside - LINE_RADIUS


def alpha_at(px, py):
    d = distance(px, py)
    line = max(0.0, min(1.0, LINE_HALF + 0.5 - abs(d)))
    if d > 0:
        glow = OUTER_ALPHA * soft(d - LINE_HALF, OUTER_SPREAD, OUTER_SIGMA)
        glow *= 1.0 - smoothstep(FRAME_EDGE - 4.0, FRAME_EDGE, d)
    else:
        glow = INNER_ALPHA * soft(-d - LINE_HALF, INNER_SPREAD, INNER_SIGMA)
        glow *= 1.0 - smoothstep(INNER_END - 4.0, INNER_END, -d)
    return 1.0 - (1.0 - line) * (1.0 - glow)


def halo():
    rows = []
    for y in range(SIZE):
        row = []
        for x in range(SIZE):
            total = 0.0
            for j in range(SUB):
                for i in range(SUB):
                    px = (x + (i + 0.5) / SUB) / SCALE
                    py = (y + (j + 0.5) / SUB) / SCALE
                    total += alpha_at(px, py)
            a = max(0, min(255, int(round(total / (SUB * SUB) * 255))))
            row.append((255, 255, 255, a))
        rows.append(row)
    return rows


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "AnotherHUD", "Media", "Glow")
    os.makedirs(out, exist_ok=True)
    save_tga(halo(), SIZE, SIZE, os.path.join(out, "Halo.tga"))
    print("wrote Halo.tga %dx%d" % (SIZE, SIZE))


if __name__ == "__main__":
    main()
