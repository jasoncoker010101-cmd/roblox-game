# THE LAST LIGHT — browser prototype

This is the test harness for THE LAST LIGHT. It exists to prove the art, the
animation timing and the rules before they are rebuilt in Roblox. It is not the
shipping engine, and nothing here should be treated as the final runtime.

## Run it

- Open `index.html` in a modern browser, or
- From the repository root: `python3 -m http.server 8000` and visit
  `http://localhost:8000/BrowserPrototype/index.html`.

Serve it over HTTP rather than opening the file directly: the build loads a
manifest, sprite sheets and audio, and `file://` blocks some of that.

## What is in it

- **The opening lighthouse menu.** An eleven-beat scene that plays out over about
  twelve seconds, then becomes interactive. The menu is part of the world — the
  skyline, ridge, grass and lighthouse the animation played in — with selection
  shown as a pool of lantern light, not a panel.
- **Settings and credits.** Both are real screens: Reduced Motion and Music
  actually change behaviour, and the credits carry the attribution the music
  licence requires. Arrow keys move, Enter confirms, Escape returns, and pointer
  or touch works too.
- **The Hollow Village, first playable block.** Walk a street with camera lead,
  toggle the Memory Lantern between The Forgotten and The Remembered, recharge at
  the street lamp, and examine the child's chalk drawing on the wall.

## Art

All of it is genuine artist-made pixel art, graded into one dusk palette by
`Tools/build_assets.py`:

- Gothicvania Town by ansimuz (CC0)
- Country Side Platform by ansimuz (CC0)
- Forest Boy by patvanmackelberg (CC0)
- Silkscreen by Jason Kottke (SIL OFL 1.1), embedded as base64

The chalk drawing is original pixel art authored in the build pipeline. No
AI-generated art, no filtered images, no geometric placeholders.

Licences, sources, changes and attribution: `docs/ASSET_LICENSES.md`.
Palette, resolution, scale and composition rules: `docs/ART_DIRECTION.md`.
What is tested and what is not: `docs/STATUS.md`.

## Layout

```
index.html
css/game.css            page shell, canvas presentation
css/fonts.css           GENERATED - embedded Silkscreen
js/engine.js            canvas, input, sprite and text drawing helpers
js/manifest.data.js     GENERATED - asset manifest for the browser
js/menu.js              the opening lighthouse scene and its menu
js/village.js           the Hollow Village scene
js/main.js              boot, settings persistence, scene handover
```

Generated files come from `Tools/build_assets.py`; do not hand-edit them.

## Known gaps

- The protagonist and the children are sourced stand-ins, not the commissioned
  character designs.
- The child drawing scene, the field cinematic and the save system are not built.
- Continue is deliberately disabled and says so rather than silently doing
  nothing.

## Roblox

The shipping build is the Roblox project in `../Roblox/`. How the two builds are
kept aligned, and the few places they deliberately differ, is documented in
`docs/ROBLOX_PORT_NOTES.md`.
