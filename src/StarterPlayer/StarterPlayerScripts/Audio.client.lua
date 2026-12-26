-- Audio: ambient bed, footsteps by movement state, weapon and UI feedback.
--
-- All sound ids come from Config.Audio.SoundIds. An empty id means "no asset
-- supplied yet" and the system stays silent instead of requesting a missing
-- asset. Licensed sources and ids belong in docs/AUDIO.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))
local AUDIO = Config.Audio

-- Sound groups ----------------------------------------------------------------

local function ensureGroup(name, volume, parent)
    local existing = SoundService:FindFirstChild(name)
    if existing and existing:IsA("SoundGroup") then
        existing.Volume = volume
        return existing
    end

    local group = Instance.new("SoundGroup")
    group.Name = name
    group.Volume = volume
    group.Parent = parent or SoundService
    return group
end

local masterGroup = ensureGroup("ShooterMaster", AUDIO.MasterVolume, SoundService)
local ambientGroup = ensureGroup("ShooterAmbient", AUDIO.AmbientVolume, masterGroup)
local footstepGroup = ensureGroup("ShooterFootsteps", AUDIO.FootstepVolume, masterGroup)
local weaponGroup = ensureGroup("ShooterWeapons", AUDIO.WeaponVolume, masterGroup)
local uiGroup = ensureGroup("ShooterUI", AUDIO.UiVolume, masterGroup)

-- Helpers ---------------------------------------------------------------------

local function createSound(name, soundId, group, looped)
    if type(soundId) ~= "string" or soundId == "" then
        return nil
    end

    local sound = Instance.new("Sound")
    sound.Name = name
    sound.SoundId = soundId
    sound.SoundGroup = group
    sound.Looped = looped == true
    sound.Volume = 1
    sound.Parent = SoundService
    return sound
end

local function playSound(sound, volumeScale, speed)
    if not sound or sound.SoundId == "" then
        return
    end

    if volumeScale then
        sound.Volume = volumeScale
    end
    if speed then
        sound.PlaybackSpeed = speed
    end

    sound:Play()
end

-- Ambience --------------------------------------------------------------------

local ambientLoop = createSound("FacilityAmbient", AUDIO.SoundIds.AmbientLoop, ambientGroup, true)
local machineryLoop = createSound("FacilityMachinery", AUDIO.SoundIds.MachineryLoop, ambientGroup, true)

local function fadeIn(sound, targetVolume, seconds)
    if not sound then
        return
    end

    sound.Volume = 0
    sound:Play()
    TweenService:Create(
        sound,
        TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
        { Volume = targetVolume }
    ):Play()
end

fadeIn(ambientLoop, 1, 4)
fadeIn(machineryLoop, 0.55, 6)

-- Footsteps -------------------------------------------------------------------

local footsteps = {
    walk = createSound("FootstepWalk", AUDIO.SoundIds.FootstepWalk, footstepGroup, false),
    sprint = createSound("FootstepSprint", AUDIO.SoundIds.FootstepSprint, footstepGroup, false),
    crouch = createSound("FootstepCrouch", AUDIO.SoundIds.FootstepCrouch, footstepGroup, false),
    metal = createSound("FootstepMetal", AUDIO.SoundIds.FootstepMetal, footstepGroup, false),
}

local STEP_INTERVAL = {
    walk = 0.46,
    sprint = 0.31,
    crouch = 0.62,
}

local METAL_MATERIALS = {
    [Enum.Material.Metal] = true,
    [Enum.Material.DiamondPlate] = true,
    [Enum.Material.CorrodedMetal] = true,
}

local stepAccumulator = 0
local randomStream = Random.new(os.clock())

local function playFootstep(humanoid)
    local sprinting = humanoid:GetAttribute("IsSprinting") == true
    local crouching = humanoid:GetAttribute("IsCrouching") == true

    local sound
    if crouching then
        sound = footsteps.crouch or footsteps.walk
    elseif sprinting then
        sound = footsteps.sprint or footsteps.walk
    else
        sound = footsteps.walk
    end

    -- Metal floors get their own sample when one is supplied.
    if METAL_MATERIALS[humanoid.FloorMaterial] and footsteps.metal then
        sound = footsteps.metal
    end

    if not sound then
        return
    end

    sound.PlaybackSpeed = randomStream:NextNumber(0.94, 1.06)
    sound.Volume = if crouching then 0.55 else 1
    sound:Play()
end

RunService.Heartbeat:Connect(function(deltaTime)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        stepAccumulator = 0
        return
    end

    local moving = humanoid.MoveDirection.Magnitude > 0.05
    local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
    if not moving or not grounded then
        stepAccumulator = 0
        return
    end

    local interval
    if humanoid:GetAttribute("IsCrouching") == true then
        interval = STEP_INTERVAL.crouch
    elseif humanoid:GetAttribute("IsSprinting") == true then
        interval = STEP_INTERVAL.sprint
    else
        interval = STEP_INTERVAL.walk
    end

    stepAccumulator += deltaTime
    if stepAccumulator >= interval then
        stepAccumulator = 0
        playFootstep(humanoid)
    end
end)

-- Weapon and interaction feedback ---------------------------------------------

local shotSound = createSound("WeaponShot", AUDIO.SoundIds.WeaponShot, weaponGroup, false)
local reloadStartSound = createSound("ReloadStart", AUDIO.SoundIds.ReloadStart, weaponGroup, false)
local reloadEndSound = createSound("ReloadEnd", AUDIO.SoundIds.ReloadEnd, weaponGroup, false)
local hitConfirmSound = createSound("HitConfirm", AUDIO.SoundIds.HitConfirm, uiGroup, false)
local uiClickSound = createSound("UiClick", AUDIO.SoundIds.UiClick, uiGroup, false)

local lastShotTick = player:GetAttribute("ShotTick") or 0
local lastHitTick = player:GetAttribute("HitTick") or 0
local lastReloading = player:GetAttribute("Reloading") == true

player:GetAttributeChangedSignal("ShotTick"):Connect(function()
    local tick = player:GetAttribute("ShotTick")
    if typeof(tick) ~= "number" or tick <= lastShotTick then
        return
    end

    lastShotTick = tick
    if shotSound then
        shotSound.PlaybackSpeed = randomStream:NextNumber(0.97, 1.03)
        shotSound:Play()
    end
end)

player:GetAttributeChangedSignal("Reloading"):Connect(function()
    local reloading = player:GetAttribute("Reloading") == true
    if reloading == lastReloading then
        return
    end

    lastReloading = reloading
    if reloading then
        playSound(reloadStartSound)
    else
        playSound(reloadEndSound)
    end
end)

player:GetAttributeChangedSignal("HitTick"):Connect(function()
    local tick = player:GetAttribute("HitTick")
    if typeof(tick) ~= "number" or tick <= lastHitTick then
        return
    end

    lastHitTick = tick
    playSound(hitConfirmSound)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end

    if input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.G then
        playSound(uiClickSound)
    end
end)

-- Player respawn should not leave a reload sample hanging.
player.CharacterAdded:Connect(function()
    lastReloading = false
    lastShotTick = 0
    stepAccumulator = 0
end)
