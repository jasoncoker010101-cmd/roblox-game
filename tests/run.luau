-- Headless unit tests for the pure Luau modules.
-- Run with: luau tests/run.luau   (from the repository root)
-- These tests cover configuration integrity and the maths that the server and
-- client rely on. Anything that needs Roblox instances, rendering or physics
-- still has to be playtested in Studio; see docs/TESTING.md.

local Config = require("../src/ReplicatedStorage/Shooter/Config")
local Spring = require("../src/ReplicatedStorage/Shooter/Spring")
local CharacterState = require("../src/ReplicatedStorage/Shooter/CharacterState")
local HitZones = require("../src/ReplicatedStorage/Shooter/HitZones")
local Validation = require("../src/ReplicatedStorage/Shooter/Validation")
local TwoBone = require("../src/ReplicatedStorage/Shooter/TwoBone")
local Footstep = require("../src/ReplicatedStorage/Shooter/Footstep")

local passed = 0
local failed = 0
local failures = {}

local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed += 1
    else
        failed += 1
        table.insert(failures, string.format("%s\n    %s", name, tostring(err)))
    end
end

local function expect(condition, message)
    if not condition then
        error(message or "expected condition to be truthy", 2)
    end
end

local function expectNear(actual, expected, tolerance, label)
    tolerance = tolerance or 1e-6
    if type(actual) ~= "number" or math.abs(actual - expected) > tolerance then
        error(string.format("%s: expected %.6f +/- %.6f, got %s", label or "value", expected, tolerance, tostring(actual)), 2)
    end
end

local function isFinite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Configuration ---------------------------------------------------------------

test("config weapon values are sane", function()
    local weapon = Config.Weapon
    expect(isFinite(weapon.Damage) and weapon.Damage > 0, "damage")
    expect(weapon.MagazineSize > 0 and weapon.MagazineSize % 1 == 0, "magazine size")
    expect(weapon.ReserveAmmo >= weapon.MagazineSize, "reserve should allow at least one full magazine")
    expect(weapon.FireCooldown > 0, "fire cooldown")
    expect(weapon.ReloadSeconds > 0, "reload seconds")
    expect(weapon.Range > 0, "range")
    expect(Config.Camera.AimFov < Config.Camera.BaseFov, "aim fov should zoom in")
    expect(Config.Camera.SprintFov > Config.Camera.BaseFov, "sprint fov should widen")
end)

test("config movement ordering and bounds", function()
    local movement = Config.Movement
    expect(movement.CrouchSpeed < movement.WalkSpeed, "crouch slower than walk")
    expect(movement.WalkSpeed < movement.SprintSpeed, "sprint faster than walk")
    expect(movement.ImpairedSpeedMultiplier > 0 and movement.ImpairedSpeedMultiplier <= 1, "impaired multiplier")
    expect(movement.BobMaxOffset > 0 and movement.BobMaxOffset < 0.2, "bob must stay subtle")
    expect(movement.CrouchCameraDrop > 0 and movement.CrouchCameraDrop < 3, "crouch drop must be plausible")
end)

test("config has every hit zone referenced by gameplay", function()
    for _, zone in ipairs({ "Head", "Core", "Critical", "LeftArm", "RightArm", "LeftLeg", "RightLeg", "Default" }) do
        expect(Config.HitZones[zone] ~= nil, "missing hit zone " .. zone)
        expect(type(Config.HitZones[zone].Kind) == "string", "zone kind " .. zone)
        expect(Config.HitZones[zone].Damage >= 0, "zone damage " .. zone)
    end
    expect(Config.HitZones.Critical.BleedoutSeconds > 0, "critical bleedout")
end)

test("config remote names are unique strings", function()
    local seen = {}
    local count = 0
    for key, value in pairs(Config.Remotes) do
        expect(type(value) == "string" and value ~= "", "remote name for " .. key)
        expect(not seen[value], "duplicate remote name " .. value)
        seen[value] = true
        count += 1
    end
    expect(count >= 6, "expected all gameplay remotes to be declared")
end)

