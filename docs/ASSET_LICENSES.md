# THE LAST LIGHT — asset licences

Every asset in the build is listed here with its source, its licence, what was
changed, and whether attribution is required. Nothing ships in this project
without an entry in this file.

Original downloaded archives are kept verbatim in `Assets/source/`. Licence texts
are kept in `Assets/licenses/`.

## Artwork

### Gothicvania Town — Luis Zuno (ansimuz)
- Source: https://opengameart.org/content/gothicvania-town
- Licence: CC0 1.0 Universal (public domain dedication).
- Commercial use: permitted. Modification: permitted. Redistribution: permitted.
- Attribution: not required; credited anyway in the game's credits screen.
- Used for: the Hollow Village houses, the parallax city skyline, and the player
  sprite (the "Hat Man" idle and walk sheets). An earlier build did assemble the
  lighthouse from these tiles; that is gone, see the lighthouse entry below.
- Changes: graded into the dusk palette, cropped to the play frame, houses
  re-exported at source pixel size, the walk and idle sheets mirrored into
  left-facing variants so Roblox (which cannot flip an image) matches the
  browser. Frames were checked against the source sheet; the walk cycle is six
  frames and the idle is four.
- Kept at: `Assets/source/GothicVania-town-files/`.

### Country Side Platform — ansimuz
- Source: https://opengameart.org/content/country-side-platform-tiles
- Licence: CC0 1.0 Universal.
- Commercial use, modification, redistribution: all permitted.
- Attribution: not required; credited anyway.
- Used for: ground tiles, the foreground grass line, and small props (barrel,
  crate, well, wagon, sign, street lamp).
- Changes: graded into the dusk palette, transparency-cleaned, exported at source
  pixel size.
- Kept at: `Assets/source/country-platform-files/`.

### Forest Boy — patvanmackelberg
- Source: https://opengameart.org/content/forest-boy-platformer-animated-character-24x24
- Licence: CC0 1.0 Universal.
- Commercial use, modification, redistribution: all permitted.
- Attribution: not required; credited anyway.
- Used for: the two children who run the ridge in the opening. A walk set was
  repacked into uniform 22x26 cells (six frames, 10 fps) and a second, dusk-graded
  copy was baked for the opening scene so the children sit in the evening light,
  and a third copy graded as if standing in the lighthouse beam
  (`child-walk-lit.png`), which the opening crossfades in where the light lands.
- Changes: repacked into uniform cells, re-timed, graded to dusk, and graded again
  to the beam palette from the same frames. The frame set was checked frame by
  frame against the source sheet, so all three copies show the same six poses.
- Kept at: `Assets/source/ForestBoy/`.

### The child's chalk drawing — original, made for this project
- Authored pixel by pixel in `Tools/build_assets.py` (`build_drawing`).
- Not AI-generated, not a filtered image, not rectangles drawn at runtime.
- Two colourways from one drawing: `drawing-remembered.png` (warm chalk, three
  figures intact) and `drawing-forgotten.png` (cold chalk, one figure scratched
  out).
- Licence: original work made for this project, so it carries the project's own
  licence. No third-party rights involved.

### The lighthouse — original, made for this project
- Authored pixel by pixel in `Tools/build_lighthouse.py` at 26x74: tapered tower,
  corbelled gallery, mullioned lantern room with a lit filament, plinth and rock
  base.
- Not AI-generated, not a filtered image, not rectangles drawn at runtime, and no
  longer a composite of another pack's tiles: the tile-assembled version read as a
  blocky pillar, so it was replaced with drawn art.
- The filament sits at a fixed point inside the sprite (13,13 from its top-left).
  Both engines anchor the beam and the lamp glow there, so the light cannot
  detach from the tower.
- Licence: original work made for this project, so it carries the project's own
  licence. No third-party rights involved.

## Typeface

### Silkscreen — Jason Kottke
- Source: Google Fonts, https://fonts.google.com/specimen/Silkscreen
- Licence: SIL Open Font License 1.1. Licence text kept at
  `Assets/licenses/Silkscreen-OFL.txt`.
- Used for: all interface and dialogue text in the browser build, embedded as
  base64 in the generated `BrowserPrototype/css/fonts.css` so the build has no
  runtime dependency on a font CDN.
- Roblox: Silkscreen is not available in Roblox. The Roblox build falls back to
  `Enum.Font.Code` at whole-pixel sizes until the font is uploaded as a font
  family. This is a known gap, listed in `docs/STATUS.md`.

## Music and audio

### rpg_village02 — Pascal Belisle
- Source: https://soundcloud.com/pascalbelisle, distributed with the Gothicvania
  Town release; licence note kept at
  `Assets/licenses/GothicVania-music-readme.txt`.
- Licence: free to use in projects **with appropriate credit**. Attribution is
  required.
- Credited in the in-game credits screen as "Pascal Belisle (thetoadz) —
  rpg_village02 — attribution required".
- Used for: the looping village theme.

### Lantern sound — project-generated
- A short synthesised cue made for this project (`Assets/audio/lantern.ogg`).
- No third-party rights involved.

## Rules applied when adopting an asset

Each adopted asset was checked for, and this is the checklist to keep using:

1. The actual licence on the source page, not a claim made elsewhere.
2. Commercial-use permission.
3. Modification permission.
4. Redistribution permission.
5. Required attribution.
6. The real contents of the sprite sheet, frame by frame — frame counts, cell
   size, and whether the frames actually animate.
7. Palette, sprite scale and pixel density against what is already in the game.

The last point is why the pipeline grades everything: three CC0 packs with three
different palettes would otherwise look like three CC0 packs.
