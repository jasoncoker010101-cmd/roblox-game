# Architecture

The project is a Rojo-synced Roblox game. Every file under `src/` maps directly
to an Instance, and `default.project.json` defines those mappings:

| Filesystem path | Roblox location |
| --- | --- |
| `src/ReplicatedStorage/Shooter/*.lua` | `ReplicatedStorage.Shooter` (ModuleScripts) |
| `src/ServerScriptService/*.server.lua` | `ServerScriptService` (Scripts) |
| `src/StarterPlayer/StarterPlayerScripts/*.client.lua` | `StarterPlayer.StarterPlayerScripts` (LocalScripts) |

`tests/` sits outside the mapped folders, so test code never ships into the
game.

## Layers

### Shared tuning: `ReplicatedStorage.Shooter.Config`

A single plain-data table of numbers, strings and booleans. It holds weapon
values, movement and camera tuning, viewmodel offsets, UI timings, VFX settings,
audio volumes and asset slots, and the six remote names. Modules and scripts
read from it instead of hard-coding constants, and the headless test suite can
require it because it contains no Roblox datatypes.

### Pure modules

Six modules contain no Instances or engine state, which makes them testable
outside Studio and keeps the runtime scripts small:

- `Spring.lua` — damped spring integrator with clamped substeps, used for camera
  crouch drop, recoil recovery and viewmodel smoothing. It clamps `dt`, refuses
  non-finite input and self-heals rather than producing NaN transforms.
- `CharacterState.lua` — pure function from input (move intent, sprint, crouch,
  aim, grounded) plus movement config to walk speed, FOV target, bob scale,
  camera drop and blend weights. Both the movement controller and any future
  consumer can ask the same function what the character state should look like.
- `HitZones.lua` — pure mapping from a hit part's name (with an optional
  per-part attribute override) to an abstract hit zone and its damage
  multiplier. Head, core, arm and leg only.
- `Validation.lua` — pure checks the server uses on every remote payload:
  finite numbers, finite vector components within a limit, vector length and
  near-unit direction vectors.
- `TwoBone.lua` — pure two-bone IK solver. Given shoulder, target, upper and
  lower arm lengths and a pole hint, it returns the elbow position. It clamps
  unreachable targets instead of stretching and returns nil for degenerate
  input.
- `Footstep.lua` — pure footstep cadence and dynamics resolver. Given movement
  state, speed and groundedness it returns the step interval, volume, pitch
  range and sample name, or nothing when the character should be silent. It also
  resolves landing impacts from fall speed. Keeping this out of the audio script
  means cadence rules are covered by the headless tests instead of needing ears.

### Server

- `Bootstrap.server.lua` — creates the remotes named in `Config.Remotes` and
  owns all authoritative gameplay: fire cadence, magazine and reserve ammo,
  reload timing, raycast hit resolution through `HitZones`, damage and injury
  state, critical bleedout, and respawn refill. It validates every incoming
  payload with `Validation.lua` before using it.
- `ModernTrainingFacility.server.lua` — builds the map once, guarded by a
  `FacilityVersion` attribute so a rebuild cannot duplicate geometry. Also sets
  Lighting, Atmosphere, ColorCorrection and Bloom.
- `Interactables.server.lua` — finds parts tagged `FacilityDoor` through
  CollectionService, wires their `ProximityPrompt` (keyboard, gamepad and touch
  all work through one prompt) and animates the door panels with a cancellable
  tween. It re-checks player distance on the server before moving anything and
  tears down connections when a door is removed.

### Client

Six LocalScripts, each with one job. They never require each other and never
share module state; they communicate through attributes on the local Player and
on the character, so load order does not matter and there is no require-cache
ordering assumption.

- `Client.client.lua` — input, firing intent, the local ammo mirror, hit
  feedback attributes, injury screen feedback and the touch button set. Firing
  is throttled by `Config.Weapon.FireCooldown`; the server re-validates cadence.