test("config audio ids are strings and empty is allowed", function()
    for name, id in pairs(Config.Audio.SoundIds) do
        expect(type(id) == "string", "sound id type for " .. name)
        if id ~= "" then
            expect(id:match("^rbxassetid://%d+$") ~= nil, "sound id should be a rbxassetid:// url: " .. name)
        end
    end
end)

-- Spring ----------------------------------------------------------------------

test("spring converges to its target", function()
    local spring = Spring.new(0)
    for _ = 1, 240 do
        Spring.step(spring, 10, 1 / 60, 160, 26)
    end
    expectNear(spring.value, 10, 0.01, "spring value")
    expect(math.abs(spring.velocity) < 0.05, "spring should settle")
end)

test("spring stays stable with long frame hitches", function()
    local spring = Spring.new(0)
    for _ = 1, 40 do
        local value = Spring.step(spring, 1, 0.75, 400, 40)
        expect(isFinite(value), "spring produced a non-finite value")
        expect(math.abs(value) < 5, "spring diverged: " .. tostring(value))
    end
end)

test("spring rejects non-numeric targets", function()
    local spring = Spring.new(3)
    local value = Spring.step(spring, nil, 1 / 60, 120, 20)
    expectNear(value, 3, 1e-6, "unchanged value")
end)

test("spring snap resets motion", function()
    local spring = Spring.new(0)
    Spring.step(spring, 5, 1 / 60, 200, 20)
    Spring.snap(spring, 2)
    expectNear(spring.value, 2, 1e-9, "snapped value")
    expectNear(spring.velocity, 0, 1e-9, "snapped velocity")
end)

-- Character state -------------------------------------------------------------

test("idle state uses walk speed and base fov", function()
    local state = CharacterState.solve({ moving = false }, Config.Movement, Config.Camera)
    expectNear(state.walkSpeed, Config.Movement.WalkSpeed, 1e-6, "speed")
    expectNear(state.fovTarget, Config.Camera.BaseFov, 1e-6, "fov")
    expectNear(state.bobScale, 0, 1e-6, "bob")
end)

test("sprint requires movement and is blocked by crouch or aim", function()
    local sprinting = CharacterState.solve({ moving = true, moveMagnitude = 1, sprintHeld = true }, Config.Movement, Config.Camera)
    expect(sprinting.sprinting, "expected sprint")
    expectNear(sprinting.walkSpeed, Config.Movement.SprintSpeed, 1e-6, "sprint speed")
    expectNear(sprinting.fovTarget, Config.Camera.SprintFov, 1e-6, "sprint fov")

    local standing = CharacterState.solve({ moving = false, sprintHeld = true }, Config.Movement, Config.Camera)
    expect(not standing.sprinting, "sprint should need movement")

    local crouched = CharacterState.solve({ moving = true, sprintHeld = true, crouchHeld = true }, Config.Movement, Config.Camera)
    expect(not crouched.sprinting, "crouch should block sprint")
    expectNear(crouched.walkSpeed, Config.Movement.CrouchSpeed, 1e-6, "crouch speed")

    local aiming = CharacterState.solve({ moving = true, sprintHeld = true, aiming = true }, Config.Movement, Config.Camera)
    expect(not aiming.sprinting, "aim should block sprint")
    expectNear(aiming.fovTarget, Config.Camera.AimFov, 1e-6, "aim fov")
end)

test("crouch lowers the camera and slows movement", function()
    local state = CharacterState.solve({ moving = true, moveMagnitude = 1, crouchHeld = true }, Config.Movement, Config.Camera)
    expectNear(state.cameraDrop, Config.Movement.CrouchCameraDrop, 1e-6, "camera drop")
    expectNear(state.walkSpeed, Config.Movement.CrouchSpeed, 1e-6, "crouch speed")
    expect(state.bobScale < 1, "crouch bob should be reduced")
end)

test("leg impairment slows movement without hard-locking it", function()
    local state = CharacterState.solve({ moving = true, moveMagnitude = 1, legImpaired = true }, Config.Movement, Config.Camera)
    expectNear(state.walkSpeed, Config.Movement.WalkSpeed * Config.Movement.ImpairedSpeedMultiplier, 1e-6, "impaired speed")
    expect(state.walkSpeed > 0, "impaired speed must stay above zero")
    expect(state.walkSpeed < Config.Movement.WalkSpeed, "impairment must slow the player")
end)

