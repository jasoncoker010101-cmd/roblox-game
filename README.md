# Roblox Shooter

A first-person Roblox shooter prototype built with Luau and Rojo.

## Current prototype
- Locked first-person camera
- WASD movement and mouse-look using Roblox's default character controller
- Hold Shift to sprint
- Hold Left Ctrl or C to crouch
- Smooth crouch camera offset and sprint field-of-view feedback
- Server-authoritative raycast shooting
- Abstract hit zones and initial injury-state prototype

## Controls
| Input | Action |
| --- | --- |
| WASD | Move |
| Mouse | Look |
| Shift (hold) | Sprint |
| Left Ctrl or C (hold) | Crouch |
| Space | Jump |
| Left mouse | Fire (prototype) |

## Setup
1. Install Roblox Studio and Rojo: https://rojo.space/
2. Clone this repository.
3. Run `rojo serve default.project.json` from the project folder.
4. In Roblox Studio, connect the Rojo plugin to the local server.
5. Press Play to test.

The movement controller is in `src/StarterPlayer/StarterPlayerScripts/Movement.client.lua`.
This is an early prototype and must be playtested in Roblox Studio, including multiplayer and mobile.
Hit zones are abstract gameplay categories, not anatomical simulation.
