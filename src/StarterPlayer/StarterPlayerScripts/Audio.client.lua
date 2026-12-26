-- Audio: ambient bed, footsteps by movement state, weapon and UI feedback.
--
-- All sound ids come from Config.Audio.SoundIds. An empty id means "no asset
-- supplied yet" and the system stays silent instead of requesting a missing
-- asset. Licensed sources and ids belong in docs/AUDIO.md.
--
-- Design rules this file enforces:
--   * one sound group per role, all parented under a single master group, so
--     the mix has a hierarchy instead of an accidental pile of volumes;
--   * one-shot sounds come from small voice pools, so a fast fire rate or a
--     sprint cannot cut its own sample off;
--   * footsteps are decided by Footstep.lua from real movement state, so a
--     standing, airborne, crouching or impaired character cannot produce the
--     wrong cadence;
--   * every character-scoped sound is reset when the character respawns, so
--     nothing keeps playing across a death.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Shooter = ReplicatedStorage:WaitForChild("Shooter")
local Config = require(Shooter:WaitForChild("Config"))
local Footstep = require(Shooter:WaitForChild("Footstep"))
local AUDIO = Config.Audio
local TUNING = AUDIO.Footstep

-- Sound groups ----------------------------------------------------------------

-- Groups are reused if another script already created them, so a reload of the
-- local player cannot stack duplicate groups in SoundService.
local function ensureGroup(name, volume, parent)
    local existing = SoundService:FindFirstChild(name)
    if existing and existing:IsA("SoundGroup") then
        existing.Volume = volume
        existing.Parent = parent or SoundService
        return existing
    end

    local group = Instance.new("SoundGroup")
    group.Name = name
    group.Volume = volume
    group.Parent = parent or SoundService
    return group
end

-- The mix, quietest role to loudest: room tone sits under movement, movement
-- sits under interface clicks, interface sits under combat feedback, and
-- critical warnings sit on top of everything.
local masterGroup = ensureGroup("ShooterMaster", AUDIO.MasterVolume, SoundService)
local ambientGroup = ensureGroup("ShooterAmbient", AUDIO.AmbientVolume, masterGroup)
local footstepGroup = ensureGroup("ShooterFootsteps", AUDIO.FootstepVolume, masterGroup)
local uiGroup = ensureGroup("ShooterUI", AUDIO.UiVolume, masterGroup)
local weaponGroup = ensureGroup("ShooterWeapons", AUDIO.WeaponVolume, masterGroup)
local feedbackGroup = ensureGroup("ShooterFeedback", AUDIO.FeedbackVolume, masterGroup)
local criticalGroup = ensureGroup("ShooterCritical", AUDIO.CriticalVolume, masterGroup)

-- Helpers ---------------------------------------------------------------------

local function soundId(id)
    if type(id) == "string" and id ~= "" then
        return id
    end
    return nil
end

-- Creates a pool of voices for a one-shot sound. Nothing is created when the
-- asset id is empty, so callers can pass the pool around unconditionally.
local function createVoicePool(name, id, group, size)
    local resolved = soundId(id)
    if not resolved then
        return nil
    end

    local pool = { voices = {}, index = 0 }
    for voiceIndex = 1, math.max(size or 2, 1) do
        local voice = Instance.new("Sound")
        voice.Name = string.format("%s_%d", name, voiceIndex)
        voice.SoundId = resolved
        voice.SoundGroup = group
        voice.Looped = false
        voice.Volume = 1
        voice.Parent = SoundService
        table.insert(pool.voices, voice)
    end
    return pool
end

local function playVoice(pool, volume, pitch)
    if not pool then
        return
    end

    pool.index = pool.index % #pool.voices + 1
    local voice = pool.voices[pool.index]
    if not voice then
        return
    end

    voice.Volume = math.clamp(volume or 1, 0, 2)
    voice.PlaybackSpeed = math.clamp(pitch or 1, 0.4, 3)
    voice:Play()
end

local function stopVoices(pool)
    if not pool then
        return
    end
    for _, voice in ipairs(pool.voices) do
        voice:Stop()
    end
end