- `Movement.client.lua` — asks `CharacterState` for the current movement
  solution, applies walk speed and camera FOV, runs the spring-damped crouch
  drop, applies clamped head bob, publishes `IsSprinting` / `IsCrouching`, and
  resets everything on respawn. It also owns camera mode: classic third person
  while in the lobby, locked first person once the server replicates `Deployed`,
  so the presentation cannot activate early.
- `Viewmodel.client.lua` — builds the weapon, clones the player's avatar arms,
  poses them with `TwoBone`, blends stance offsets, drives recoil and reload
  choreography, and draws tracers and muzzle flashes from the shot effect
  remote.
- `HUD.client.lua` — builds the interface, scales it to the viewport, and
  refreshes readouts from attributes at a capped rate.
- `Audio.client.lua` — the sound group hierarchy, ambient bed and machinery loop,
  footstep and landing playback resolved through `Footstep`, pooled one-shots for
  the weapon and feedback cues, and ambience ducking on the critical state. All of
  it is driven by attribute changes rather than polling.
- `Lobby.client.lua` — the operations terminal, its responsive layout, the
  deployment request and the teardown that follows a confirmed deployment. It
  reads deployment state from the server and never decides that deployment
  succeeded on its own.

## Client/server contract

### RemoteEvents

All six exist in `ReplicatedStorage` and are named by `Config.Remotes`.

| Remote | Direction | Payload | Server behaviour |
| --- | --- | --- | --- |
| `Shoot` | client to server | `origin: Vector3`, `direction: Vector3` | Validates finite components and a near-unit direction, checks cadence, ammo and origin proximity to the shooter, raycasts, applies damage, replicates tracers |
| `Reload` | client to server | none | Validates that a reload is possible and not already running, then starts the timed reload |
| `Treat` | client to server | none | Self-stabilization during critical bleedout, rate limited |
| `WeaponState` | server to client | `{ Magazine, Reserve, Reloading, ReloadAt }` | Pushes authoritative ammo state after every change |
| `ShotFX` | server to all clients | `shooter: Player`, `startPos: Vector3`, `endPos: Vector3` | Cosmetic tracers and muzzle flash only, never used for hit detection |
| `HitFeedback` | server to client | `zoneName: string`, `kind: string` | Non-graphic hit confirmation for the shooter |

The client never sends damage, hit results or ammo counts. It sends intent, and
the server decides what happened.

### Attributes

Local-only presentation state lives on the local `Player` so the HUD, viewmodel
and audio scripts can read the same values without sharing module state:

| Attribute | Owner | Meaning |
| --- | --- | --- |
| `Magazine`, `Reserve` | client mirror of server state | Ammo readouts |
| `Reloading`, `ReloadStartedAt` | client | Reload state and the server clock time the reload began, used for the reload bar and weapon choreography |
| `IsAiming`, `IsSprinting`, `IsCrouching` | client | Presentation state for HUD, audio and viewmodel |
| `ShotTick`, `HitTick`, `HitKind` | client | Monotonic counters plus the hit category, so effects fire once per event instead of polling |

Replicated state lives on the character, set by the server: `Critical`,
`BleedoutAt`, `ArmImpaired`, `LegImpaired`, and per-part `HitZone` overrides.

## Deliberate decisions

- Attributes instead of a shared client module keep the six client scripts
  independent: no load-order coupling and no duplicated event connections.
- The server never sets `Humanoid.WalkSpeed` for leg impairment. The client
  movement controller owns speed, so applying it in both places would cause a
  per-frame tug of war. The server publishes the impairment attribute and the
  controller applies the multiplier.
- Doors use `ProximityPrompt` rather than custom input handling so the same code
  path serves keyboard, gamepad and touch. The server still re-checks distance.
- Performance: no per-frame allocations in the hot paths. Springs reuse vectors,
  the viewmodel reuses CFrames and poses only on render step, HUD text refreshes
  at 20 Hz while bars update per frame, and every connection is created once at
  startup rather than per frame or per respawn.
- Respawn is handled everywhere it matters: movement state, FOV, bob, crouch
  drop, weapon transform, recoil, reload choreography and audio state all reset
  when a new character appears.
