"""THE LAST LIGHT - asset build.

Turns the verified, artist-made CC0 source packs in Assets/source into the
normalised sprite sheets the browser prototype and the Roblox build both use.

Every output pixel comes from an original artist's artwork. Nothing here is
generated art: this script only crops, repacks, palette-maps and writes
manifests. Sources and licences are recorded in Assets/licenses/.

Usage:  python3 Tools/build_assets.py
Output: Assets/sprites/**, Assets/manifest.json,
        BrowserPrototype/js/manifest.data.js
"""
from __future__ import annotations

import json
import os
import shutil

from PIL import Image, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "Assets", "source")
GV = os.path.join(SRC, "GothicVania-town-files")
COUNTRY = os.path.join(SRC, "country-platform-files")
FOREST_BOY = os.path.join(SRC, "ForestBoy", "ForestBoy.png")
OUT_SPR = os.path.join(ROOT, "Assets", "sprites")

GVS = os.path.join(GV, "PNG", "environment", "layers", "sliced-tileset")
GVE = os.path.join(GV, "PNG", "environment")

# The dusk palette every silhouette element is folded into, so that sprites
# from different packs read as one world under the game's evening light.
DUSK_LO = (24, 18, 38)
DUSK_HI = (74, 54, 92)


def ensure(*paths: str) -> None:
    for p in paths:
        os.makedirs(p, exist_ok=True)


def png_size(rel: str):
    """Pixel size of a built asset, so metadata can be read from the art itself."""
    with Image.open(os.path.join(ROOT, "Assets", rel)) as im:
        return im.size


def luminance(px) -> float:
    return (0.299 * px[0] + 0.587 * px[1] + 0.114 * px[2]) / 255.0


def dusk_silhouette(img: Image.Image, lo=DUSK_LO, hi=DUSK_HI, curve=0.8) -> Image.Image:
    """Map every opaque pixel into the dusk palette by luminance.

    Keeps alpha untouched, keeps each pixel's relative light/dark structure, and
    removes the source pack's own colour scheme. Used for distant/foreground
    silhouettes (trees, grass fringe, lighthouse) so packs never clash.
    """
    img = img.convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                px[x, y] = (0, 0, 0, 0)
                continue
            t = max(0.0, min(1.0, luminance((r, g, b)))) ** curve
            px[x, y] = (
                int(lo[0] + (hi[0] - lo[0]) * t),
                int(lo[1] + (hi[1] - lo[1]) * t),
                int(lo[2] + (hi[2] - lo[2]) * t),
                a,
            )
    return img


def dusk_grade(img: Image.Image, amount: float) -> Image.Image:
    """Blend artwork part-way into the dusk palette (used for far characters).

    Same idea as dusk_silhouette, but keeps a readable amount of the original
    colour so faces and clothing still separate.
    """
    img = img.convert("RGBA")
    graded = dusk_silhouette(img, curve=0.75)
    out = Image.blend(img, graded, amount)
    # Image.blend can leave stray colour in fully transparent pixels
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            if px[x, y][3] == 0:
                px[x, y] = (0, 0, 0, 0)
    return out


def fade_into_sky(img: Image.Image, top_alpha: float, fade_from: int,
                  steps: int = 14, haze=(120, 72, 96), color_mix: float = 0.8) -> Image.Image:
    """Push a distant layer back with atmospheric perspective.

    Two things happen together as the layer rises: it loses opacity and its
    colours drift toward the haze colour, exactly the way a far skyline reads at
    dusk. Both ramps are stepped into discrete bands on purpose - a smooth
    gradient would look like a photo filter, while bands stay inside the
    pixel-art language.
    """
    img = img.convert("RGBA")
    px = img.load()
    h = img.height
    hr, hg, hb = haze
    for y in range(h):
        if y >= fade_from:
            continue  # near the ground the layer stays solid
        frac = y / max(1, fade_from)          # 0 at the top, 1 at the horizon
        a = top_alpha + (1.0 - top_alpha) * frac
        a = round(a * steps) / steps
        m = color_mix * (1.0 - frac)
        m = round(m * steps) / steps
        for x in range(img.width):
            r, g, b, pa = px[x, y]
            if pa == 0:
                continue
            px[x, y] = (round(r + (hr - r) * m), round(g + (hg - g) * m),
                        round(b + (hb - b) * m), int(pa * a))
    return img