local function createLoop(name, id, group)
    local resolved = soundId(id)
    if not resolved then
        return nil
    end

    local sound = Instance.new("Sound")
    sound.Name = name
    sound.SoundId = resolved
    sound.SoundGroup = group
    sound.Looped = true
    sound.Volume = 1
    sound.Parent = SoundService
    return sound
end

-- Ambience --------------------------------------------------------------------

local ambientLoop = createLoop("FacilityAmbient", AUDIO.SoundIds.AmbientLoop, ambientGroup)
local machineryLoop = createLoop("FacilityMachinery", AUDIO.SoundIds.MachineryLoop, ambientGroup)

local ambientBaseVolume = 1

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

fadeIn(ambientLoop, ambientBaseVolume, 4)
fadeIn(machineryLoop, 0.55, 6)

-- The bleedout warning is the most important sound in the mix, so the room tone
-- steps back while it is active instead of masking it.
local duckTween = nil
local function setAmbientDucked(ducked)
    if not ambientLoop then
        return
    end

    local target = if ducked then ambientBaseVolume * AUDIO.AmbientCriticalDuck else ambientBaseVolume
    if duckTween then
        duckTween:Cancel()
    end

    duckTween = TweenService:Create(
        ambientLoop,
        TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
        { Volume = target }
    )
    duckTween:Play()
end

-- Footsteps -------------------------------------------------------------------

local footsteps = {
    walk = createVoicePool("FootstepWalk", AUDIO.SoundIds.FootstepWalk, footstepGroup, 2),
    sprint = createVoicePool("FootstepSprint", AUDIO.SoundIds.FootstepSprint, footstepGroup, 2),
    crouch = createVoicePool("FootstepCrouch", AUDIO.SoundIds.FootstepCrouch, footstepGroup, 2),
    metal = createVoicePool("FootstepMetal", AUDIO.SoundIds.FootstepMetal, footstepGroup, 2),
    land = createVoicePool("FootstepLand", AUDIO.SoundIds.FootstepLand, footstepGroup, 1),
}

local METAL_MATERIALS = {
    [Enum.Material.Metal] = true,
    [Enum.Material.DiamondPlate] = true,
    [Enum.Material.CorrodedMetal] = true,
}

local randomStream = Random.new(os.clock())
local stepAccumulator = 0
local wasGrounded = true
local fallSpeed = 0

local function stepSampleFor(name)
    local order = if name == "metal"
        then { footsteps.metal, footsteps.walk, footsteps.sprint }
        else { footsteps[name], footsteps.walk }

    for _, pool in ipairs(order) do
        if pool then
            return pool
        end
    end
    return nil
end

local function playFootstep(decision)
    local pool = stepSampleFor(decision.sample)
    if not pool then
        return
    end

    local pitch = randomStream:NextNumber(decision.pitchMin, decision.pitchMax)
    playVoice(pool, decision.volume, pitch)
end

local function playLanding()
    local impact = Footstep.resolveLanding(fallSpeed, TUNING)
    fallSpeed = 0
    if not impact then
        return
    end

    -- Fall back to the walk sample when no dedicated landing asset is supplied;
    -- a lower, slightly heavier playback still reads as an impact.
    local pool = footsteps.land or footsteps.walk
    if not pool then
        return
    end

    playVoice(pool, impact.volume, impact.pitch)
end

RunService.Heartbeat:Connect(function(deltaTime)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root then
        stepAccumulator = 0
        wasGrounded = true
        fallSpeed = 0
        return
    end

    local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
    local verticalSpeed = -root.AssemblyLinearVelocity.Y

    if not grounded then
        if verticalSpeed > 0 then
            fallSpeed = math.max(fallSpeed, verticalSpeed)
        end
        wasGrounded = false
        stepAccumulator = 0
        return
    end

    if not wasGrounded then
        wasGrounded = true
        playLanding()
    end

    local decision = Footstep.resolve({
        moving = humanoid.MoveDirection.Magnitude > 0.05,
        grounded = true,
        sprinting = humanoid:GetAttribute("IsSprinting") == true,
        crouching = humanoid:GetAttribute("IsCrouching") == true,
        speed = humanoid.WalkSpeed,
        metal = METAL_MATERIALS[humanoid.FloorMaterial] == true,
    }, TUNING)

    if not decision.shouldStep then
        -- Never bank time while standing still: the first step after moving
        -- should land a full interval later, not immediately.
        stepAccumulator = 0
        return
    end

    stepAccumulator += deltaTime
    if stepAccumulator >= decision.interval then
        stepAccumulator -= decision.interval
        -- Guard against a frame that spans more than one interval so a stall
        -- cannot fire a burst of footsteps at once.
        if stepAccumulator >= decision.interval then
            stepAccumulator = 0
        end
        playFootstep(decision)
    end
end)

