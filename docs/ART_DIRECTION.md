# THE LAST LIGHT — art direction

The look has one sentence behind it: an evening street where the light is mostly
gone, and the only warm thing left is what someone remembers.

## The dusk silhouette rule

Nothing in the game is drawn at the brightness the source pack shipped it at.
Every sourced asset is pushed into one evening palette before it ever reaches the
game, by two functions in `Tools/build_assets.py`:

- `dusk_grade()` pulls an asset's colours toward the dusk ramp while keeping its
  value structure, so shapes and details survive the grade.
- `dusk_silhouette()` goes further and flattens an asset toward a silhouette,
  used where something should read as a shape against the sky rather than as
  detailed art.

This is the reason three packs by three different artists sit together without
looking like three packs by three different artists. It is also why the palette
is fixed in code (`Config.Palette` on the Roblox side, `COLORS` in the browser
build) instead of being picked per sprite.

The palette:

| Role | Colour |
| --- | --- |
| Ink, the darkest value | `#0a0812` |
| The Forgotten tint | `#1a1434` |
| The Remembered tint | `#4a344a` |
| Parchment, body text | `#f4ead6` |
| Dim parchment | `#9c8f7d` |
| Amber, the lantern and the title | `#ffc16b` |
| Deep amber | `#dc8c46` |
| Lamp glow | `#ffb85c` |
| Haze, the air at dusk | `#784860` |

## Resolution and scale

- Internal resolution is 480x270. Everything is authored and measured in those
  pixels; the canvas is integer-scaled from there with `imageSmoothingEnabled`
  off, so one art pixel is always a whole number of screen pixels.
- Sprites are never scaled to fit. A character, a door and a house are placed at
  their true pixel size so the world has one consistent scale. A door in the
  Gothicvania houses is roughly one player-height and a bit, which is what makes
  the street read as a street.
- Text is Silkscreen at 8, 16 and 32 virtual pixels, the sizes the font was drawn
  for. Nothing is drawn at an in-between size.

## Light

Light is the whole subject of the game, so it is drawn deliberately:

- The lantern is a stack of nested rings at stepped opacity, never a smooth
  radial gradient. A smooth falloff reads as a photo filter and breaks the pixel
  language.
- The lantern lights the world, not the character. The player sprite must stay
  readable inside its own light, which is why the lantern passes a `strength`
  parameter instead of full-brightness additive light.
- Darkness is applied in bands. In the browser it is a `multiply` pass; in Roblox
  UI that blend does not exist, so the same darkness is a plain overlay tuned to
  land on the same value. This is a rendering difference, not an art difference,
  and it is listed in `docs/ROBLOX_PORT_NOTES.md`.

## Composition rules for the opening

- The menu lives inside the world. The skyline, ridge, grass and lighthouse are
  the scene the animation played in; the menu is a pool of lantern light on that
  scene. No card, no panel, no button chrome.
- The city is drawn once, non-tiled, hazed at the top and dissolved at its right
  edge, so the eye reads distance rather than a repeating pattern.
- Negative space is part of the composition: the open sky at the right of the
  frame is where the light died, and it is left empty on purpose.

## The lighthouse and its light

The tower is drawn art, authored pixel by pixel in `Tools/build_lighthouse.py` at
26x74 — tapered shaft, corbelled gallery, mullioned lantern room, plinth, rock
base. It used to be assembled from another pack's tiles and read as a blocky
pillar, which is exactly what the art rules here forbid.

Its light is aimed, not decorative. One geometry description drives both the drawn
beam and the question of what the beam is falling on, so the art and the maths
cannot disagree. A child inside the light is drawn with a warm-graded colourway of
the same walk frames, crossfaded by how squarely the light lands on them: the
light visibly touches the figure it lights instead of the figure glowing on its
own.

## The chalk drawing

The child's chalk drawing is original pixel art, authored pixel by pixel in
`Tools/build_assets.py` (not rectangles drawn at runtime, which is what it used
to be). It shows a house, the lighthouse with its beam, and three figures on a
ground line — the same three figures the dialogue describes.

It exists in two colourways from the same drawing:

- `drawing-remembered.png` — warm chalk, all three figures intact.
- `drawing-forgotten.png` — cold chalk, with one figure scrawled out.

The dialogue says "one of them is scratched out", so the art has to show it. In
The Remembered the same wall shows it never was.

## What is not allowed here

- AI-generated pixel art, or AI images with a pixel filter over them.
- Smooth gradients pretending to be pixel art.
- Mixed asset packs left at their native palettes and scales.
- Geometric placeholders shipped as final artwork.

The protagonist and the children are currently stand-ins from the sourced CC0
packs. They are honest stand-ins with real animation frames, not placeholders
pretending to be finished designs, and they need replacing with the real
character designs — see `docs/STATUS.md`.