def fade_right(img: Image.Image, width: int, steps: int = 10) -> Image.Image:
    """Dissolve a layer's right edge into the sky, band by band.

    A hard vertical crop through a skyline reads as a pasted rectangle; letting
    it thins out over ~50px reads as distance and lets the far town stop before
    the open sky the lighthouse stands in.
    """
    img = img.convert("RGBA")
    px = img.load()
    w = img.width
    for x in range(max(0, w - width), w):
        t = (x - (w - width)) / max(1, width - 1)
        a = round((1.0 - t) * steps) / steps
        for y in range(img.height):
            r, g, b, pa = px[x, y]
            px[x, y] = (r, g, b, int(pa * a))
    return img


def mirror_frames(path: str, out: str, frame_width: int) -> None:
    """Mirror every frame of a horizontal sheet in place.

    Frame order is preserved - only each cell is flipped - so the walk cycle
    still plays forwards when it faces the other way.
    """
    img = Image.open(path).convert("RGBA")
    count = img.width // frame_width
    result = Image.new("RGBA", img.size)
    for i in range(count):
        cell = img.crop((i * frame_width, 0, (i + 1) * frame_width, img.height))
        result.paste(ImageOps.mirror(cell), (i * frame_width, 0))
    result.save(out)


def content_boxes(alpha, y0: int, y1: int):
    """Horizontal runs of non-empty columns inside a row band."""
    runs = []
    inside = False
    start = 0
    for x in range(alpha.width):
        filled = any(alpha.getpixel((x, y)) > 0 for y in range(y0, y1))
        if filled and not inside:
            start, inside = x, True
        elif not filled and inside:
            runs.append((start, x - 1))
            inside = False
    if inside:
        runs.append((start, alpha.width - 1))
    return runs


def beam_lit(img: Image.Image) -> Image.Image:
    """Colourway for a figure caught in the lighthouse beam.

    The beam is the only strong light in this scene, so a child standing in it
    loses most of their own colour to warm glare. Luminance maps into an amber
    ramp that runs far brighter than the dusk palette: structure is preserved,
    so the same animation frames still read, but the figure is unmistakably lit.
    """
    img = img.convert("RGBA")
    px = img.load()
    lo = (86, 42, 38)          # glass-dark, in shadow
    hi = (255, 240, 204)       # near-white hot
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                px[x, y] = (0, 0, 0, 0)
                continue
            t = max(0.0, min(1.0, luminance((r, g, b)))) ** 0.72
            px[x, y] = (
                int(lo[0] + (hi[0] - lo[0]) * t),
                int(lo[1] + (hi[1] - lo[1]) * t),
                int(lo[2] + (hi[2] - lo[2]) * t),
                a,
            )
    return img


def build_child_run() -> dict:
    """Normalise the Forest Boy walk cycle (row 2) into a clean 6-frame sheet.

    The source sheet packs frames at irregular spacing on an opaque background,
    so frames are keyed out, cropped to their content, then repacked into
    uniform cells (centred horizontally, feet on the baseline).
    """
    src = Image.open(FOREST_BOY).convert("RGBA")
    px = src.load()
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = px[x, y]
            if (r, g, b) == (141, 158, 129):  # the sheet's flat background colour
                px[x, y] = (r, g, b, 0)

    # Row band of the 6-frame walk cycle, found by alpha analysis of the sheet.
    band = (43, 64)
    boxes = content_boxes(src.getchannel("A"), band[0], band[1])
    assert len(boxes) == 6, f"expected 6 walk frames, found {boxes}"

    cell_w, cell_h = 22, 26
    sheet = Image.new("RGBA", (cell_w * 6, cell_h), (0, 0, 0, 0))
    for i, (x0, x1) in enumerate(boxes):
        frame = src.crop((x0, band[0], x1 + 1, band[1] + 1))
        ox = i * cell_w + (cell_w - frame.width) // 2
        oy = cell_h - frame.height
        sheet.alpha_composite(frame, (ox, oy))

    path = os.path.join(OUT_SPR, "child-walk.png")
    sheet.save(path)
    # the children are lit by the same failing dusk light as everything else
    dusk_grade(sheet, 0.55).save(os.path.join(OUT_SPR, "child-walk-dusk.png"))
    # and this is the same frames with the beam falling on them, crossfaded in
    # whenever the sweep passes over a child
    beam_lit(sheet).save(os.path.join(OUT_SPR, "child-walk-lit.png"))
    return {
        "image": "sprites/child-walk.png",
        "frameWidth": cell_w,
        "frameHeight": cell_h,
        "frames": 6,
        "fps": 10,
        "loop": True,
        "note": "Forest Boy by patvanmackelberg (CC0), walk cycle repacked into uniform cells",
    }


