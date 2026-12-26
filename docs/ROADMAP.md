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

## Milestone 2 — Combat foundation
- [ ] Proper weapon Tool, reload and ammo
- [ ] Server-validated firing and hit detection
- [ ] Test dummy and controlled test arena

## Milestone 3 — Injury and team systems
- [ ] Abstract hit-zone injury states
- [ ] Arm-specific weapon handling and leg movement effects
- [ ] Critical countdown and stabilization
- [ ] Teammate treatment with proximity checks

## Design rules
- Server owns damage, hit validation and injury state.
- Client owns camera, input presentation, HUD and local visual effects.
- Hit zones are abstract gameplay tags, not real-world anatomical simulation.
- Keep effects readable and avoid making controls unusable.
