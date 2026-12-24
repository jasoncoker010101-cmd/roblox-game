"""Author the menu lighthouse sprite, pixel by pixel.

This is project-authored pixel art, not a crop or a stack of tiles: the earlier
version composited ansimuz wall and roof tiles into a rectangle, which read as a
blocky pillar once the scene was on screen. Every pixel here is placed
deliberately so the tower has a batter (it widens toward the base), a gallery
with a railing, mullioned glass around the lamp, a stepped roof, and a rock it
stands on.

Art rules it follows, same as the rest of the game:
  - one dusk palette, no gradients pretending to be pixel art
  - light comes from the lantern itself, so stone near the lamp is warmed
  - the silhouette has to read at menu distance, so shape beats detail

Output: Assets/sprites/props/lighthouse.png
The engine also reads the size of this file from Assets/manifest.json, so
changing the canvas here is enough - no layout number should need editing.
"""
import math
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "sprites", "props", "lighthouse.png")

W, H = 26, 74

# --- palette ---------------------------------------------------------------
# Stone is a cold violet slate; anything near the lamp picks up its amber, which
# is what sells the tower as lit rather than painted.
INK = (10, 7, 16, 255)
STONE_D = (26, 20, 38, 255)
STONE = (44, 34, 58, 255)
STONE_L = (64, 50, 80, 255)
STONE_W = (104, 70, 78, 255)
ROCK_D = (20, 15, 28, 255)
ROCK = (32, 25, 44, 255)
ROOF = (48, 27, 44, 255)
ROOF_L = (72, 42, 60, 255)
RAIL = (36, 27, 52, 255)
GLASS_D = (150, 84, 50, 255)
GLASS = (238, 156, 74, 255)
GLASS_HOT = (255, 242, 206, 255)

img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = img.load()


def put(x, y, c):
    if 0 <= x < W and 0 <= y < H:
        px[x, y] = c


def row(y, x0, x1, c):
    for x in range(x0, x1 + 1):
        put(x, y, c)


def col(x, y0, y1, c):
    for y in range(y0, y1 + 1):
        put(x, y, c)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


# --- the rock it stands on -------------------------------------------------
# A mound rather than a plinth: stepped outward as it descends, then squared off
# where it meets the ridge, so it reads as ground and not as a base plate.
ROCK_ROWS = [
    (65, 4, 21), (66, 3, 22), (67, 2, 23), (68, 2, 23),
    (69, 1, 24), (70, 1, 24), (71, 0, 25), (72, 0, 25),
    (73, 2, 23),
]
for y, x0, x1 in ROCK_ROWS:
    row(y, x0, x1, ROCK)
    put(x0, y, ROCK_D)
    put(x1, y, ROCK_D)

# broken stone texture, deliberately irregular so the mound is not a flat shape
for x, y in [(4, 70), (6, 71), (9, 72), (14, 71), (17, 70), (20, 71),
             (11, 69), (7, 68), (18, 68), (3, 69), (22, 69), (13, 73)]:
    put(x, y, ROCK_D)
for x, y in [(5, 71), (15, 72), (19, 69), (9, 68)]:
    put(x, y, STONE_D)

# --- the tower -------------------------------------------------------------
TOWER_TOP, TOWER_BOT = 22, 66
# batter: the shaft widens toward the base with a square-root curve, so the
# taper is strongest low down the way a real tower is, not a straight cone
for y in range(TOWER_TOP, TOWER_BOT + 1):
    frac = (y - TOWER_TOP) / (TOWER_BOT - TOWER_TOP)
    half = int(round(6 + 2.4 * math.sqrt(frac)))
    x0, x1 = 13 - half, 12 + half
    row(y, x0, x1, STONE)
    put(x0, y, STONE_L)          # rim light on the open side
    put(x0 + 1, y, mix(STONE, STONE_L, 0.35))
    put(x1, y, STONE_D)          # shadow side
    put(x1 - 1, y, mix(STONE, STONE_D, 0.4))

# stone courses: one seam every six rows, offset alternately so the joints do not
# line up into a grid
for i, y in enumerate(range(28, TOWER_BOT, 6)):
    half = int(round(6 + 2.4 * math.sqrt((y - TOWER_TOP) / (TOWER_BOT - TOWER_TOP))))
    x0, x1 = 13 - half, 12 + half
    row(y, x0 + 1, x1 - 1, mix(STONE, STONE_D, 0.45))
    # a lighter chip of stone above each seam breaks the band up
    chip = x0 + 3 + (i * 3) % max(1, (x1 - x0 - 5))
    put(chip, y - 1, STONE_L)
    put(chip + 1, y - 1, mix(STONE, STONE_L, 0.5))

