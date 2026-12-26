# Roblox Shooter

A first-person Roblox shooter prototype built with Luau and Rojo.

## Current prototype
- Locked first-person camera
- WASD movement and mouse-look using Roblox's default character controller
- Hold Shift to sprint
- Hold Left Ctrl or C to crouch
- Smooth crouch camera offset and sprint field-of-view feedback
- First-person fictional pulse-carbine model with cloned avatar arms and hands
- Stable viewmodel positioning; recoil moves the weapon model without repeatedly modifying the camera
- Hold left mouse to fire; the server validates fire cadence, ammo and raycast hits
- Visible moving pulse-round tracers and muzzle flashes, replicated to other players
- Right mouse to aim down sights
- R to reload
- Server-managed magazine and reserve ammunition
- Abstract hit-zone and injury-state prototype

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

## Setup
1. Install Roblox Studio and Rojo: https://rojo.space/
2. Clone this repository.
3. Run `rojo serve default.project.json` from the project folder.
4. In Roblox Studio, connect the Rojo plugin to the local server.
5. Press Play to test.

The movement controller is in `src/StarterPlayer/StarterPlayerScripts/Movement.client.lua`.
The first-person weapon, avatar hands, visible shot effects and HUD are in `src/StarterPlayer/StarterPlayerScripts/Client.client.lua`.
Server-owned ammunition, reloading, raycast hit validation, damage and replicated shot effects are in `src/ServerScriptService/Bootstrap.server.lua`.

The visible rounds are cosmetic tracers. The server raycast remains authoritative for hits. This is an early prototype and the updated weapon and hand positioning still need to be playtested in Roblox Studio, including multiplayer and respawning. Hit zones are abstract gameplay categories, not anatomical simulation.
