# Animation

## Approach

The first-person presentation is animated procedurally from code, driving real
`Motor6D`-free part CFrames through a two-bone IK solver. This is a deliberate
choice, not a placeholder for a missing system, and it comes with honest limits
that are documented below.

### Why procedural rather than authored Animation assets

Roblox's animation system (`Animator`, `Animation`, `AnimationTrack`, `Humanoid`)
needs real published animation asset ids. This repository has none, and
publishing placeholder ids would create broken asset references that fail to
load and flood the output with errors. Rather than shipping references that do
not resolve, the viewmodel is posed procedurally from parameters that can be
tuned, and the slots where authored animations belong are described at the end
of this document.

The character body itself still uses Roblox's default humanoid animations and
the default animate script, so the third-person silhouette and locomotion read
normally. Only the first-person viewmodel is procedural.

### Arms

The viewmodel arms are cloned from the player's own avatar limbs, so the
first-person silhouette matches the character being played instead of showing a
disconnected set of invented parts. Each clone has its rig, motors, accessories
and scripts stripped, so it is a visual-only copy.

Posing runs per bone:

1. `TwoBone.solve` computes the elbow position from the shoulder anchor, the
   target hand position and the real upper and lower arm lengths.
2. The upper arm is oriented from shoulder toward that elbow.
3. The forearm is oriented from elbow toward the target.
4. The hand is seated at the target oriented from the forearm direction, then
   rolled so its forward axis follows the weapon and its up axis stays
   perpendicular to the arm, so the wrist reads as a grip instead of a hand
   snapped to the weapon's rotation. A degenerate case (a forearm pointing
   straight along the weapon) falls back to a plain forward-facing hand rather
   than an undefined orientation.

Because the elbow is solved rather than eyeballed, the upper arm, forearm and
hand stay connected at every stance instead of drifting apart at extreme angles.
Targets that are out of reach are clamped instead of stretching the arm, and a
degenerate pole vector falls back to a stable perpendicular rather than
producing a NaN transform. R6 avatars without a forearm bone pose the whole arm
in one pass.

### Stance blending

Every pose offset (idle sway, movement bob, sprint carry, aim stabilization,
reload dip) is a CFrame offset that is smoothly blended toward its target rather
than applied abruptly. Sway is scaled per stance as well as blended:
`Config.Viewmodel.CrouchSwayScale` reduces idle and movement sway while crouched,
and `Config.Viewmodel.AimIdleSwayScale` drops idle sway almost to nothing while
aiming, so a held aim does not drift. Transitions between idle, walk, sprint, aim and reload
therefore ease instead of snapping, and the blend rate is a config value
(`Config.Viewmodel.BlendSmoothing`).

### Recoil

Recoil is applied as an impulse on a spring. The impulse magnitude, cap and
recovery rate are config values, so the weapon kicks, holds briefly and recovers
smoothly instead of teleporting back to its rest pose. Firing faster stacks
recoil up to the cap.

### Reload choreography

The reload is a timed sequence driven by the server's reload state and the
server clock time the reload began, so client and server agree on where the
animation should be. It phases through weapon dip, cell release, cell ejection,
support-hand reach, cell return and recovery. If the reload is interrupted, the
pose blends back to the stance pose rather than finishing the sequence.

### Camera clearance

The final weapon CFrame is clamped against a minimum distance from the camera
(`Config.Viewmodel.CameraClearance`), so the weapon cannot clip into the camera
during sprinting, recoil or reload, at any field of view. Camera FOV changes
(sprint widening, aim narrowing) are compensated so the weapon does not appear
to shrink or grow.

### Character movement

Movement animation is not faked with position changes: the humanoid walks with
its default animation set, and what this project adds is camera presentation —
motion-scaled head bob, spring-damped crouch camera drop and FOV response. Bob
amplitude is clamped (`Config.Movement.BobMaxOffset`) and disabled while
airborne, so movement can never throw the camera far enough to lose control.

## Requires Studio tuning

The structure is in place and the parameters are exposed, but feel has to be
judged by playing, so these still need a Studio pass:

- IK target positions for each stance, especially extreme aim angles where the
  shoulder may look pinched.
- Recoil impulse, cap and recovery rate against the real fire cadence.
- Reload phase timings against `Config.Weapon.ReloadSeconds`.
- Head bob amplitude and frequency for comfort over a long session.
- Crouch drop stiffness and damping.
- Whether the cloned arms read correctly for every avatar body type, including
  R15 scaling and R6 fallback.

## Adding authored animations later

If published, licensed animations become available, the intended integration is:

1. Put animation asset ids in a new `Config.Viewmodel.Animations` table with the
   same empty-id convention used for audio, so missing ids stay inert.
2. Load them with an `Animator` on a dedicated viewmodel rig and drive blends
   with `AnimationTrack:AdjustWeight` and `Play`/`Stop` fades instead of the
   procedural offsets.
3. Keep the camera clearance clamp, FOV compensation and recoil spring, which are
   independent of how the pose is produced.
4. Keep this document accurate: if procedural posing is replaced, say so here
   rather than leaving stale descriptions.
