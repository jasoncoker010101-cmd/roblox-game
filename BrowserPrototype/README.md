# THE LAST LIGHT — Browser Prototype

This folder contains the first browser-playable part of the project: the title menu.

## Run it

No build step or package installation is needed.

- Open `index.html` in a modern browser, or
- From the repository root, run `python -m http.server 8000 -d BrowserPrototype` and visit `http://localhost:8000`.

## Included in menu prototype 0.1.0

- Main title screen with Begin Journey, Continue, Settings, and Credits.
- Settings screen with live menu-brightness control and reduced-motion toggle.
- Credits screen.
- Begin Journey currently opens a clearly marked placeholder screen; the playable village has not been built yet.
- Continue is intentionally disabled until a save system exists.
- Responsive layout, keyboard Escape navigation, visible keyboard focus, and reduced-motion support.
- No external art, image packs, font downloads, or JavaScript libraries are required.

## Art and Roblox compatibility

The menu uses CSS for abstract atmosphere and layout only. It does not pretend to be final pixel-art environment artwork. Character sprites, tiles, animations, and other game art will come from the approved artist-made asset packs or original artist-made work recorded in `../Assets/README.md`.

This browser menu is a visual and interaction prototype, not a Roblox runtime. When porting it:
- Recreate the layout with Roblox `ScreenGui`, `Frame`, `TextLabel`, and `TextButton` objects.
- Map the menu navigation to Luau functions and Roblox UI events.
- Map accessibility and visual settings to Roblox-supported settings.
- Keep the same labels, spacing, color values, and menu flow where they work on Roblox screen sizes.
- Do not copy browser DOM or CSS code into Roblox; Roblox uses Luau and its own UI system.

## Current limitations

No player controller, world scene, lantern interaction, save system, or game audio is connected yet. The next playable milestone is a small village test area with character movement and the Memory Lantern.