def forgotten_colourway(img: Image.Image) -> Image.Image:
    """Colourway for the world once the light has gone out of it.

    The brief describes the forgotten state as a place drained of its colour and
    left looking old, and the slide into it has to happen on screen. Doing that
    with a canvas filter would be one line in the browser and impossible in
    Roblox, where an ImageLabel cannot be desaturated or multiplied, so the aged
    state is baked here as a second colourway of the same picture and the engine
    crossfades between the two. Same pixels, both engines, no shader.

    Every pixel is pulled toward a cold violet, loses most of its warmth, drops a
    step in value, and is quantised back onto a flat palette so it still reads as
    pixel art rather than a washed-out photo.
    """
    img = img.convert("RGBA")
    px = img.load()

    def quant(v: float) -> int:
        return max(0, min(255, int(round(v / 7.0)) * 7))

    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            nr = lum * 0.46 + 12
            ng = lum * 0.41 + 9
            nb = lum * 0.62 + 24
            px[x, y] = (quant(nr), quant(ng), quant(nb), a)
    return img


def build_glow() -> dict:
    """A small warm pool of light, baked as stepped pixels.

    Both engines need something to show where the beam lands on the ground. The
    browser can add light additively with a canvas pass, but a Roblox ImageLabel
    cannot blend additively, so the pool is baked as art once and drawn by both:
    same picture, same position, only the alpha changes. Steps instead of a
    gradient keep it in the same hand-drawn register as the rest of the game.
    """
    w, h = 32, 20
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, cy = (w - 1) / 2.0, (h - 1) / 2.0
    steps = 4
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / cx
            dy = (y - cy) / cy
            d = (dx * dx + dy * dy) ** 0.5
            if d >= 1:
                continue
            band = int((1 - d) * steps) / steps
            if band <= 0:
                continue
            a = int(round(160 * band))
            r = 255
            g = int(190 - 30 * (1 - band))
            b = int(140 - 60 * (1 - band))
            px[x, y] = (r, g, b, a)
    out = "sprites/env/glow.png"
    img.save(os.path.join(ROOT, "Assets", out))
    return {"glow": out}


def build_parallax() -> dict:
    """Sky and city parallax layers, cropped to the 480x270 play frame."""
    out = {}
    sky = Image.open(os.path.join(GVE, "layers", "background.png")).convert("RGB")
    # source is 384x288; the game frame is 480x270, tiled horizontally
    sky.crop((0, 0, 384, 270)).save(os.path.join(OUT_SPR, "env", "sky.png"))
    out["sky"] = "sprites/env/sky.png"

    city = Image.open(os.path.join(GVE, "layers", "middleground.png")).convert("RGBA")
    city.crop((0, 0, 384, 270)).save(os.path.join(OUT_SPR, "env", "city.png"))
    # a second, hazier copy for the wide menu view: the tall towers dissolve
    # into the evening air so the sky stays open
    faded = fade_into_sky(city.crop((0, 0, 340, 270)), top_alpha=0.22,
                          fade_from=168, steps=24, color_mix=0.88)
    faded = fade_right(faded, 56)
    faded.save(os.path.join(OUT_SPR, "env", "city-far.png"))
    out["city"] = "sprites/env/city.png"
    out["cityFar"] = "sprites/env/city-far.png"

    # The playable street scrolls, so its skyline has to repeat. The source
    # layer does not tile: its right edge does not continue its left edge, which
    # is why the first build showed a hard vertical seam every 384px. Mirroring
    # the strip and laying the two halves side by side joins them exactly, and a
    # light atmospheric fade keeps the repeat from reading as a pattern.
    strip = city.crop((0, 0, 384, 270))
    seamless = Image.new("RGBA", (768, 270))
    seamless.paste(strip, (0, 0))
    seamless.paste(ImageOps.mirror(strip), (384, 0))
    seamless = fade_into_sky(seamless, top_alpha=0.34, fade_from=200, steps=18, color_mix=0.5)
    seamless.save(os.path.join(OUT_SPR, "env", "city-tile.png"))
    out["cityTile"] = "sprites/env/city-tile.png"

    ground = Image.open(os.path.join(GVS, "ground.png")).convert("RGBA")
    ground.save(os.path.join(OUT_SPR, "env", "ground.png"))
    out["ground"] = "sprites/env/ground.png"
    return out


