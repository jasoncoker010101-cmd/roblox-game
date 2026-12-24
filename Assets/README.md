# THE LAST LIGHT — art assets

Everything the game draws to the screen comes from this folder, and everything
here is either a licensed artist's work or original art made for this project.

The rules this folder is held to: no AI-generated artwork, no AI images with a
pixel filter, no smooth gradients pretending to be pixel art, no mixed packs left
at their native palettes, and no geometric placeholders shipped as final art.

## Structure

```
Assets/
  source/       the original downloaded archives, kept verbatim and never edited
  sprites/      the built sprites the game actually loads
    env/        sky, city layers, ground, grass, houses, props
    player/     the player's idle and walk sheets, plus baked left-facing mirrors
    props/      the lighthouse, and the two colourways of the chalk drawing
  audio/        the music loop and the lantern cue
  fonts/        Silkscreen webfont files
  licenses/     the licence texts and readme notes that shipped with the packs
  manifest.json GENERATED - sheets, env layers and real pixel sizes
```

`Assets/source/` is the record of what was actually downloaded, so any built
sprite can be traced back to the file it came from.

## How sprites are built

Nothing in `sprites/` is hand-edited. `Tools/build_assets.py` builds all of it
from `source/` and writes `manifest.json` at the same time:

- `dusk_grade()` and `dusk_silhouette()` fold every pack into the one evening
  palette the game uses, so three different artists' work reads as one world.
- The parallax city is drawn once, hazed at the top and dissolved at its right
  edge; a separate mirrored strip (`env/city-tile.png`) exists because the raw
  layer does not repeat cleanly and showed a hard vertical seam when the street
  scrolled.
- The lighthouse is assembled from Gothicvania tiles (`Tools/build_lighthouse.py`).
- The children's walk set is repacked into uniform cells and baked in a dusk
  colourway for the opening scene.
- Left-facing copies of the player sheets are baked by mirroring each frame,
  because Roblox cannot flip an ImageLabel.
- The child's chalk drawing is authored pixel by pixel here, in two colourways.

Run `python3 Tools/build_assets.py` after changing anything in `source/`, then
`python3 Tools/gen_asset_sizes.py` so the Roblox layout gets the new sizes.

## Provenance and licensing

Sources, licences, what was changed, and which attribution is required are
recorded per asset in `docs/ASSET_LICENSES.md`. The short version:

| Asset | Creator | Licence | Attribution |
| --- | --- | --- | --- |
| Gothicvania Town | Luis Zuno (ansimuz) | CC0 1.0 | not required, credited anyway |
| Country Side Platform | ansimuz | CC0 1.0 | not required, credited anyway |
| Forest Boy | patvanmackelberg | CC0 1.0 | not required, credited anyway |
| Silkscreen | Jason Kottke | SIL OFL 1.1 | licence retained in `licenses/` |
| rpg_village02 | Pascal Belisle | free use with credit | required, credited in game |
| Chalk drawing | original, this project | project's own | n/a |

Every adopted asset was checked for its actual licence, commercial-use and
modification permissions, redistribution permission, required attribution, and
the real contents of its sprite sheet — frame counts and cell sizes verified
against the files, not against a description. Keep doing that; a pack that looks
CC0 in a search result is not evidence.
