# Loading and lobby

## Join sequence

1. `ReplicatedFirst/Loading.client.lua` removes the default Roblox loading screen
   and displays this project's own interface.
2. The script waits for `game:IsLoaded()` with a 15-second bound, then collects
   content-bearing instances and calls `ContentProvider:PreloadAsync`.
3. Preloading runs under a 22-second budget. Missing or slow optional content is
   reported as unavailable and never blocks entry.
4. The interface stays visible for a minimum of 1.25 seconds so a fast join does
   not flash a half-drawn screen, then tears itself down completely.
5. The player spawns in the Operations Center lobby with a classic third-person
   camera, free to walk around the room but unable to reach the facility.
6. The lobby terminal asks the player to confirm **ENTER TRAINING**.
7. The server validates the request, moves the character to the facility spawn,
   sets the facility as the respawn location and replicates `Deployed = true`.
8. On `Deployed`, the camera locks to first person and the first-person
   viewmodel, HUD and touch controls activate.

## Loading progress honesty

The progress bar reports only two things it can actually observe: how many
instance preloads have completed, and whether the whole batch finished inside its
budget. There is no timer-driven fake ramp.

- While waiting for the game to load, the bar holds at its opening value rather
  than pretending to advance.
- During preloading it moves with the real completed count.
- The completion readout is derived from a report of
  `{total, completed, failed, timedOut}`. The screen only states that content is
  fully loaded when every instance completed and nothing timed out. Otherwise it
  reports the real ratio and lists the content that did not load.
- A failed optional asset is reported and then skipped. Entry is never blocked.

## Lobby and facility separation

- The lobby is a self-contained room built by `ServerScriptService/Lobby.server.lua`
  at a large offset from the facility, and the training facility is built
  separately at the origin by `ModernTrainingFacility.server.lua`. They share no
  geometry and no spawn.
- The lobby is now fully enclosed: a front wall, entry recess, entry lintel and
  two entry lights close what was previously an open face, so the room reads as
  an interior instead of a stage set.
- The lobby is walkable on purpose. What the brief forbids is reaching the
  training facility before deployment, and that is enforced by spawn location,
  distance and the server-side deployment gate, not by freezing the player.
- Pre-deployment the HUD, touch controls and viewmodel stay hidden, aiming is
  blocked, and the camera stays in classic mode. Walking around the lobby cannot
  fire, reload, treat or aim.
- Deployment moves the character and sets the respawn location server-side. If
  the player dies afterwards, the facility remains their respawn.

## Operations terminal layout

- The interface is a bottom-left terminal panel rather than a full-screen
  overlay, so the lobby room and its lighting stay visible while the player
  reads the briefing.
- Elements are stacked bottom-up from measured pixel offsets, so the headline,
  description, status rows and deploy button cannot overlap at any supported
  panel height.
- Below 372 px of panel height the layout switches to a compact type scale; below
  340 px of width the status rows collapse so only the headline, description and
  action remain. Narrow viewports centre the panel instead of pinning it left.
- The facility status card is only shown when the viewport can hold it without
  crowding the room.
- The panel fades in on join and fades out on deployment. A destroyed flag and a
  single tracked viewport connection keep teardown clean, so repeated respawns
  cannot leak connections or stack duplicate panels.

## Current asset status

The lobby and loading screen use built-in Roblox UI, materials and generated
architectural parts. No third-party mesh, image, sound or animation ids are
fabricated. Audio and authored-animation slots remain empty and documented as
missing rather than filled with unverified ids.

## Studio checks still required

These cannot be verified headlessly and need a Studio playtest:

- Confirm the loading screen appears before the lobby interface and that the
  default Roblox screen never shows.
- Confirm the screen closes when an optional asset fails to preload.
- Confirm the minimum display time does not feel like an artificial delay.
- Confirm a new player spawns in the lobby, can walk, and cannot reach or act on
  the facility.
- Confirm the camera transitions from classic to first person on deployment
  without a jarring snap.
- Confirm ENTER TRAINING only reports success after the server confirms, and that
  a rejected request surfaces an error instead of a false success.
- Confirm respawn after deployment returns the player to the facility.
- Confirm the terminal stays readable and the button stays tappable at phone,
  tablet and desktop sizes.