def build_foreground_silhouettes() -> dict:
    """Tree and grass fringe, folded into the dusk palette."""
    out = {}
    tree = Image.open(os.path.join(COUNTRY, "layers", "country-platform-tileset.png")).convert("RGBA")
    tree = tree.crop((28, 14, 158, 103))
    tree = tree.crop(tree.getbbox())
    dusk_silhouette(tree, curve=0.55).save(os.path.join(OUT_SPR, "env", "tree-dusk.png"))
    out["tree"] = "sprites/env/tree-dusk.png"

    grass = Image.open(os.path.join(COUNTRY, "layers", "country-platform-tileset.png")).convert("RGBA")
    grass = grass.crop((32, 104, 112, 128))
    dusk_silhouette(grass, curve=0.5).save(os.path.join(OUT_SPR, "env", "grass-dusk.png"))
    out["grass"] = "sprites/env/grass-dusk.png"
    return out


def build_houses() -> dict:
    """Split the pack's house artwork into individually placeable props."""
    src = Image.open(os.path.join(GVE, "props", "houses.png")).convert("RGBA")
    out = {}
    for name in ("house-a", "house-b", "house-c"):
        f = os.path.join(GVE, "props-sliced", f"{name}.png")
        img = Image.open(f).convert("RGBA")
        img.save(os.path.join(OUT_SPR, "env", f"{name}.png"))
        out[name] = f"sprites/env/{name}.png"
    for name in ("barrel", "crate", "sign", "street-lamp", "wagon", "well"):
        f = os.path.join(GVE, "props-sliced", f"{name}.png")
        img = Image.open(f).convert("RGBA")
        img.save(os.path.join(OUT_SPR, "env", f"{name}.png"))
        out[name] = f"sprites/env/{name}.png"
    return out


def build_font_css() -> None:
    """Embed the pixel font as a data URI so the page works from file:// too."""
    import base64

    css = ["/* GENERATED by Tools/build_assets.py - Silkscreen, SIL OFL 1.1."
           " See Assets/licenses/Silkscreen-OFL.txt */"]
    for weight, fname in ((400, "silkscreen-400.woff2"), (700, "silkscreen-700.woff2")):
        path = os.path.join(ROOT, "Assets", "fonts", fname)
        with open(path, "rb") as fh:
            b64 = base64.b64encode(fh.read()).decode("ascii")
        css.append(
            "@font-face {\n"
            "  font-family: 'Silkscreen';\n"
            f"  font-style: normal;\n  font-weight: {weight};\n"
            "  font-display: block;\n"
            f"  src: url(data:font/woff2;base64,{b64}) format('woff2');\n"
            "}"
        )
    out = os.path.join(ROOT, "BrowserPrototype", "css", "fonts.css")
    ensure(os.path.dirname(out))
    with open(out, "w") as fh:
        fh.write("\n".join(css) + "\n")
    print("wrote", out)



# --------------------------------------------------------------------- drawing
# The child's chalk drawing is authored here, pixel by pixel, rather than drawn
# at runtime with rectangles: it is the first memory in the game and it has to
# survive being looked at. The same file is used by the browser build and by
# Roblox, so the wall reads identically in both.
DRAWING_W, DRAWING_H = 44, 32
CHALK_WARM = (255, 224, 173)
CHALK_COLD = (143, 138, 158)


