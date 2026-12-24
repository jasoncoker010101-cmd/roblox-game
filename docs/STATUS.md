# THE LAST LIGHT — build status

Last updated with prototype build 0.3.0.

This file is written to be uncomfortable to read if something is not finished. A
feature is only listed as working here if it was run and seen working in this
build. Anything else is listed as written-but-unverified, or not started.

## What is finished and verified

Every item below was exercised in the browser prototype and checked in a
screenshot taken from that run.

### Opening lighthouse menu
- The eleven-beat opening sequence runs on its own clock: calm light, the beam
  sweeping, the two children running the ridge, the stutter, the light dying, the
  world darkening, the children fading out, the title, then the menu.
- The menu is drawn inside the world, not over it: the skyline, the ridge, the
  grass and the lighthouse are the same scene the animation played in. There is no
  panel, card, or button background.
- Selection is a pool of lantern light on the scene, not a rectangle.
- Keyboard: arrows move, Enter selects. Pointer: hover selects, click confirms.
- Begin Journey leaves the menu and enters the Hollow Village.

### Settings and credits
- Both are real screens with real content, opened from the menu, dismissed with
  Escape (or tap), and they hide the menu underneath rather than letting the two
  layers collide.
- Settings has two working options: Reduced Motion and Music. Both change state
  and are reflected immediately (Reduced Motion stops the sky drift and the grass
  shimmer; Music stops and starts the music object). Keyboard arrows pick a row
  and Enter flips it; pointer clicks a row.
- Credits lists the real artwork, music and typeface attribution, scrolls with
  arrow keys, and carries the attribution the music licence requires.

### Hollow Village, first playable block
- Side-scrolling movement at 58 px/s, camera with lead, ground collision against
  the layout's solid boxes.
- Memory Lantern: hold to light, it drains while lit and recharges at the
  street lamp; the lantern lights the scene rather than washing the sprite out.
- The Forgotten / The Remembered swap: lit windows, a house that only exists in
  The Remembered, and cold/warm grading.
- The child's chalk drawing on the wall: examine prompt when in range, dialogue
  that matches what is actually drawn, and two colourways of the same art — the
  Forgotten version has one figure scrawled out, the Remembered version does not.

### Art
- Genuine artist-made pixel art throughout the playable build: Gothicvania Town
  (ansimuz), Country Side Platform (ansimuz), Forest Boy (patvanmackelberg), all
  CC0. Every pack was folded into one dusk palette by the asset pipeline.
- The chalk drawing is original pixel art authored in `Tools/build_assets.py`,
  drawn pixel by pixel, not rectangles at runtime.
- No AI-generated art, no filtered images, no geometric placeholders standing in
  for finished art.

## Written but NOT verified

These exist as code and are believed correct, but have not been run. Treat them
as unproven.

### The Roblox implementation
- `Roblox/` contains a Rojo project with a Luau client: `Stage`,
  `SpriteAnimator`, `InputController`, `AudioController`, `MenuController`,
  `VillageController`, plus `Config`, `AssetIds`, `AssetSizes` and
  `VillageLayout` in ReplicatedStorage.
- It has not been opened in Roblox Studio in this environment, because Studio is
  not available here. No Luau file has been executed, and no scene has been
  rendered. Expect to fix things on first run.
- It cannot run at all until the sprites are uploaded and their ids pasted into
  `AssetIds.images`. Until then the loaders return empty ids and the code draws
  nothing on purpose, so an un-uploaded asset looks missing rather than broken.

## Not started

- The child drawing scene (the flashback where the drawing is made).
- The field cinematic.
- Audio direction beyond one music loop and the lantern sound.
- Save data: Continue is deliberately disabled and says so.
- Mobile/touch control parity in the Roblox build (browser has touch input).
- Custom Roblox font: Silkscreen is embedded in the browser build; Roblox falls
  back to `Enum.Font.Code` until the font is uploaded as a font family.

## Known gaps that should be closed next

1. Upload the sprites and run the Roblox build in Studio. Everything in
   `Roblox/` is unverified until that happens.
2. The protagonist and the children in the opening are stand-ins from the sourced
   packs, not commissioned characters. They are documented as such in
   `docs/ASSET_LICENSES.md` and should be replaced by the real designs.
3. Village content beyond the first street block (the well, the wagon, more
   memories) is placed but untested as content.
