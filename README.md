# Roblox Shooter

A first-person Roblox shooter prototype built with Luau and Rojo: a modern
industrial training facility, a camera-locked pulse carbine viewmodel, smooth
movement animation, a restrained HUD and server-authoritative shooting.

Everything in `src/` is plain Luau synced by Rojo. There are no compiled models
or binary assets in the repository, so a fresh clone builds the whole game from
scripts.

## Features

### Loading and lobby
- ReplicatedFirst loading screen that replaces the default Roblox screen, with a progress
  indicator driven by real preload counts and bounded asset preloading
- Honest completion reporting: the screen only states that content is fully loaded when
  every preload actually completed, and otherwise reports what was unavailable
- Minimum visible time so a fast join does not flash a half-drawn screen, and full cleanup
  afterwards
- Modern operations-center lobby with architectural panels, console banks, a sealed front
  wall and restrained accent lighting
- Walkable lobby with a classic third-person camera, so the room can be inspected before
  committing to a deployment
- Bottom-left operations terminal instead of a full-screen overlay, so the lobby stays
  visible while the briefing is read, with a compact layout for small screens
- Deployment only reports success after the server confirms it, and the server remains the
  owner of the teleport and respawn location
- Players begin in the lobby; deployment moves them to the training facility, locks the
  camera to first person and sets the facility as their respawn point
- Firing, aiming, reloading, the HUD, touch controls and the viewmodel all stay inactive
  until deployment is confirmed

### Movement and camera
- Classic third-person camera in the lobby, locked to first person on deployment, with
  Roblox's default character controller underneath
- Hold Shift to sprint, hold Left Ctrl or C to crouch, Space to jump
- Walk, sprint and crouch speeds solved in one place, blended so state changes
  never snap
- Smooth sprint field-of-view widening and aim field-of-view narrowing
- Spring-damped crouch camera drop instead of a hard camera step
- Motion-scaled head bob, clamped so it can never throw off aim, and disabled
  while airborne
- Impairment state lowers movement speed without fighting the server, with the client as
  the single owner of walk speed
- Crouch drop, bob and FOV all reset cleanly on respawn

### Weapon and viewmodel
- Detailed pulse-carbine built from 25 parts: receiver, barrel shroud, rail,
  vents, energy cell, charging bolt and muzzle assembly
- First-person arms cloned from the player's own avatar limbs so the silhouette
  matches the character, rigged into the viewmodel with two-bone IK
- Per-bone IK posing that keeps upper arm, forearm and hand connected instead of
  drifting apart
- Blended idle sway, movement bob, sprint carry, aim stabilization and reload pose
  offsets, with separate sway scaling for crouched and aiming stances
- Hand orientation derived from the forearm direction, so the wrist reads as a grip
  instead of a hand snapped to the weapon's rotation
- Layered recoil that recovers instead of snapping back
- Timed reload choreography: weapon dip, cell release, eject, support-hand
  reach, cell return and recovery
- Camera clearance clamp so the weapon cannot clip through the camera
- Weapon hides on death and resets on respawn

### Combat
- Hold left mouse to fire; the server validates cadence, ammo and raycast hits
- Abstract hit zones (head, core, arm, leg) resolved from part names and
  optional per-part attributes
- Server-managed magazine and reserve ammunition with validated reload timing
- Critical bleedout countdown with self-stabilization, plus arm and leg
  impairment states
- Cosmetic tracers and muzzle flashes replicated to other players
- Non-graphic hit confirmation marker

### Environment
- Generated modern industrial training facility: sealed shell with real door
  openings, structural columns, roof beams, cable trays and conduit runs
- Service walkways on both long walls with railings, stair access and deck
  brackets
- Observation room behind the east wall with a real glazed window band, console
  desks and monitor banks
- West storage room with racking, partition wall and its own security door
- Three sliding security doors driven by ProximityPrompts, so keyboard, gamepad
  and touch all work, with server-side distance re-validation
- Exterior vestibules, cover crates, barrels, pipes, vent ducts with dust
  emitters, floor lane guides, hazard stripes and signage
- Cool industrial lighting with ceiling fixtures, warm accent lights,
  atmosphere, bloom and colour correction

### Interface
- Weapon status panel with magazine, reserve and a reload progress bar
- Health and integrity panel that responds to injury state
- Critical-state banner with a readable countdown and progress bar
- Impairment chips for arm and leg state
- Four-tick crosshair that opens with movement and tightens when aiming
- HUD hidden entirely until deployment, so the lobby shows only the operations terminal
- Abstract hit marker, low-health vignette and controlled state feedback
- Layout scales with viewport size so panels stay on screen on phones and
  high-resolution displays
