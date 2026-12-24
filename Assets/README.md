# THE LAST LIGHT — Art Assets

This folder tracks approved, artist-made pixel-art resources for the Roblox project.

## Rules

- No AI-generated artwork or AI-made pixel-art mockups.
- Prefer CC0 1.0 assets that explicitly permit commercial use and modification.
- Keep each asset pack's original license/source information alongside the files when downloaded.
- Do not mix packs blindly: check pixel scale, palette, perspective, and animation style before using them together.
- These are source assets, not Roblox-ready sprites automatically. They still need importing, slicing, and testing in Studio.

## Verified CC0 candidates

### Player movement prototype — Pixel Art Platformer Character
- Creator: pixelgearz
- Source: https://pixelgearz.itch.io/pixel-art-platformer-character
- License: CC0 1.0 Universal; commercial use and modification permitted; attribution optional.
- Creator states no generative AI was used.
- Listed animations: idle (4 frames), run (5), jump (1), fall (1), wallslide (4), climb (2), dash (1), hit (7), death (1).
- Download listed by creator: `Platformer Character.zip` (5.2 kB).
- Status: approved as a temporary movement prototype only. It is a 16px character and is not the final designed protagonist.

### Forest environment — FREE Pixel Art Woods Tileset and Background
- Creator: karsiori
- Source: https://karsiori.itch.io/woods-tileset-and-background
- License: CC0 1.0 Universal; commercial use and modification permitted; attribution optional.
- Creator states no generative AI was used.
- Listed contents: seven 512x288 background layers, 86 32x32 tiles, and 16 decorative elements.
- Download listed by creator: `Pixel Art Tiles and Backgrounds - Woods.zip` (111 kB).
- Status: approved candidate for forest prototyping; palette/style compatibility still needs an in-game check.

### Dark forest environment — Dark Forest Platform Pack
- Creator: Atari Boy
- Source: https://atari-boy.itch.io/dark-forest-platform-pack
- License: CC0 1.0 Universal; commercial use and modification permitted; attribution optional.
- Creator states no generative AI was used.
- Listed contents: 16x16 tileset, three backgrounds, animated chest (six frames/states), and a cut-sign animation.
- Download listed by creator: `Dark Forest Tileset.zip` (222 kB).
- Status: approved candidate for a separate dark-forest prototype. Its 16x16 scale differs from the 32x32 woods pack, so do not combine until scale and palette are reconciled.

## Still required — custom original art

The following should be commissioned or drawn as original artist-made pixel art, with written permission or CC0/public-domain licensing before inclusion:

- Final protagonist with full-body idle, walk, run, jump, fall, land, climb, interact, lantern-use, and sit animations.
- The child character: sitting/drawing loop, drawing-hand movement, subtle idle/head movement, and humming pose/loop.
- NPCs, creatures, props, lantern effects, reality-shift effects, UI icons, and region-specific tiles.
- Matching tilesets and backgrounds for the village, archives, coast, and city.

No custom character or child animation is represented as already included.

## Import checklist

1. Download each pack from its creator page.
2. Keep the original ZIP and license/readme in the project archive.
3. Extract PNGs without recompressing them.
4. Inspect frame dimensions and sprite-sheet layout before slicing.
5. Import into Roblox Studio and preserve crisp pixels (avoid smoothing/resampling).
6. Test animation timing, transparency, and visual scale in the actual camera.
7. Record the final asset filename and source/license in this file before shipping.

**Important:** this repository entry records verified sources and intended use. The original ZIP/PNG binaries have not yet been downloaded or committed here.
