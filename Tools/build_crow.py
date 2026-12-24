"""Author the crow that crosses the opening sky, pixel by pixel.

The bird is built from authored spans, one row at a time, the way a pixel artist
blocks a silhouette animal: a wedge tail, a body, a round head set forward, a
long pointed beak that can open, and a wing whose shape is authored separately
for each flap position instead of being squashed out of one drawing.

Why not an asset pack: the flying raven packs on OpenGameArt are drawn front-on
or as super-deformed blobs, and the side-view birds there are walk cycles, so
none of them read as a crow crossing a dusk sky. This bird is authored to match
the rest of the game's palette and side profile.

Rules it follows, same as the rest of the game:
  - one dusk palette, flat fills, no gradients or blur
  - it flies against night sky, so it stays dark with a dusk rim on its upper
    edges and one warm pixel for the eye
  - the beak opens by two pixels, enough to read at menu distance
  - wings are real separate frames, not a static image

Output: Assets/sprites/props/crow-fly.png  (6 frames, 40x24 each)
"""
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "sprites", "props", "crow-fly.png")

W, H = 40, 24

INK = (7, 5, 12, 255)
BODY_D = (34, 26, 46, 255)
BODY = (52, 42, 68, 255)
BODY_L = (74, 60, 92, 255)
WING_D = (28, 22, 38, 255)
WING = (44, 34, 58, 255)
RIM = (132, 88, 116, 255)
RIM_HOT = (178, 124, 134, 255)
BEAK_D = (48, 38, 50, 255)
BEAK = (88, 72, 82, 255)
BEAK_L = (142, 114, 114, 255)
EYE = (240, 186, 92, 255)

# --- authored anatomy: (y, x0, x1) inclusive -----------------------------
TAIL = [
    (12, 8, 12),
    (13, 5, 13),
    (14, 3, 14),
    (15, 3, 14),
    (16, 5, 13),
    (17, 8, 12),
]
BODY_SPANS = [
    (13, 14, 26),
    (14, 12, 30),
    (15, 11, 32),
    (16, 12, 31),
    (17, 15, 28),
    (18, 18, 25),
]
HEAD_SPANS = [
    (10, 30, 33),
    (11, 29, 34),
    (12, 28, 35),
    (13, 28, 35),
    (14, 28, 35),
    (15, 29, 34),
    (16, 30, 33),
]
# the beak is a wedge: three rows at the base tapering to one at the point
BEAK_SPANS_CLOSED = [(13, 35, 37), (14, 35, 39), (15, 35, 37)]
BEAK_SPANS_OPEN = [
    (12, 35, 37),  # upper mandible, lifted
    (13, 35, 37),
    (15, 35, 37),  # lower mandible, dropped, with the mouth open between them
]

# wing positions, authored separately: a broad blade over the back (glide),
# raised (up) and pushed down (down). The trailing edge is notched per row.
WING_GLIDE = [
    (6, 24, 31),
    (7, 20, 31),
    (8, 16, 30),
    (9, 13, 28),
    (10, 12, 26),
    (11, 13, 24),
    (12, 16, 22),
]
WING_UP = [
    (2, 15, 18),
    (3, 15, 19),
    (4, 16, 20),
    (5, 16, 21),
    (6, 17, 22),
    (7, 18, 23),
    (8, 19, 24),
    (9, 20, 25),
    (10, 21, 26),
    (11, 22, 27),
    (12, 24, 28),
    (13, 25, 29),
]
WING_DOWN = [
    (14, 12, 20),
    (15, 11, 21),
    (16, 10, 22),
    (17, 10, 22),
    (18, 11, 21),
    (19, 12, 20),
    (20, 14, 18),
]
NOTCHES = {
    "glide": [(8, 17), (9, 15), (10, 13), (11, 14)],
    "up": [(4, 16), (6, 17), (8, 19), (10, 21), (11, 23)],
    "down": [(16, 11), (17, 11), (18, 12), (19, 13)],
}

# frame order: 0 glide, 1 wing up, 2 wing down, 3 wing up + squawk,
#              4 wing down + squawk, 5 glide + squawk
FRAMES = [
    ("glide", False),
    ("up", False),
    ("down", False),
    ("up", True),
    ("down", True),
    ("glide", True),
]


def paint(px, spans, color, top=None, bottom=None):
    for i, (y, x0, x1) in enumerate(spans):
        for x in range(x0, x1 + 1):
            c = color
            if top is not None and i == 0:
                c = top
            if bottom is not None and i == len(spans) - 1:
                c = bottom
            if 0 <= x < W and 0 <= y < H:
                px[x, y] = c


def draw_frame(mode, beak_open):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()

    paint(px, TAIL, BODY_D, top=BODY)
    paint(px, BODY_SPANS, BODY, top=BODY_L, bottom=BODY_D)
    paint(px, HEAD_SPANS, BODY, top=BODY_L, bottom=BODY_D)
    paint(px, BEAK_SPANS_OPEN if beak_open else BEAK_SPANS_CLOSED, BEAK, top=BEAK_L)
    if not beak_open:
        px[36, 14] = BEAK_L

    # wing, over the back
    wing = {"glide": WING_GLIDE, "up": WING_UP, "down": WING_DOWN}[mode]
    paint(px, wing, WING if mode != "down" else WING_D, top=BODY)
    for (x, y) in NOTCHES[mode]:
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = (0, 0, 0, 0)

    # eye, set into the head
    px[32, 12] = EYE

    # ink outline around the whole silhouette
    filled = {(x, y) for y in range(H) for x in range(W) if px[x, y][3] > 0}
    for (x, y) in filled:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in filled:
                px[nx, ny] = INK

    # dusk rim: the highest pixel of each column catches the last of the sky,
    # which is the only thing that separates the bird from the dark
    for x in range(W):
        for y in range(H):
            if px[x, y][3] > 0:
                if y > 0 and px[x, y - 1][3] == 0:
                    c = px[x, y]
                    if c in (BODY, BODY_L, WING):
                        px[x, y] = RIM_HOT if (x * 5 + y * 3) % 7 == 0 else RIM
                break
    return img


def main():
    sheet = Image.new("RGBA", (W * len(FRAMES), H), (0, 0, 0, 0))
    for i, (mode, beak_open) in enumerate(FRAMES):
        sheet.paste(draw_frame(mode, beak_open), (i * W, 0))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    print("wrote", OUT, sheet.size)


if __name__ == "__main__":
    main()