test("airborne movement removes bob but keeps speed", function()
    local state = CharacterState.solve({ moving = true, moveMagnitude = 1, grounded = false }, Config.Movement, Config.Camera)
    expectNear(state.bobScale, 0, 1e-6, "airborne bob")
    expectNear(state.walkSpeed, Config.Movement.WalkSpeed, 1e-6, "airborne speed")
end)

test("bob stays bounded and reaches sprint frequency", function()
    local walking = CharacterState.solve({ moving = true, moveMagnitude = 1 }, Config.Movement, Config.Camera)
    local sprinting = CharacterState.solve({ moving = true, moveMagnitude = 1, sprintHeld = true }, Config.Movement, Config.Camera)
    local aiming = CharacterState.solve({ moving = true, moveMagnitude = 1, aiming = true, sprintHeld = false }, Config.Movement, Config.Camera)
    expect(walking.bobScale <= 2 and sprinting.bobScale <= 2, "bob scale clamp")
    expect(sprinting.bobFrequency > walking.bobFrequency, "sprint cadence faster than walk")
    expect(aiming.bobScale < walking.bobScale, "aiming should calm the bob")
end)

test("missing or malformed input never errors", function()
    CharacterState.solve(nil, nil, nil)
    local state = CharacterState.solve({ moveMagnitude = 0 / 0, sprintHeld = "yes" }, {}, {})
    expect(isFinite(state.walkSpeed), "fallback speed must be finite")
    expect(isFinite(state.bobScale), "fallback bob must be finite")
end)

-- Hit zones -------------------------------------------------------------------

test("hit zone attribute takes precedence", function()
    expect(HitZones.resolve("LeftUpperArm", "Critical") == "Critical", "attribute should win")
    expect(HitZones.resolve("Head", "") == "Head", "empty attribute should be ignored")
end)

test("hit zone classification covers R6 and R15 part names", function()
    local cases = {
        { "Head", "Head" },
        { "HumanoidRootPart", "Core" },
        { "UpperTorso", "Core" },
        { "Torso", "Core" },
        { "RightUpperArm", "RightArm" },
        { "LeftLowerArm", "LeftArm" },
        { "RightHand", "RightArm" },
        { "LeftUpperLeg", "LeftLeg" },
        { "RightFoot", "RightLeg" },
        { "Left Arm", "LeftArm" },
        { "Right Leg", "RightLeg" },
        { "SomeRandomPart", "Default" },
    }
    for _, case in ipairs(cases) do
        expect(HitZones.resolve(case[1], nil) == case[2], "classify " .. case[1] .. " -> " .. case[2])
    end
end)

test("hit zone handles hostile input types", function()
    expect(HitZones.resolve(nil, nil) == "Default", "nil part name")
    expect(HitZones.resolve(42, nil) == "Default", "numeric part name")
    expect(HitZones.resolve("Head", 12) == "Head", "numeric attribute ignored")
end)

-- Validation ------------------------------------------------------------------

test("finite number validation rejects bad values", function()
    expect(Validation.isFiniteNumber(1), "1 is finite")
    expect(not Validation.isFiniteNumber(0 / 0), "nan rejected")
    expect(not Validation.isFiniteNumber(math.huge), "inf rejected")
    expect(not Validation.isFiniteNumber("1"), "string rejected")
    expect(not Validation.isFiniteNumber(nil), "nil rejected")
end)

test("vector component validation enforces the limit", function()
    expect(Validation.isFiniteVectorComponents(0, 0, 0), "origin allowed")
    expect(not Validation.isFiniteVectorComponents(1e9, 0, 0), "far origin rejected")
    expect(not Validation.isFiniteVectorComponents(0 / 0, 0, 0), "nan component rejected")
    expect(Validation.isFiniteVectorComponents(60000, 60000, 60000), "limit boundary allowed")
end)

test("fire direction validation requires near unit length", function()
    expect(Validation.isNearUnitVector(0, 0, -1), "unit vector")
    expect(not Validation.isNearUnitVector(0, 0, -2), "long vector rejected")
    expect(not Validation.isNearUnitVector(0, 0, 0), "zero vector rejected")
    expect(not Validation.isNearUnitVector(0 / 0, 0, -1), "nan rejected")
    expect(Validation.isNearUnitVector(0, 0, -1.05), "small rounding allowed")
end)