# lamp spill: the top of the shaft is washed warm by the light above it
for y in range(TOWER_TOP + 1, TOWER_TOP + 12):
    t = 1.0 - (y - TOWER_TOP) / 12.0
    half = int(round(6 + 2.4 * math.sqrt(max(0.0, (y - TOWER_TOP) / (TOWER_BOT - TOWER_TOP)))))
    for x in range(13 - half + 2, 12 + half - 1):
        px[x, y] = mix(px[x, y], STONE_W, t * 0.55)

# a narrow lit window part-way up, so the tower is not a dead column
row(41, 11, 14, INK)
row(42, 10, 15, INK)
for y in range(43, 47):
    put(10, y, INK)
    put(15, y, INK)
    for x in range(11, 15):
        put(x, y, GLASS_D if x in (11, 14) else GLASS)
put(12, 44, GLASS_HOT)
put(13, 44, GLASS_HOT)
row(47, 10, 15, STONE_L)

# door at the foot, dark so the tower does not glow from the ground up
row(58, 11, 14, STONE_L)
for y in range(59, 67):
    for x in range(11, 15):
        put(x, y, INK)
put(12, 63, mix(INK, GLASS_D, 0.35))

# plinth: two wider steps at the foot, which grounds the tower on the rock
for y, x0, x1 in [(63, 3, 22), (64, 3, 22), (65, 2, 23), (66, 2, 23)]:
    row(y, x0, x1, STONE)
    put(x0, y, STONE_L)
    put(x1, y, STONE_D)
row(62, 4, 21, mix(STONE, STONE_D, 0.5))

# --- gallery, railing, glass ----------------------------------------------
# gallery deck: wider than the shaft, which is what makes the lantern room look
# perched rather than extruded
row(20, 4, 21, STONE_L)
row(21, 5, 20, STONE_D)
put(4, 21, STONE_D)
put(21, 21, STONE_D)
# brackets under the lip, the detail that says "walkway" rather than "ledge"
for x in (6, 19):
    put(x, 22, STONE_D)

# railing posts framing the lantern room, standing on the deck
for x in (4, 6, 19, 21):
    col(x, 17, 19, RAIL)
row(16, 4, 6, RAIL)
row(16, 19, 21, RAIL)

# lantern room: stone frame, mullioned glass, lamp at the centre
row(10, 6, 19, STONE_L)          # lintel
row(18, 6, 19, STONE_D)          # sill beneath the glass
for y in range(11, 18):
    put(6, y, STONE_L)
    put(19, y, STONE_D)
    for x in range(7, 19):
        # glass stays warm orange, cooling toward the corners of the room, so the
        # lamp reads as a contained source rather than a white slab
        edge = max(abs(x - 12.5) / 6.0, abs(y - 14.0) / 4.5)
        put(x, y, mix(GLASS, GLASS_D, min(1.0, edge * 1.1) * 0.7))
# mullions over the glass: three panes, so it reads as a lantern room
for x in (9, 12, 16):
    col(x, 11, 17, mix(STONE_L, STONE_D, 0.2))
# the filament itself: small, hot, and the brightest thing before the beam
for y in (13, 14):
    for x in (13, 14, 15):
        put(x, y, GLASS_HOT)
put(13, 15, mix(GLASS_HOT, GLASS, 0.5))
put(15, 15, mix(GLASS_HOT, GLASS, 0.5))

# --- roof ------------------------------------------------------------------
CAP = [(2, 11, 14), (3, 10, 15), (4, 9, 16), (5, 8, 17),
       (6, 7, 18), (7, 6, 19), (8, 5, 20)]
for y, x0, x1 in CAP:
    row(y, x0, x1, ROOF)
    put(x0, y, ROOF_L)
    put(x1, y, mix(ROOF, INK, 0.45))
# one shingle course so the cap is not a flat cone
row(6, 8, 17, mix(ROOF, ROOF_L, 0.22))
# eaves: wider than the cap, casting a dark line onto the lantern room
row(9, 4, 21, ROOF_L)
put(4, 9, ROOF)
put(21, 9, ROOF)
# finial
put(12, 1, ROOF_L)
put(13, 1, ROOF_L)
put(12, 0, mix(ROOF_L, GLASS, 0.25))

os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.save(OUT)
print("wrote", OUT, img.size)