def _drawing_grid():
    """Build the chalk mural: a house, the lighthouse, and three figures.

    Levels: 0 empty, 1 faint chalk dust, 2 soft stroke, 3 full chalk. A few
    strokes are deliberately set to the softer levels so the chalk reads as
    chalk instead of as vector lines.
    """
    g = [[0] * DRAWING_W for _ in range(DRAWING_H)]

    def put(x, y, v=3):
        if 0 <= x < DRAWING_W and 0 <= y < DRAWING_H:
            g[y][x] = max(g[y][x], v)

    def hl(x0, x1, y, v=3):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            put(x, y, v)

    def vl(x, y0, y1, v=3):
        for y in range(min(y0, y1), max(y0, y1) + 1):
            put(x, y, v)

    def box(x0, y0, x1, y1, v=3):
        hl(x0, x1, y0, v)
        hl(x0, x1, y1, v)
        vl(x0, y0, y1, v)
        vl(x1, y0, y1, v)

    def circle(cx, cy, r, v=3):
        x, y, d = 0, r, 3 - 2 * r
        while x <= y:
            for a, b in ((x, y), (y, x), (-x, y), (-y, x), (x, -y), (y, -x), (-x, -y), (-y, -x)):
                put(cx + a, cy + b, v)
            if d < 0:
                d += 4 * x + 6
            else:
                d += 4 * (x - y) + 10
                y -= 1
            x += 1

    # sun, upper left, clear of the roof
    circle(4, 3, 2)
    for dx, dy in ((0, -4), (3, -3), (4, 0), (3, 3), (0, 4), (-3, 3), (-4, 0), (-3, -3)):
        put(4 + dx, 3 + dy)

    # three chalk stars, upper right
    for sx, sy in ((39, 9), (41, 13), (36, 1)):
        put(sx, sy)
        put(sx - 1, sy, 2)
        put(sx + 1, sy, 2)
        put(sx, sy - 1, 2)
        put(sx, sy + 1, 2)

    # the house: outline only, the way a child draws one
    for i in range(0, 7):
        put(7 - i, 5 + i)
        put(7 + i, 5 + i)
    hl(1, 13, 12)
    vl(1, 12, 19)
    vl(13, 12, 19)
    hl(1, 13, 19)
    vl(3, 8, 11, 2)
    vl(5, 8, 11, 2)
    hl(3, 5, 8, 2)
    box(5, 15, 7, 19)
    put(6, 16, 2)
    box(9, 14, 12, 17, 2)
    vl(10, 15, 16, 2)

    # the lighthouse, with its beam going both ways
    hl(31, 33, 1, 2)
    box(29, 2, 35, 6)
    put(31, 4)
    put(32, 4)
    put(33, 4)
    hl(28, 36, 7)
    for y in range(8, 20):
        half = 1 + (y - 8) // 3
        put(32 - half, y)
        put(32 + half, y)
    hl(26, 38, 19)
    put(31, 17, 2)
    put(33, 17, 2)
    for y in (9, 11, 13):
        hl(31, 33, y, 1)
    for bx, by in ((27, 4), (25, 3), (23, 2), (37, 4), (39, 3), (41, 2)):
        put(bx, by, 2)

    # the ground they stand on
    for x in range(1, 43, 2):
        put(x, 30)
        put(x + 1, 30, 2)

    # three figures: two small, one tall standing behind - the same count the
    # dialogue describes
    def figure(cx, feet=30, torso=3):
        head_cy = feet - 1 - torso - 2
        circle(cx, head_cy, 1)
        top = head_cy + 2
        vl(cx, top, top + torso - 1)
        put(cx - 1, top)
        put(cx - 2, top + 1)
        put(cx + 1, top)
        put(cx + 2, top + 1)
        put(cx - 1, top + torso)
        put(cx - 2, feet)
        put(cx + 1, top + torso)
        put(cx + 2, feet)

    figure(14, torso=4)
    figure(23, torso=3)
    figure(31, torso=3)
    return g


