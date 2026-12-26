# Development Roadmap

## Milestone 1 — Playable foundation
- [x] Rojo project layout
- [x] First-person camera lock
- [x] Server-validated raycast firing
- [x] Initial hit-zone injury states
- [x] Critical countdown and self-stabilization input
- [ ] Add proper weapon Tool, reload and ammo
- [ ] Add teammate treatment with proximity checks
- [ ] Add arm-specific weapon handling and leg movement animation
- [ ] Add test dummy and controlled test arena
- [ ] Playtest and fix edge cases

## Design rules
- Server owns damage, hit validation and injury state.
- Client owns camera, HUD and local visual effects.
- Hit zones are abstract gameplay tags; do not treat them as real-world anatomy.
- Keep effects readable and avoid making controls unusable.