-- Two bone IK ----------------------------------------------------------------

test("two bone solver preserves bone lengths", function()
    local sx, sy, sz = 0, 0, 0
    local tx, ty, tz = 0, 1, -0.4
    local upper, lower = 1.0, 0.9
    local ex, ey, ez = TwoBone.solve(sx, sy, sz, tx, ty, tz, upper, lower, 0, -1, 0)
    expect(ex ~= nil, "solver returned no elbow")
    local upperLength = math.sqrt((ex - sx) ^ 2 + (ey - sy) ^ 2 + (ez - sz) ^ 2)
    local lowerLength = math.sqrt((ex - tx) ^ 2 + (ey - ty) ^ 2 + (ez - tz) ^ 2)
    expectNear(upperLength, upper, 1e-4, "upper bone length")
    expectNear(lowerLength, lower, 1e-4, "lower bone length")
end)

test("two bone solver bends away from the pole direction", function()
    local ex, ey, ez = TwoBone.solve(0, 0, 0, 0, 0, -2, 1.2, 1.2, 0, -1, 0)
    expect(ey ~= nil, "solver returned no elbow")
    expect(ey < 0, "elbow should bend toward the pole")
end)

test("two bone solver clamps unreachable targets", function()
    local ex, ey, ez = TwoBone.solve(0, 0, 0, 0, 0, -10, 1, 1, 0, 1, 0)
    expect(ex ~= nil, "solver returned no elbow")
    local upperLength = math.sqrt(ex ^ 2 + ey ^ 2 + ez ^ 2)
    expectNear(upperLength, 1, 1e-4, "upper length with unreachable target")
    expect(isFinite(ex) and isFinite(ey) and isFinite(ez), "finite elbow")
end)

test("two bone solver rejects degenerate input", function()
    expect(TwoBone.solve(0, 0, 0, 0, 0, 0, 1, 1, 0, 1, 0) == nil, "zero length target")
    expect(TwoBone.solve(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0) == nil, "zero bone")
end)

test("two bone solver survives a pole parallel to the chain", function()
    local ex, ey, ez = TwoBone.solve(0, 0, 0, 0, 0, -1.6, 1, 1, 0, 0, -1)
    expect(ex ~= nil, "should fall back to a stable perpendicular")
    expect(isFinite(ex) and isFinite(ey) and isFinite(ez), "finite elbow")
end)

-- Footstep timing -------------------------------------------------------------

test("footsteps never play while standing still or airborne", function()
    local still = Footstep.resolve({ moving = false, grounded = true, speed = 0 }, Config.Audio.Footstep)
    expect(still.shouldStep == false, "stationary characters must stay silent")
    expect(still.volume == 0, "stationary volume")

    local air = Footstep.resolve({ moving = true, grounded = false, speed = 16 }, Config.Audio.Footstep)
    expect(air.shouldStep == false, "airborne characters must stay silent")
end)

test("sprint cadence is faster than walk and walk faster than crouch", function()
    local tuning = Config.Audio.Footstep
    local walk = Footstep.resolve({ moving = true, grounded = true, speed = 16 }, tuning)
    local sprint = Footstep.resolve({ moving = true, grounded = true, sprinting = true, speed = 23 }, tuning)
    local crouch = Footstep.resolve({ moving = true, grounded = true, crouching = true, speed = 8 }, tuning)

    expect(walk.shouldStep and sprint.shouldStep and crouch.shouldStep, "all three states step")
    expect(sprint.interval < walk.interval, "sprint must step faster than walk")
    expect(walk.interval < crouch.interval, "walk must step faster than crouch")
    expect(crouch.volume < walk.volume, "crouch footsteps must be quieter")
    expect(crouch.sample == "crouch", "crouch sample")
    expect(sprint.sample == "sprint", "sprint sample")
end)

test("sprint is suppressed while crouching", function()
    local decision = Footstep.resolve(
        { moving = true, grounded = true, sprinting = true, crouching = true, speed = 8 },
        Config.Audio.Footstep
    )
    expect(decision.sample == "crouch", "crouch must win over sprint")
    expect(decision.reason == "crouch", "reason should report crouch")
end)

