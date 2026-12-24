# THE LAST LIGHT — Roblox port notes

The browser prototype is the test environment. Roblox is the delivery target. The
point of this project is that they are the same game, so this file records how the
port is built and every place where it deliberately differs.

## Structure

```
Roblox/
  default.project.json                      Rojo project file
  src/ReplicatedStorage/LastLight/
    Config.lua                              palette, timings, tunables
    AssetIds.lua                            uploaded image/sound ids + frame data
    AssetSizes.lua                          GENERATED - real pixel size of each image
    VillageLayout.lua                       world geometry, mirrored from village.js
  src/StarterPlayer/StarterPlayerScripts/LastLight/
    Stage.lua                               480x270 virtual screen, integer scaling
    SpriteAnimator.lua                      sheet playback on an ImageLabel
    InputController.lua                     ContextActionService -> named actions
    AudioController.lua                     Sound objects
    MenuController.lua                      the opening lighthouse scene and menu
    VillageController.lua                   the Hollow Village
    ClientBootstrap.client.lua              entry point, single Heartbeat loop
```

`ClientBootstrap` runs the same order of operations as the browser's `main.js`:
build input and audio, run the menu intro, hand over to the village on Begin
Journey, and step whichever scene is active from one loop with a clamped delta.

## The virtual screen

Roblox has no 480x270 canvas. `Stage` does the equivalent job for a ScreenGui:

- it picks an **integer** scale factor from the viewport, so an art pixel is
  always a whole number of screen pixels;
- it sizes one root frame to 480x270 virtual pixels times that factor;
- everything the game draws is a child of that frame, and one
  `ClipsDescendants` hides the world outside the 480x270 window.

A fractional scale factor would resample the pixel art and soften it. That is the
one thing this game cannot look like, so the scale is floored, never rounded.

## Shared rules, not shared code

Both builds read the same data:

- Movement speed, camera lead, lantern drain and recharge, interaction radius and
  lamp radius all come from `Config` in Luau and the equivalent constants in
  `village.js`.
- `VillageLayout.lua` is mirrored line for line from `LAYOUT` in `village.js`:
  same houses at the same x, same baselines, same solid props, same drawing
  position and size.
- Sprite frame counts, frame sizes and fps come from `Assets/manifest.json`, which
  the asset pipeline writes from the PNG files themselves.

If a number has to change, it changes in both places in the same commit. There is
no browser-only mechanic: anything that exists in the browser build is either
already in the Luau or is listed below as a known difference.

## Deliberate rendering differences

These are the only places where the two builds are allowed to look different, and
why.

### Darkness
The browser darkens the world with a canvas `multiply` composite. Roblox UI has no
multiply blend for frames, so the same darkness is a plain overlay tuned to land
on the same final value. The intent, the coverage and the timing are identical;
only the blending maths differs.

### Sprite flipping
The browser flips the player with a canvas transform. A Roblox ImageLabel cannot
be mirrored, and a negative `ImageRectSize` is not a flip. So the asset pipeline
bakes left-facing copies of both player sheets (`walk-left.png`, `idle-left.png`)
by mirroring each frame in place, preserving frame order. Same pixels, same
timing, no runtime flip.

### Scrolling credits
The browser feathered the clipped edge of the credits list with three stepped
bands so a half-cut line does not read as a bug. The Roblox version clips without
the feather. Cosmetic only.

### Font
The browser embeds Silkscreen (SIL OFL 1.1). Roblox has no Silkscreen; `Stage`
falls back to `Enum.Font.Code` at whole-pixel sizes until the font is uploaded as
a font family. This is a known gap, not a design decision.

## Collision

Collision is scripted against the solid boxes in `VillageLayout` rather than
relying on Workspace physics. The reason is that the game is a 2D side-scroller
drawn on a ScreenGui: there is no 3D world to stand on, so Workspace physics
would model something the player never sees. Scripting the collision against the
same data the browser uses is the only way both builds can promise the same
movement rules. `Workspace.FilteringEnabled` is on and StreamingEnabled is off
in the Rojo project for the same reason: this build does not need world streaming.

## Asset workflow

1. `python3 Tools/build_assets.py` — builds every sprite, the manifest, the
   browser font CSS and the browser manifest, from the verbatim source packs in
   `Assets/source/`.
2. `python3 Tools/gen_asset_sizes.py` — regenerates
   `ReplicatedStorage/LastLight/AssetSizes.lua` from the manifest. Roblox cannot
   measure an uploaded PNG, so the layout code needs these numbers to stand a
   house on the ground at its true height instead of squashing it into a box.
3. Upload each PNG in `Assets/sprites/` to Roblox (Creator Dashboard or Studio's
   asset manager), then paste each id into `AssetIds.images` as
   `rbxassetid://<id>`. Sheet frame sizes in `AssetIds.sheets` must match the
   uploaded PNG exactly; a wrong frame size is the usual cause of a "sliced"
   sprite.
4. Upload the audio and paste the ids into `AssetIds.sounds`. The music is by
   Pascal Belisle and its licence requires attribution in the experience
   description — see `docs/ASSET_LICENSES.md`.
5. Sync with Rojo and run.

The step-by-step version of steps 3 to 5, including which keys the ids belong in
and how to tell a missing upload from a bug, is in `docs/STATUS.md` under
"Roblox setup: uploading the sprite sheets".

Until step 3 is done the image ids are empty strings. Every loader checks for an
empty id and draws nothing, which is deliberate: a missing upload must look like a
missing piece, never like a placeholder that could be mistaken for finished art.

## Verification status

The Luau has never been run. Roblox Studio is not available in the environment
this port was written in, so nothing in `Roblox/` has been executed or seen
rendering. It is written, reviewed and internally consistent with the browser
build, but it is unproven until someone opens it in Studio. `docs/STATUS.md` says
the same thing, and it should stay that way until the build is actually run.