-- Weapon and interaction feedback ---------------------------------------------

local shotPool = createVoicePool("WeaponShot", AUDIO.SoundIds.WeaponShot, weaponGroup, 3)
local reloadStartPool = createVoicePool("ReloadStart", AUDIO.SoundIds.ReloadStart, weaponGroup, 1)
local reloadEndPool = createVoicePool("ReloadEnd", AUDIO.SoundIds.ReloadEnd, weaponGroup, 1)
local hitConfirmPool = createVoicePool("HitConfirm", AUDIO.SoundIds.HitConfirm, feedbackGroup, 2)
local uiClickPool = createVoicePool("UiClick", AUDIO.SoundIds.UiClick, uiGroup, 2)

local lastShotTick = player:GetAttribute("ShotTick") or 0
local lastHitTick = player:GetAttribute("HitTick") or 0
local lastReloading = player:GetAttribute("Reloading") == true
local reloadCharacter = player.Character

player:GetAttributeChangedSignal("ShotTick"):Connect(function()
    local tick = player:GetAttribute("ShotTick")
    if typeof(tick) ~= "number" or tick <= lastShotTick then
        return
    end

    lastShotTick = tick
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    playVoice(shotPool, 1, randomStream:NextNumber(0.97, 1.03))
end)

player:GetAttributeChangedSignal("Reloading"):Connect(function()
    local reloading = player:GetAttribute("Reloading") == true
    if reloading == lastReloading then
        return
    end

    lastReloading = reloading
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local alive = humanoid ~= nil and humanoid.Health > 0

    if reloading then
        -- Remember whose reload this is, so a respawn in the middle of one does
        -- not play a completion sound on the new character.
        reloadCharacter = character
        if alive then
            playVoice(reloadStartPool, 1, 1)
        end
    elseif alive and character == reloadCharacter then
        playVoice(reloadEndPool, 1, 1)
    end
end)

player:GetAttributeChangedSignal("HitTick"):Connect(function()
    local tick = player:GetAttribute("HitTick")
    if typeof(tick) ~= "number" or tick <= lastHitTick then
        return
    end

    lastHitTick = tick
    playVoice(hitConfirmPool, 1, 1)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end

    if input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.G then
        playVoice(uiClickPool, 1, 1)
    end
end)

-- Character lifecycle ---------------------------------------------------------

local watchedCharacter = nil
local criticalConnection = nil

local function clearCharacterAudio()
    stepAccumulator = 0
    fallSpeed = 0
    wasGrounded = true
    lastReloading = player:GetAttribute("Reloading") == true
    reloadCharacter = player.Character

    stopVoices(shotPool)
    stopVoices(reloadStartPool)
    stopVoices(reloadEndPool)
    for _, pool in pairs(footsteps) do
        stopVoices(pool)
    end
    setAmbientDucked(false)

    if criticalConnection then
        criticalConnection:Disconnect()
        criticalConnection = nil
    end
end

local function bindCharacter(character)
    if character == watchedCharacter then
        return
    end

    watchedCharacter = character
    clearCharacterAudio()

    criticalConnection = character:GetAttributeChangedSignal("Critical"):Connect(function()
        setAmbientDucked(character:GetAttribute("Critical") == true)
    end)
    setAmbientDucked(character:GetAttribute("Critical") == true)
end

player.CharacterAdded:Connect(bindCharacter)
if player.Character then
    bindCharacter(player.Character)
end