test("impairment slows the cadence instead of resetting it", function()
    local tuning = Config.Audio.Footstep
    local healthy = Footstep.resolve({ moving = true, grounded = true, speed = 16 }, tuning)
    local impaired = Footstep.resolve({ moving = true, grounded = true, speed = 16 * 0.55 }, tuning)

    expect(impaired.interval > healthy.interval, "slower movement must stretch the interval")
    expect(impaired.interval <= 3, "interval must stay bounded")
    expect(isFinite(impaired.interval), "interval must be finite")
end)

test("metal floors select the metal sample", function()
    local decision = Footstep.resolve({ moving = true, grounded = true, metal = true, speed = 16 }, Config.Audio.Footstep)
    expect(decision.sample == "metal", "metal sample")
end)

test("footstep pitch jitter stays symmetric and bounded", function()
    local decision = Footstep.resolve({ moving = true, grounded = true, speed = 16 }, Config.Audio.Footstep)
    expect(decision.pitchMin < 1 and decision.pitchMax > 1, "jitter must vary the pitch")
    expectNear(decision.pitchMin + decision.pitchMax, 2, 1e-6, "jitter must be centred on 1")
end)

test("footstep resolve tolerates hostile input", function()
    local decision = Footstep.resolve(nil, nil)
    expect(decision.shouldStep == false, "nil input must not step")
    expect(isFinite(decision.interval) and decision.interval > 0, "bounded interval")

    local weird = Footstep.resolve(
        { moving = true, grounded = true, speed = 0 / 0, sprinting = "yes" },
        { WalkInterval = 0 / 0, MinCadenceScale = -4, MaxCadenceScale = 0 / 0 }
    )
    expect(isFinite(weird.interval) and weird.interval > 0, "malformed tuning must fall back")
    expect(isFinite(weird.volume), "malformed volume must fall back")
end)

test("landing impact ignores small drops and scales with fall speed", function()
    local tuning = Config.Audio.Footstep
    expect(Footstep.resolveLanding(3, tuning) == nil, "a hop should stay silent")

    local soft = Footstep.resolveLanding(20, tuning)
    local hard = Footstep.resolveLanding(70, tuning)
    expect(soft ~= nil and hard ~= nil, "real falls should land")
    expect(hard.volume > soft.volume, "harder landings are louder")
    expect(hard.pitch < soft.pitch, "harder landings sit lower")
    expect(Footstep.resolveLanding(nil, nil) == nil, "nil fall speed is silent")
end)

-- Configuration integrity for the newer presentation values -------------------

test("viewmodel presentation tuning is bounded", function()
    local viewmodel = Config.Viewmodel
    expect(viewmodel.CrouchSwayScale > 0 and viewmodel.CrouchSwayScale <= 1, "crouch sway must damp motion")
    expect(viewmodel.AimIdleSwayScale >= 0 and viewmodel.AimIdleSwayScale < 1, "aim must steady idle sway")
    expect(viewmodel.CameraClearance > 0, "camera clearance")
end)

test("audio hierarchy volumes are sane", function()
    local audio = Config.Audio
    for _, key in ipairs({ "MasterVolume", "AmbientVolume", "FootstepVolume", "WeaponVolume", "UiVolume", "FeedbackVolume", "CriticalVolume" }) do
        local value = audio[key]
        expect(type(value) == "number" and value >= 0 and value <= 1, "volume out of range: " .. key)
    end
    expect(audio.AmbientCriticalDuck > 0 and audio.AmbientCriticalDuck < 1, "duck must reduce ambience")
    expect(audio.Footstep.WalkInterval > 0, "walk interval")
    expect(audio.Footstep.SprintInterval < audio.Footstep.WalkInterval, "sprint interval must be tighter")
    expect(audio.Footstep.CrouchInterval > audio.Footstep.WalkInterval, "crouch interval must be looser")
end)

-- Report ---------------------------------------------------------------------

print(string.format("\n%d passed, %d failed", passed, failed))
for _, failure in ipairs(failures) do
    print("\nFAIL: " .. failure)
end

if failed > 0 then
    error(string.format("%d test(s) failed", failed), 0)
end
