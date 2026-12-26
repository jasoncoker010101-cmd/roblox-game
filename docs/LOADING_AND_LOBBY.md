# Loading and lobby

## Join sequence

1. `ReplicatedFirst/Loading.client.lua` removes the default Roblox loading screen and displays the project's own UI.
2. The loading script waits for `game.Loaded`, collects content-bearing instances, and calls `ContentProvider:PreloadAsync`.
3. Preloading has a 22-second upper bound. Missing or slow optional content does not leave the player stuck on the loading screen.
4. The player then enters the Operations Center lobby.
5. The lobby interface asks the player to select **ENTER TRAINING**.
6. The server validates the request, moves the character to the facility spawn, and changes the player's respawn location to the facility.

## Safety and reliability

- The client requests deployment; the server owns the actual teleport and deployment state.
- The server checks that the character and facility spawn exist before accepting deployment.
- The lobby remains the respawn location until deployment succeeds.
- The character's movement controller and first-person viewmodel remain inactive until the server replicates `Deployed = true`.
- If a player dies after deployment, the facility remains their respawn location.
- The loading screen reports when optional content is unavailable and continues instead of blocking forever.

## Current asset status

The lobby and loading screen use built-in Roblox UI, materials, and generated architectural parts. No third-party mesh, image, sound, or animation IDs are fabricated. The current repository still has empty audio and authored-animation asset slots; those require verified, licensed Roblox assets before they can be populated.

## Studio checks still required

- Confirm the loading screen appears before the lobby UI.
- Confirm the loading screen closes if an optional asset cannot preload.
- Confirm a new player spawns in the lobby and can move the camera normally.
- Confirm the character cannot move or trigger gameplay actions before deployment.
- Confirm ENTER TRAINING moves the player to Sector A.
- Confirm respawn after deployment returns the player to the facility.
- Confirm mobile-sized UI remains readable and the deployment button is tappable.
