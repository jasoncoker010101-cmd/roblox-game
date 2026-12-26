# Roblox Shooter

A first-person Roblox tactical shooter prototype built with Luau and Rojo.

## Current prototype
- First-person camera lock
- Server-authoritative raycast shooting
- Abstract hit zones: Head, Core, Arm, Leg, Critical
- Impairment states for arms and legs
- Critical injury countdown and stabilization item
- First-person blur/vignette-style HUD feedback

## Setup
1. Install Roblox Studio and Rojo: https://rojo.space/
2. Clone this repository.
3. Run `rojo serve default.project.json` from the project folder.
4. In Roblox Studio, connect the Rojo plugin to the local server.
5. Press Play to test.

This is a prototype. Hit zones are game-design categories, not anatomical simulation. Tune balance in `src/ReplicatedStorage/Shooter/Config.lua`.
