-- Shared gameplay and presentation configuration.
-- This module is required by both the server and the client, so it stays pure
-- data: numbers, strings and booleans only. Roblox datatypes (Vector3, CFrame,
-- Color3) belong in the scripts that consume these values.

local Config = {}

Config.Weapon = {
    Damage = 25,
    Range = 500,
    FireCooldown = 0.18,
    MagazineSize = 24,
    ReserveAmmo = 96,
    ReloadSeconds = 1.8,
    -- Viewmodel recoil impulse, cap and recovery rate (per second).
    RecoilKick = 1.8,
    RecoilMax = 3.4,
    RecoilRecovery = 11,
}

Config.HitZones = {
    Head = { Kind = "Fatal", Damage = 100 },
    Core = { Kind = "Fatal", Damage = 100 },
    Critical = { Kind = "Critical", Damage = 35, BleedoutSeconds = 30 },
    LeftArm = { Kind = "Arm", Damage = 20 },
    RightArm = { Kind = "Arm", Damage = 20 },
    LeftLeg = { Kind = "Leg", Damage = 20 },
    RightLeg = { Kind = "Leg", Damage = 20 },
    Default = { Kind = "Normal", Damage = Config.Weapon.Damage },
}

Config.Movement = {
    WalkSpeed = 16,
    SprintSpeed = 23,
    CrouchSpeed = 8,
    -- Softened movement after a leg hit instead of a hard speed override, so
    -- the client controller and the server cannot fight over Humanoid.WalkSpeed.
    ImpairedSpeedMultiplier = 0.55,
    CrouchCameraDrop = 1.15,
    -- Head bob is intentionally small; see Movement.client.lua for the clamp.
    BobVertical = 0.032,
    BobHorizontal = 0.019,
    BobFrequencyWalk = 8.6,
    BobFrequencySprint = 11.4,
    BobFrequencyCrouch = 6.2,
    BobAimScale = 0.22,
    BobCrouchScale = 0.6,
    BobSprintScale = 1.25,
    BobMaxOffset = 0.055,
    -- Jump/fall damping: bob fades out while airborne instead of snapping.
    AirborneBobScale = 0,
}

Config.Camera = {
    BaseFov = 70,
    SprintFov = 78,
    AimFov = 55,
    FovSmoothing = 8,
}

Config.Viewmodel = {
    -- Frame-rate independent smoothing rate for pose blending.
    BlendSmoothing = 9,
    IdleSway = 0.004,
    BobVertical = 0.016,
    BobHorizontal = 0.02,
    AimSwayScale = 0.2,
    SprintSwayScale = 1.25,
    -- Minimum distance in front of the camera before a viewmodel part is
    -- pushed forward, which keeps arms out of the near clipping plane.
    CameraClearance = 0.34,
    -- Fallback limb lengths (studs) used when an avatar limb cannot be measured.
    FallbackUpperArmLength = 0.9,
    FallbackLowerArmLength = 0.85,
}

Config.Ui = {
    HitMarkerSeconds = 0.16,
    ReloadBarHeight = 4,
    CriticalPulseHz = 1.5,
}

Config.Vfx = {
    DustEnabled = true,
    DustRate = 6,
    DustSpeed = 0.6,
}

-- Audio is data driven. Empty ids are treated as "not supplied yet" and the
-- system stays silent instead of playing a broken asset. Documented licenses
-- and ids go in docs/AUDIO.md.
Config.Audio = {
    MasterVolume = 0.6,
    AmbientVolume = 0.3,
    FootstepVolume = 0.42,
    WeaponVolume = 0.5,
    UiVolume = 0.35,
    SoundIds = {
        AmbientLoop = "",
        MachineryLoop = "",
        FootstepWalk = "",
        FootstepSprint = "",
        FootstepCrouch = "",
        FootstepMetal = "",
        WeaponShot = "",
        ReloadStart = "",
        ReloadEnd = "",
        HitConfirm = "",
        DoorOpen = "",
        DoorClose = "",
        UiClick = "",
    },
}

-- RemoteEvent names created by the server and awaited by the client.
-- Player status (critical, arm/leg impairment, bleedout) deliberately uses
-- replicated attributes instead of a broadcast remote: fewer moving parts and
-- no duplicate state to keep in sync.
Config.Remotes = {
    Shoot = "Shoot",
    Reload = "Reload",
    Treat = "Treat",
    WeaponState = "WeaponState",
    ShotFX = "ShotFX",
    HitFeedback = "HitFeedback",
}

return Config
