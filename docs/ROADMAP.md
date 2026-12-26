# Development Roadmap

## Milestone 1 — Movement foundation
- [x] Rojo project layout
- [x] Locked first-person camera
- [x] Basic WASD and mouse-look via Roblox character controls
- [x] Hold-to-sprint
- [x] Hold-to-crouch
- [x] Smooth crouch camera offset and sprint FOV feedback
- [ ] Playtest movement, camera behavior and respawning in Studio
- [ ] Tune speeds and camera offsets
- [ ] Add mobile sprint/crouch controls
- [ ] Add custom movement animations
- [x] Generate a modern industrial arena environment with lighting and architectural set dressing
- [ ] Replace environment block geometry with licensed, authored mesh assets after asset/license review

## Milestone 2 — Weapon foundation
- [x] Local placeholder first-person weapon model
- [x] Aim-down-sights input and camera FOV transition
- [x] Firing input and server-side raycast hit validation
- [x] Server-managed magazine and reserve ammo
- [x] Reload input and server-managed reload timing
- [ ] Studio playtest for firing, ammo, reload and respawning
- [ ] Add test dummy and controlled test area
- [x] Tune camera-locked viewmodel placement and layered recoil feedback
- [x] Add detailed pulse-carbine geometry and first-person movement/aim presentation
- [x] Add timed reload phases and support-hand reach animation
- [ ] Studio playtest firing, reload timing, hand alignment and respawning
- [ ] Replace procedural geometry with a custom authored weapon asset

## Milestone 3 — Injury and team systems
- [x] Abstract hit-zone injury states (initial prototype)
- [ ] Arm-specific weapon handling and leg movement effects
- [x] Critical countdown and self-stabilization (initial prototype)
- [ ] Teammate treatment with proximity checks
- [ ] Multiplayer validation and balance

## Design rules
- Server owns ammunition, reload timing, damage, hit validation and injury state.
- Client owns camera, input presentation, HUD, viewmodel and local visual effects.
- Hit zones are abstract gameplay tags, not real-world anatomical simulation.
- Keep effects readable and avoid making controls unusable.
- New systems remain prototypes until tested in Roblox Studio.