- Touch controls for fire, aim, reload, stabilize, sprint and crouch

## Controls

| Input | Action |
| --- | --- |
| WASD | Move |
| Mouse | Look |
| Shift (hold) | Sprint |
| Left Ctrl or C (hold) | Crouch |
| Space | Jump |
| Left mouse (hold) | Fire |
| Right mouse (hold) | Aim down sights |
| R | Reload |
| G | Self-stabilize during critical status |
| E | Open or close a security door |

## Setup

1. Install Roblox Studio and Rojo: https://rojo.space/
2. Clone this repository.
3. Run `rojo serve default.project.json` from the project folder.
4. In Roblox Studio, connect the Rojo plugin to the local server.
5. Press Play to test. Players should first see the loading screen, then spawn in the operations lobby. Select **ENTER TRAINING** to move to Sector A.

## Project layout

| Path | Purpose |
| --- | --- |
| `src/ReplicatedStorage/Shooter/Config.lua` | Single source of truth for tuning values, remote names and asset slots |
| `src/ReplicatedStorage/Shooter/Spring.lua` | Damped spring used for camera and recoil smoothing |
| `src/ReplicatedStorage/Shooter/CharacterState.lua` | Pure movement/camera state solver |
| `src/ReplicatedStorage/Shooter/HitZones.lua` | Pure hit-zone resolution |
| `src/ReplicatedStorage/Shooter/Validation.lua` | Pure server-side input validation helpers |
| `src/ReplicatedStorage/Shooter/TwoBone.lua` | Pure two-bone IK solver used by the viewmodel |
| `src/ReplicatedStorage/Shooter/Footstep.lua` | Pure footstep cadence and landing resolver |
| `src/ServerScriptService/Bootstrap.server.lua` | Remotes, authoritative shooting, ammo, injury and respawn |
| `src/ReplicatedFirst/Loading.client.lua` | Preloads content and displays the join loading screen |
| `src/ServerScriptService/Lobby.server.lua` | Builds the operations lobby and validates deployment |
| `src/StarterPlayer/StarterPlayerScripts/Lobby.client.lua` | Lobby interface and deployment request |
| `src/ServerScriptService/ModernTrainingFacility.server.lua` | Builds the facility, lighting and signage |
| `src/ServerScriptService/Interactables.server.lua` | Wires security door prompts and animation |
| `src/StarterPlayer/StarterPlayerScripts/Client.client.lua` | Input, firing intent, ammo mirror, touch controls |
| `src/StarterPlayer/StarterPlayerScripts/Movement.client.lua` | Movement speeds, FOV, camera bob and crouch drop |
| `src/StarterPlayer/StarterPlayerScripts/Viewmodel.client.lua` | Weapon viewmodel, arm IK, recoil and reload animation |
| `src/StarterPlayer/StarterPlayerScripts/HUD.client.lua` | HUD layout and readouts |
| `src/StarterPlayer/StarterPlayerScripts/Audio.client.lua` | Ambient bed, footsteps and feedback sounds |
| `tests/run.luau` | Headless tests for the pure modules |

The client owns camera, input, presentation, HUD and local effects. The server
owns ammunition, reload timing, damage, hit validation and injury state. The two
sides talk through six validated RemoteEvents and a small set of replicated
attributes, documented in `docs/ARCHITECTURE.md`.

## Audio

No audio assets ship with this repository. Every sound id in
`Config.Audio.SoundIds` is an empty string, and the audio system stays silent
instead of requesting a missing asset.

The routing and timing are complete around those empty slots: a master group with
separate ambience, footsteps, interface, weapon, hit-feedback and reserved
critical groups, pooled one-shots so rapid fire cannot clip, material-aware
footsteps whose cadence follows real speed, landing impacts scaled by fall
speed, and ambience that ducks during the critical state. Supplying licensed ids
is the only change needed to make the game audible. Licensed asset slots,
licensing requirements and the documentation table to fill in are described in
`docs/AUDIO.md`.

## Testing status

- All Luau source files compile cleanly with the Luau compiler.
- 37 headless tests pass for the pure modules (configuration integrity, spring
  behaviour, movement state solving, hit zones, validation, two-bone IK and
  footstep cadence).
- Nothing here has been played in Roblox Studio yet. Visual quality, animation
  feel, camera behaviour, multiplayer, respawning and mobile layout all still
  need a real Studio playtest. `docs/TESTING.md` lists exactly what is verified,
  what is not, and how to check it.

Hit zones are abstract gameplay categories, not anatomical simulation. Rounds
are cosmetic tracers; the server raycast is authoritative for hits.
