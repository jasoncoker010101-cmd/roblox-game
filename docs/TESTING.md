# Testing

This document separates what has actually been verified from what still needs a
real Roblox Studio session. Nothing below claims a Studio playtest that has not
happened.

## Verified automatically

These checks run outside Roblox and do not need Studio.

### Syntax and compilation

Every Luau file under `src/` compiles with the official Luau compiler:

```
for f in $(find src tests -name "*.lua"); do luau-compile --binary "$f" > /dev/null; done
```

This catches syntax errors, malformed table constructors and unbalanced blocks.
It does not catch engine API misuse, wrong Instance property names or missing
children at runtime.

### Headless unit tests

```
luau tests/run.luau
```

37 tests covering the pure modules:

- Configuration integrity: required sections exist, numeric tuning values are
  inside sane ranges, the aim FOV is narrower than the base FOV and the sprint
  FOV is wider, ammunition and reload values are positive, and every remote name
  in `Config.Remotes` is a non-empty distinct string (at least six). It also
  checks that every audio slot exists and is a string (so a missing slot is
  caught rather than silently ignored at runtime), that each mix group volume is
  between 0 and 1, and that the footstep tuning table keeps sprint faster than
  walk and crouch slower than walk.
- `Spring`: settles toward its target, never overshoots unreasonably, survives a
  large `dt`, and does not produce NaN when fed a non-finite target.
- `CharacterState`: crouch is slower than walk, sprint is faster than walk,
  impairment lowers speed, aim and sprint produce the expected FOV targets, bob
  scale responds to movement state, and missing input falls back safely.
- `HitZones`: head, core, arm and leg resolve from part names, hands and feet map
  to their limbs, an explicit attribute overrides the name, and unknown parts
  return a safe default.
- `Validation`: rejects NaN and infinity, rejects oversized vector components,
  accepts sane payloads, and enforces the near-unit direction check.
- `TwoBone`: returns an elbow for a reachable target, keeps bone lengths when the
  target is out of reach, handles a zero-length bone, and produces a finite
  result for a degenerate pole vector.
- `Footstep`: resolves a grounded, moving walk into the walk interval; keeps
  sprint faster than walk and crouch slower than both; never lets crouch inherit
  a sprint cadence; stretches the interval for an impaired or slowed walk and
  tightens it at high speed within the configured clamp; returns no step when the
  character is stationary or airborne, or when the movement input is missing;
  keeps volume and pitch inside sane bounds; and resolves landing impacts that
  scale with fall speed while ignoring small hops.

## Reviewed by inspection

These were checked by reading the code rather than running it, and are the most
likely places for a mistake to survive:

- Rojo path mapping: every script's extension matches the Instance it becomes,
  and `default.project.json` covers all three mapped folders.
- Remote payload validation on the server for each client-to-server call.
- No duplicate event connections: each connection is created once at startup,
  and character-scoped connections are cleaned up when the character is removed.
- Client/server split: no camera, input or viewmodel code in server scripts; no
  authoritative gameplay decisions in client scripts.
- Facility geometry: door openings are real gaps in wall segments, stair flights
  land on the walkway deck edge, the observation window band is an actual
  opening in the east wall, and all signage faces into the room.
- HUD layout: panels are anchored to their own corner with matching scale
  anchors, so scaling cannot drift them off screen.
- Lobby terminal stacking: every element is positioned bottom-up from measured
  pixel offsets and column widths derive from one another, so the headline,
  description, status rows and button cannot overlap or run past the panel edge
  at the widths the layout clamps to.
- Loading completion report: the final percentage is computed from the preload
  report rather than from elapsed time, so a failed or timed-out batch cannot
  display as fully loaded.
- Audio lifecycle: one-shot sounds come from bounded voice pools, character-scoped
  voices are stopped on respawn, and the ambience duck is always cleared, so
  repeated deaths cannot stack loops or leave the mix quiet.
- Camera ownership: the client sets camera mode from the server-replicated
  `Deployed` attribute and the server never writes `Humanoid.WalkSpeed`, so the
  two cannot fight over movement speed.

## Not verified — requires Roblox Studio

Everything below needs a real playtest and cannot be validated headlessly.

### Visual and environment
- Overall look of the facility, material choice, lighting balance and how the
  atmosphere reads in motion.
- Whether any prop intersects a wall, walkway or another prop in a way that
  reads badly.
- Door slide direction and speed feel, and whether the prompt is easy to find.
- Whether every doorway and stair is genuinely walkable end to end.
- Sign legibility at distance and in the actual lighting.

### Animation and viewmodel
- Whether the arm IK poses look natural at all camera angles, and whether
  shoulders or forearms stretch in extreme aim poses.
- Weapon placement relative to the camera, muzzle alignment with tracers, and
  whether any part clips the camera while sprinting or reloading.
- Recoil, sway and reload choreography timing feel.
- Head bob comfort: the current values are deliberately restrained but comfort
  is subjective and must be tuned by playing.
- Crouch transition feel through the spring-damped camera drop.

### Gameplay and networking
- Hit registration against real characters, including the hit-zone split.
- Reload timing consistency between client prediction and server authority.
- Multiplayer: whether other players' tracers and muzzle flashes look right, and
  whether two players using doors at once behave.
- Respawn: camera position, weapon visibility, ammo refill, HUD reset, impairment
  clearing and audio state after dying and respawning repeatedly.
- Injury states: critical bleedout countdown accuracy, self-stabilization, and
  whether leg impairment speed feels correct.

### Layout and platform
- Mobile layout: whether touch buttons avoid the HUD panels and stay reachable,
  and whether the HUD scales sensibly on a phone.
- High-resolution and ultrawide displays, and window resizing while playing.
- Gamepad navigation, especially door prompts and the reload input.

## Suggested Studio checklist

1. Press Play, confirm the loading screen shows, the character spawns in the
   lobby, and the terminal reports deployment success only after the server
   confirms it. Then confirm the deployed character stands on the facility pad
   with a stable first-person camera and a visible weapon.
2. Walk, sprint, crouch, jump and stop; confirm no camera snap, no drift, no
   rising off the floor and a smooth return to idle.
3. Aim, fire a full magazine, reload, and confirm the ammo panel, reload bar and
   audio-free feedback all agree with the server.
4. Walk each walkway end to end and use each staircase; confirm railings block
   falls and stairs are climbable.
5. Open and close all three security doors with the prompt; confirm the server
   refuses activation from far away.
6. Die and respawn several times; confirm camera, weapon, HUD and ammo all reset.
7. Run a two-player local server and repeat firing, doors and respawn.
8. Test in the Device Emulator on a phone size and confirm the HUD, the lobby
   terminal and the touch buttons stay on screen and readable.
9. Join with a throttled connection and confirm the loading screen still exits,
   and that it reports unavailable content instead of claiming a full load.
