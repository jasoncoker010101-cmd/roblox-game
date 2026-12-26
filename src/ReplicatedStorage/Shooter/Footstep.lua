-- Pure footstep timing and dynamics.
--
-- The audio controller asks this module one question per frame: "given the
-- current movement state, how long until the next footfall, and how loud should
-- it be?" Keeping the rules here means cadence can be tested headlessly instead
-- of being tuned by ear in Studio, and it guarantees the audio layer cannot
-- invent a footstep while the character is standing still or airborne.

local Footstep = {}

local EPSILON = 1e-4

local function numberOr(value, fallback)
    if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
        return value
    end
    return fallback
end

local function clampNumber(value, minimum, maximum, fallback)
    local resolved = numberOr(value, fallback)
    return math.clamp(resolved, minimum, maximum)
end

-- Resolves the movement state into a footstep decision.
--
-- input:
--   moving    boolean  humanoid is receiving movement input
--   grounded  boolean  humanoid is on the floor
--   sprinting boolean  presentation attribute from the movement controller
--   crouching boolean  presentation attribute from the movement controller
--   speed     number   current humanoid walk speed in studs/second
--   metal     boolean  floor material reads as metal
--
-- Returns a table with:
--   shouldStep  boolean  whether this state produces footfalls at all
--   interval    number   seconds between footfalls
--   volume      number   relative volume for the sample (0 - 2)
--   pitchMin    number   lowest playback speed for variation
--   pitchMax    number   highest playback speed for variation
--   sample      string   "walk" | "sprint" | "crouch" | "metal"
--   reason      string   why the decision was made, useful when debugging
function Footstep.resolve(input, tuning)
    input = input or {}
    tuning = tuning or {}

    local walkInterval = clampNumber(tuning.WalkInterval, 0.12, 2, 0.46)
    local sprintInterval = clampNumber(tuning.SprintInterval, 0.1, 2, 0.31)
    local crouchInterval = clampNumber(tuning.CrouchInterval, 0.2, 3, 0.62)
    local referenceSpeed = clampNumber(tuning.ReferenceSpeed, 1, 100, 16)
    local minScale = clampNumber(tuning.MinCadenceScale, 0.2, 4, 0.72)
    local maxScale = math.max(minScale, clampNumber(tuning.MaxCadenceScale, minScale, 6, 1.55))
    local jitter = clampNumber(tuning.PitchJitter, 0, 0.5, 0.06)

    local speed = clampNumber(input.speed, 0, 200, referenceSpeed)

    if input.moving ~= true then
        return {
            shouldStep = false,
            interval = walkInterval,
            volume = 0,
            pitchMin = 1,
            pitchMax = 1,
            sample = "walk",
            reason = "stationary",
        }
    end

    if input.grounded ~= true then
        return {
            shouldStep = false,
            interval = walkInterval,
            volume = 0,
            pitchMin = 1,
            pitchMax = 1,
            sample = "walk",
            reason = "airborne",
        }
    end

    local sprinting = input.sprinting == true and input.crouching ~= true
    local crouching = input.crouching == true

    local baseInterval = walkInterval
    local volume = numberOr(tuning.WalkVolume, 1)
    local sample = "walk"

    if crouching then
        baseInterval = crouchInterval
        volume = numberOr(tuning.CrouchVolume, 0.55)
        sample = "crouch"
    elseif sprinting then
        baseInterval = sprintInterval
        volume = numberOr(tuning.SprintVolume, 1.12)
        sample = "sprint"
    end

    -- Cadence follows real speed so an impaired leg or a slowed surface does not
    -- produce footsteps that sound like a full-speed walk.
    local scale = 1
    if speed > EPSILON then
        scale = math.clamp(referenceSpeed / speed, minScale, maxScale)
    else
        scale = maxScale
    end

    local interval = math.clamp(baseInterval * scale, 0.1, 3)

    if input.metal == true then
        sample = "metal"
    end

    return {
        shouldStep = true,
        interval = interval,
        volume = math.clamp(volume, 0, 2),
        pitchMin = 1 - jitter,
        pitchMax = 1 + jitter,
        sample = sample,
        reason = if crouching then "crouch" elseif sprinting then "sprint" else "walk",
    }
end

-- Landing impact after a fall. Returns nil when the landing should stay silent
-- (short hop, or no longer grounded), otherwise the pitch and volume to use.
function Footstep.resolveLanding(fallSpeed, tuning)
    tuning = tuning or {}
    local speed = numberOr(fallSpeed, 0)
    if speed < 0 then
        speed = 0
    end

    -- A small step down should not thump.
    if speed < 8 then
        return nil
    end

    local weight = math.clamp(speed / 60, 0, 1)
    local baseVolume = clampNumber(tuning.LandingVolume, 0, 2, 1.05)
    local basePitch = clampNumber(tuning.LandingPitch, 0.4, 2, 0.86)

    return {
        volume = math.clamp(baseVolume * (0.55 + weight * 0.45), 0, 2),
        pitch = math.clamp(basePitch - weight * 0.12, 0.4, 2),
    }
end

return Footstep