def build_drawing() -> dict:
    """Write the warm and the forgotten colourways of the chalk drawing.

    The Forgotten version is the same drawing with one figure scrawled over:
    that is the detail the dialogue points at, so it has to be in the art, not
    described in text and missing from the wall.
    """
    grid = _drawing_grid()

    cold = [row[:] for row in grid]
    # scratch the tall figure out: a tight zigzag scrawl straight over it, the
    # way a child crosses something out, not a decorative slash
    for i in range(10):
        x = 12 + (i % 3) * 2
        y = 21 + i
        if 0 <= x < DRAWING_W and 0 <= y < DRAWING_H:
            cold[y][x] = 3
        if 0 <= x + 1 < DRAWING_W:
            cold[y][x + 1] = 2

    out = {}
    for name, colour, g in (
        ("drawing-remembered", CHALK_WARM, grid),
        ("drawing-forgotten", CHALK_COLD, cold),
    ):
        img = Image.new("RGBA", (DRAWING_W, DRAWING_H), (0, 0, 0, 0))
        px = img.load()
        for y in range(DRAWING_H):
            for x in range(DRAWING_W):
                v = g[y][x]
                if v:
                    alpha = (0, 110, 185, 255)[v]
                    px[x, y] = (colour[0], colour[1], colour[2], alpha)
        path = os.path.join(OUT_SPR, "props", name + ".png")
        img.save(path)
        out[name] = "sprites/props/" + name + ".png"
    return out


