# Development Roadmap

Status reflects what is implemented in code versus what has been verified in
Roblox Studio. See `docs/TESTING.md` for the exact split.

## Milestone 1 — Movement foundation
- [x] Rojo project layout
- [x] Locked first-person camera
- [x] Basic WASD and mouse-look via Roblox character controls
- [x] Hold-to-sprint
- [x] Hold-to-crouch
- [x] Smooth crouch camera offset and sprint FOV feedback
- [x] Generate a modern industrial arena environment with lighting and architectural set dressing
- [x] Mobile sprint/crouch touch controls
- [x] Shared movement state solver so speeds, FOV and bob stay consistent
- [x] Spring-damped crouch camera drop instead of a camera step
- [x] Clamped head bob that cannot throw off aim and disables while airborne
- [ ] Studio playtest of movement, camera behaviour and respawning
- [ ] Tune speeds, camera offsets and bob comfort in Studio
- [ ] Add authored character movement animations (procedural camera presentation is implemented)
- [ ] Replace environment block geometry with licensed, authored mesh assets after asset/license review

## Milestone 2 — Weapon foundation
- [x] First-person weapon viewmodel
- [x] Aim-down-sights input and camera FOV transition
- [x] Firing input and server-side raycast hit validation
- [x] Server-managed magazine and reserve ammo
- [x] Reload input and server-managed reload timing
- [x] Detailed pulse-carbine geometry and first-person movement/aim presentation
- [x] Timed reload phases and support-hand reach animation
- [x] Avatar-derived arms posed with two-bone IK so limbs stay connected
- [x] Camera clearance clamp so the weapon cannot clip the camera
- [x] Recoil on a recovering spring instead of a snap back
- [ ] Studio playtest of firing, reload timing, arm alignment and respawning
- [ ] Replace procedural geometry with a custom authored weapon asset
- [ ] Add a test dummy and controlled test area

## Milestone 3 — Injury and team systems
- [x] Abstract hit-zone injury states
- [x] Arm-specific weapon handling and leg movement effects
- [x] Critical countdown and self-stabilization
- [ ] Teammate treatment with proximity checks
- [ ] Multiplayer validation and balance

## Milestone 4 — Presentation and interface
- [x] Server-authoritative ammo, reload and shot feedback replicated to all clients
- [x] Hit-zone aware, non-graphic hit confirmation
- [x] HUD with ammo, reserve, reload bar, health, critical countdown and impairment state
- [x] Viewport-scaled HUD layout for phone and high-resolution displays
- [x] Touch controls for fire, aim, reload, stabilize, sprint and crouch
- [x] Environmental dust emitters, lighting, atmosphere and restrained post-processing
- [x] Audio system structure: sound groups, ambience, state-driven footsteps, weapon and UI feedback
- [ ] Supply and document licensed audio assets (slots are empty by design; see `docs/AUDIO.md`)
- [ ] Studio playtest of HUD readability, mobile layout and audio mix

## Milestone 5 — Quality and tooling
- [x] Central tuning configuration instead of scattered constants
- [x] Pure modules for spring, movement state, hit zones, validation and IK
- [x] Headless test suite for the pure modules
- [x] Syntax validation of every Luau source file
- [x] Architecture, testing, audio and animation documentation
- [ ] Automated checks in CI
- [ ] Studio-driven regression checklist before each release

## Design rules
- Server owns ammunition, reload timing, damage, hit validation and injury state.
- Client owns camera, input presentation, HUD, viewmodel and local visual effects.
- Hit zones are abstract gameplay tags, not real-world anatomical simulation.
- Keep effects readable and avoid making controls unusable.
- New systems remain prototypes until tested in Roblox Studio.
- Never fabricate asset ids: empty asset slots stay inert and are documented instead.
