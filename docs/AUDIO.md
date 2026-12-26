# Audio

## Current state

No audio assets ship with this repository. Every entry in
`Config.Audio.SoundIds` is an empty string, and the audio system treats an empty
id as "no asset supplied yet":

- A sound with an empty id is never created, so nothing is requested from the
  asset service and no missing-asset warnings appear in the output.
- Ambience, footsteps, weapon feedback, door sounds and UI clicks all no-op
  cleanly when their ids are empty.
- Volume, timing, grouping and state logic are fully implemented, so supplying
  licensed ids is the only change needed to make the game audible.

This is deliberate. Inventing asset ids would produce broken references and
would misrepresent what has been licensed for this project.

## Signal structure

`Audio.client.lua` builds a small sound group hierarchy so volumes stay
consistent and adjustable in one place:

| Group | Config volume | Contents |
| --- | --- | --- |
| `ShooterMaster` | `MasterVolume` | Parent level for all game audio |
| `ShooterAmbient` | `AmbientVolume` | Ambient bed and machinery loop |
| `ShooterFootsteps` | `FootstepVolume` | Footstep one-shots |
| `ShooterWeapons` | `WeaponVolume` | Weapon shot, reload start and end |
| `ShooterUI` | `UiVolume` | Hit confirmation and UI clicks |

## Behaviour already implemented

- Ambient bed fades in over four seconds and the machinery loop over six, so the
  soundscape never slams on.
- Footstep interval follows movement state: roughly 0.46 s walking, 0.31 s
  sprinting and 0.62 s crouched.
- Footsteps only trigger when the character is grounded and actually moving, and
  the timer resets when either condition fails, so there is no footstep loop
  while standing or airborne.
- Metal, diamond-plate and corroded-metal floors use the dedicated metal sample
  when one is supplied, falling back to the normal footstep otherwise.
- Each footstep randomises pitch slightly so repeated steps do not sound
  mechanical, and crouched steps play quieter.
- The weapon shot fires from a shot counter, so it stays in sync with the actual
  shot rate rather than a separate timer.
- Reload start and end sounds fire on the reload state transition, not per frame.
- Hit confirmation fires from a hit counter, once per hit.
- Reload, shot and step state reset on respawn so no sample is left hanging.
- Door open and close sounds are configured for the server-side door system and
  are spatialised at the door panel.

## Adding licensed audio

1. Obtain a track with a licence that permits use in a Roblox experience. Keep
   the licence text or receipt.
2. Upload it to the experience owner's Roblox account as an audio asset, or use
   an existing permitted asset.
3. Put the resulting `rbxassetid://` value in the matching slot in
   `Config.Audio.SoundIds`.
4. Record the asset id, author, source, licence and licence evidence link in the
   table below.
5. Playtest the mix in Studio: confirm footsteps are audible over ambience, the
   weapon is not fatiguing at the actual fire rate, and nothing masks gameplay
   cues.

## Asset slots

| Slot | Purpose | Asset id | Author | Source | Licence | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| `AmbientLoop` | Looping industrial room tone | empty | — | — | — | — |
| `MachineryLoop` | Ventilation and machinery bed | empty | — | — | — | — |
| `FootstepWalk` | Walking step on hard floor | empty | — | — | — | — |
| `FootstepSprint` | Sprinting step | empty | — | — | — | — |
| `FootstepCrouch` | Quiet crouched step | empty | — | — | — | — |
| `FootstepMetal` | Step on metal decking | empty | — | — | — | — |
| `WeaponShot` | Pulse carbine shot | empty | — | — | — | — |
| `ReloadStart` | Energy cell release | empty | — | — | — | — |
| `ReloadEnd` | Cell seated, weapon ready | empty | — | — | — | — |
| `HitConfirm` | Non-graphic hit confirmation | empty | — | — | — | — |
| `DoorOpen` | Security door opening | empty | — | — | — | — |
| `DoorClose` | Security door closing | empty | — | — | — | — |
| `UiClick` | Reload and stabilize input feedback | empty | — | — | — | — |

## Rules for this project

- Do not commit audio binaries to the repository; use Roblox asset ids so the
  Roblox platform handles delivery and moderation.
- Do not fill a slot with an id whose licence is not documented in the table
  above. An undocumented id is worse than a silent slot.
- Keep effects restrained. Footsteps, ambience and reload feedback should be
  audible but never mask the cue that matters, and no sound should be loud
  enough to make the game unpleasant over a long session.
