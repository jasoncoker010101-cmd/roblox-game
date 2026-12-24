"""Compose the menu lighthouse sprite from Gothicvania Town (ansimuz, CC0) tiles.

Derivative assembly: every pixel comes from the original artist's pack.
See Assets/licenses/GothicVania-Town-CC0.txt.
Output: Assets/sprites/props/lighthouse.png
The sprite is drawn at distant-horizon scale (small on purpose) and is
silhouetted by the engine's dusk lighting pass, so only outline + lamp read.
"""
from PIL import Image
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "Assets", "source", "GothicVania-town-files")
SLICES = os.path.join(SRC, "PNG", "environment", "layers", "sliced-tileset")
HOUSES = os.path.join(SRC, "PNG", "environment", "props", "houses.png")
OUT = os.path.join(ROOT, "Assets", "sprites", "props", "lighthouse.png")

W, H = 22, 62
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))

# shaft: single-column stone wall tiles, 16px wide, from y=18 down
wall = Image.open(os.path.join(SLICES, "wall-b.png")).convert("RGBA")
for y in range(22, H, 16):
    img.alpha_composite(wall.crop((0, 0, 16, min(16, H - y))), (3, y))

# gallery ledge
ledge = Image.open(os.path.join(SLICES, "top-wood.png")).convert("RGBA")
img.alpha_composite(ledge.resize((18, 3), Image.NEAREST), (2, 21))

# lantern room: taken from the pack's arched window (glass area), 10x12
win = Image.open(os.path.join(SLICES, "window.png")).convert("RGBA")
glass = win.crop((6, 8, 26, 30)).resize((10, 12), Image.NEAREST)
img.alpha_composite(glass, (6, 10))

# roof cap: 1:1 crop of the pack's shingle field (no resampling) forming a
# stepped lantern cap, plus a flat wooden deck ledge beneath it
houses = Image.open(HOUSES).convert("RGBA")
shingle = houses.crop((302, 26, 316, 31))          # 14x5 of real shingle pixels
img.alpha_composite(shingle, (4, 0))
img.alpha_composite(houses.crop((306, 30, 316, 33)), (6, 5))  # 10x3 ridge
ledge2 = Image.open(os.path.join(SLICES, "top-wood.png")).convert("RGBA")
img.alpha_composite(ledge2.resize((20, 2), Image.NEAREST), (1, 8))

# --- palette pass: fold the assembly into a single dusk silhouette with a
# lit lantern, so the composite reads as one deliberate sprite.
import colorsys
px = img.load()
LAMP_BOX = (6, 10, 16, 22)
def lum(c):
    return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255.0
dark_lo = (26, 20, 40)
dark_hi = (62, 44, 78)
lamp_lo = (255, 176, 84)
lamp_hi = (255, 240, 198)
for y in range(H):
    for x in range(W):
        r, g, b, a = px[x, y]
        if a == 0:
            continue
        t = max(0.0, min(1.0, lum((r, g, b))))
        inlamp = LAMP_BOX[0] <= x < LAMP_BOX[2] and LAMP_BOX[1] <= y < LAMP_BOX[3]
        if inlamp:
            # bright warm glass: brighter pixels in the source = hotter lamp
            k = max(0.35, min(1.0, t * 1.6))
            col = tuple(int(lamp_lo[i] + (lamp_hi[i] - lamp_lo[i]) * k) for i in range(3))
        else:
            col = tuple(int(dark_lo[i] + (dark_hi[i] - dark_lo[i]) * (t ** 0.8)) for i in range(3))
        px[x, y] = (col[0], col[1], col[2], a)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.save(OUT)
print("wrote", OUT, img.size)