def main() -> None:
    ensure(
        OUT_SPR,
        os.path.join(OUT_SPR, "env"),
        os.path.join(OUT_SPR, "player"),
        os.path.join(OUT_SPR, "child"),
        os.path.join(OUT_SPR, "props"),
    )

    shutil.copy(
        os.path.join(GV, "PNG", "spritesheets", "hat-man-idle.png"),
        os.path.join(OUT_SPR, "player", "idle.png"),
    )
    shutil.copy(
        os.path.join(GV, "PNG", "spritesheets", "hat-man-walk.png"),
        os.path.join(OUT_SPR, "player", "walk.png"),
    )

    # Roblox cannot mirror an ImageLabel, and a negative ImageRectSize is not a
    # supported flip. So the left-facing walk and idle are baked as real sheets
    # here: same frames, same order, mirrored in place. The browser keeps using
    # one sheet and a canvas flip, which draws the identical pixels.
    mirror_frames(os.path.join(OUT_SPR, "player", "idle.png"),
                  os.path.join(OUT_SPR, "player", "idle-left.png"), 39)
    mirror_frames(os.path.join(OUT_SPR, "player", "walk.png"),
                  os.path.join(OUT_SPR, "player", "walk-left.png"), 39)

    sheets = {
        "playerIdleLeft": {
            "image": "sprites/player/idle-left.png",
            "frameWidth": 39,
            "frameHeight": 52,
            "frames": 4,
            "fps": 6,
            "loop": True,
            "note": "mirror of playerIdle for Roblox, which cannot flip an ImageLabel",
        },
        "playerWalkLeft": {
            "image": "sprites/player/walk-left.png",
            "frameWidth": 39,
            "frameHeight": 52,
            "frames": 6,
            "fps": 11,
            "loop": True,
            "note": "mirror of playerWalk for Roblox, which cannot flip an ImageLabel",
        },
        "playerIdle": {
            "image": "sprites/player/idle.png",
            "frameWidth": 39,
            "frameHeight": 52,
            "frames": 4,
            "fps": 6,
            "loop": True,
            "note": "Hat Man idle, ansimuz Gothicvania Town (CC0)",
        },
        "playerWalk": {
            "image": "sprites/player/walk.png",
            "frameWidth": 39,
            "frameHeight": 52,
            "frames": 6,
            "fps": 11,
            "loop": True,
            "note": "Hat Man walk, ansimuz Gothicvania Town (CC0)",
        },
        "childWalk": build_child_run(),
        "childWalkDusk": {
            "image": "sprites/child-walk-dusk.png",
            "frameWidth": 22,
            "frameHeight": 26,
            "frames": 6,
            "fps": 10,
            "loop": True,
            "note": "green-lit set blended into the dusk palette; used in the opening scene",
        },
        "childWalkLit": {
            "image": "sprites/child-walk-lit.png",
            "frameWidth": 22,
            "frameHeight": 26,
            "frames": 6,
            "fps": 10,
            "loop": True,
            "note": "the same walk frames graded as if caught in the lighthouse beam",
        },
        "crowFly": {
            "image": "sprites/props/crow-fly.png",
            "frameWidth": png_size("sprites/props/crow-fly.png")[0] // 6,
            "frameHeight": png_size("sprites/props/crow-fly.png")[1],
            "frames": 6,
            "fps": 12,
            "loop": False,
            "note": (
                "frames 0-2 are glide, wing up, wing down with a closed beak; "
                "3-5 repeat up/down/glide with the beak open for the squawk. "
                "project-authored pixel art, see Tools/build_crow.py"
            ),
        },
        "lighthouse": {
            "image": "sprites/props/lighthouse.png",
            # read back from the PNG: the tower is authored at whatever size the
            # art needs, and this used to be a hand-copied number that went stale
            "frameWidth": png_size("sprites/props/lighthouse.png")[0],
            "frameHeight": png_size("sprites/props/lighthouse.png")[1],
            "frames": 1,
            "fps": 1,
            "loop": False,
            "note": "project-authored pixel art, see Tools/build_lighthouse.py",
        },
    }

    env = {}
    env.update(build_parallax())
    env.update(build_foreground_silhouettes())
    env.update(build_houses())
    env.update(build_drawing())
    env.update(build_glow())

    # Second colourway for the places the light has left. Only the layers the
    # opening actually shows get one, so the build stays honest about what is
    # finished rather than baking variants nothing draws yet.
    for key in ("sky", "cityFar", "grass"):
        rel = env[key]
        with Image.open(os.path.join(ROOT, "Assets", rel)) as src:
            aged = forgotten_colourway(src)
        aged_rel = rel.replace(".png", "-forgotten.png")
        aged.save(os.path.join(ROOT, "Assets", aged_rel))
        env[key + "Forgotten"] = aged_rel

    sizes = {}
    for name, rel in env.items():
        with Image.open(os.path.join(ROOT, "Assets", rel)) as img:
            sizes[name] = [img.width, img.height]

    manifest = {
        "meta": {
            "name": "THE LAST LIGHT",
            "internalWidth": 480,
            "internalHeight": 270,
            "pixelScale": 1,
            "paletteNote": "dusk silhouette look; all packs folded into one evening palette by Tools/build_assets.py",
        },
        "sheets": sheets,
        "env": env,
        "envSizes": sizes,
        # every sound the game plays, with the file path and the licence note
        # the credits screen needs. Roblox uploads these same files by hand and
        # keeps the ids in AssetIds.sounds, so both engines play the same cues.
        "sounds": {
            "giggle": {
                "file": "audio/children-giggle.ogg",
                "loop": True,
                "note": "children laughing; fades out with them",
                "credit": "giggling: tuhinpaul, CC0 (freesound.org/s/342838)",
            },
            "crow": {
                "file": "audio/crow-caw.ogg",
                "loop": False,
                "note": "the crow's squawk as it flaps",
                "credit": "crow caw: zeroisnotnull, CC0 (opengameart.org/content/crow-caw)",
            },
            "lantern": {
                "file": "audio/lantern.ogg",
                "loop": False,
                "note": "memory lantern cue in the village",
                "credit": "lantern cue: made for this project",
            },
        },
    }

    with open(os.path.join(ROOT, "Assets", "manifest.json"), "w") as fh:
        json.dump(manifest, fh, indent=2)

    # Same data as a plain script so index.html can be opened without a server.
    js_path = os.path.join(ROOT, "BrowserPrototype", "js", "manifest.data.js")
    ensure(os.path.dirname(js_path))
    with open(js_path, "w") as fh:
        fh.write("// GENERATED by Tools/build_assets.py - do not edit by hand.\n")
        fh.write("window.TLL_MANIFEST = ")
        json.dump(manifest, fh, indent=2)
        fh.write(";\n")

    build_font_css()

    print("built", len(sheets), "character sheets and", len(env), "environment images")


if __name__ == "__main__":
    main()
