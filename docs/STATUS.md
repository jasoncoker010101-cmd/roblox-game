# THE LAST LIGHT — build status

Last updated with prototype build 0.4.0.

This file is written to be uncomfortable to read if something is not finished. A
feature is only listed as working here if it was run and seen working in this
build. Anything else is listed as written-but-unverified, or not started.

## What is finished and verified

Every item below was exercised in the browser prototype and checked in a
screenshot taken from that run.

### Opening lighthouse menu
- The eleven-beat opening sequence runs on its own clock: calm light, the beam
  turning, the two children running the ridge and laughing, the stutter, the light
  dying, the world draining of colour, the children thinning out mid-stride, the
  crow crossing, then the title and the menu.
- The beam turns like a lamp on a rotating shaft: it sweeps one way, disappears for
  the half of each turn when it faces away from camera, and sweeps back the other
  way. It is not a bar swinging up and down.
- The children run at a constant speed the whole way and fade out while still
  walking, so they evaporate mid-stride rather than stopping and dissolving in
  place. The fade is what the disappearance is built on; the walk cycle never
  stops underneath it.
- The beam is a real cone, not a decoration: the same geometry that draws it
  decides where it lands, its strength rises and falls through each pass, and a
  child standing in it is lit by a warm colourway of the same walk frames,
  crossfaded by how squarely the light falls on them. A baked pool of light is
  drawn on the ground at their feet.
- Sound carries the sequence: the children's laughing fades out with them instead
  of cutting, and the crow squawks once as it beats its wings.
- When the lamp dies the world keeps the colour it had, then drains into a
  forgotten colourway of the same sky, skyline and grass, so the place reads as
  old and run down rather than merely dark.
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
- The disabled Continue row now flashes "YOUR STORY WILL APPEAR HERE" in the same
  footer line the input hint uses, with the hint standing down while it shows.
  The browser build does this and was checked on screen; the Luau version of it
  has not been run, because there is no Studio here.
- The lighthouse, the beam and the children were rebuilt in the Luau menu to match
  the browser: the 26x74 drawn tower with its lamp anchored at (13,13), the same
  aimed beam geometry and the same core-of-the-cone hit test, the warm colourway
  crossfaded where the light lands, the two-stage dark, and the crow. It now also
  mirrors build 0.4.0: the turning beam with its dark half and alternating sweep,
  the children running at a constant speed and fading out through
  `ImageTransparency` while still walking, the baked light pool under each child,
  the forgotten colourway crossfades for sky, skyline and grass, and the giggle and
  squawk cues through `AudioController`. The browser side was checked on screen
  frame by frame; none of the Luau has been run, so treat it as a mirror of a
  working design rather than a working feature. The Luau for the 0.4.0 changes is
  the least proven part of all: it was written against the working browser code but
  has never been executed.
- It cannot run at all until the sprites are uploaded and their ids pasted into
  `AssetIds.images`. Until then the loaders return empty ids and the code draws
  nothing on purpose, so an un-uploaded asset looks missing rather than broken.

## Roblox setup: uploading the sprite sheets

Everything in `Roblox/` is blocked on one manual step that cannot be automated
from this repository: Roblox image ids can only be created by uploading the PNGs
to an account or group. The code ships with every id empty on purpose, so an
upload that has not happened looks like a missing piece rather than a broken
sprite.

These steps have not been run here — there is no Studio in this environment — so
treat the exact menu names as a guide and follow what your Studio build shows.

### Before uploading

1. Decide which account or group owns the experience. Roblox assets must be owned
   by the same account or group that owns the place, or the images will fail to
   load inside it. Uploading to a personal account and using the ids in a group
   place is the most common cause of "image does not appear".
2. Build the assets first: `python3 Tools/build_assets.py`. This writes every PNG
   in `Assets/sprites/` and refreshes `Assets/manifest.json`, which is the source
   of truth for frame sizes.
3. Do not rename or re-export files by hand. A sheet re-saved through an editor
   can change its pixel size, and a sheet whose size no longer matches
   `AssetIds.sheets` is what produces "sliced" sprites at runtime.

### Upload the sheets

In Studio, open **View → Asset Manager**, select the **Images** folder for the
place's owner, and bulk-upload the seven frame sheets and the single lighthouse
frame from `Assets/sprites/player/`, `Assets/sprites/child-walk*.png` and
`Assets/sprites/props/`. The same flow works from the Creator Dashboard's asset
upload for the owning account or group.

| Asset key | File | Frame size | Frames | FPS |
| --- | --- | --- | --- | --- |
| `playerIdle` | `sprites/player/idle.png` | 39x52 | 4 | 6 |
| `playerWalk` | `sprites/player/walk.png` | 39x52 | 6 | 11 |
| `playerIdleLeft` | `sprites/player/idle-left.png` | 39x52 | 4 | 6 |
| `playerWalkLeft` | `sprites/player/walk-left.png` | 39x52 | 6 | 11 |
| `childWalk` | `sprites/child-walk.png` | 22x26 | 6 | 10 |
| `childWalkDusk` | `sprites/child-walk-dusk.png` | 22x26 | 6 | 10 |
| `childWalkLit` | `sprites/child-walk-lit.png` | 22x26 | 6 | 10 |
| `lighthouse` | `sprites/props/lighthouse.png` | 26x74 | 1 | 1 |

The left-facing pairs are not duplicates to skip: Roblox cannot mirror an
ImageLabel, so the mirrored sheets are the only way the player can face left.

Then upload the environment images the same way — sky, the two city layers,
ground, grass, tree, the three houses, the props, and the two colourways of the
chalk drawing. They are listed with their real pixel sizes in
`ReplicatedStorage/LastLight/AssetSizes.lua`, which is generated from
`Assets/manifest.json` and is what the layout uses to stand each image on its
baseline.

### Paste the ids

Paste each id into `Roblox/src/ReplicatedStorage/LastLight/AssetIds.lua` in the
matching key, in the form `rbxassetid://1234567890`:

- Frame sheets use their plain key: `playerWalk`, `childWalk`, `lighthouse`.
- Environment art uses the `env:` prefix: `env:sky`, `env:house-b`,
  `env:drawing-remembered`, `env:drawing-forgotten`.

Two things to get right, because both fail quietly:

- Use the **image** asset id, not a decal id. If you upload a PNG as a decal you
  get a different id, and `ImageLabel.Image` will not render it.
- Check the uploaded image kept its original pixel size. Roblox may resample very
  large uploads; none of the sheets here are near that limit, but a resampled
  sheet breaks frame slicing.

Audio is the same procedure for `AssetIds.sounds`. The music track's licence
requires attribution, so keep the credit in the experience description as well as
in the in-game credits screen — see `docs/ASSET_LICENSES.md`.

### Verify the upload worked

1. Sync with Rojo and press Play in Studio.
2. Every image that loaded will be visible; anything with a missing or wrong id
   draws nothing at all. A blank frame therefore means "not uploaded / wrong key",
   not a script error — check `AssetIds.lua` before debugging the controllers.
3. Walk the player left and right and confirm both facing sheets animate. If one
   direction shows a still frame, its mirrored sheet id is missing.
4. Watch the children in the opening: they should run a six-frame cycle, not slide
   as a still image.

Only after this pass, and after the scene actually renders, should anything in
`Roblox/` move from "written but not verified" into the finished list above.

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
