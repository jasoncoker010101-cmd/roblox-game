-- Pure movement/camera state solver.
-- The client controller feeds raw input state in and gets back the resolved
-- speeds, field of view and bob weights, so the rules live in one testable
-- place instead of being spread across render loops.

local CharacterState = {}

local function numberOr(value, fallback)
    if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
        return value
    end
    return fallback
end

function CharacterState.solve(input, movement, camera)
    input = input or {}
    movement = movement or {}
    camera = camera or {}

    local walkSpeed = numberOr(movement.WalkSpeed, 16)
    local sprintSpeed = numberOr(movement.SprintSpeed, 23)
    local crouchSpeed = numberOr(movement.CrouchSpeed, 8)
    local impairedMultiplier = numberOr(movement.ImpairedSpeedMultiplier, 0.55)
    local crouchDrop = numberOr(movement.CrouchCameraDrop, 1.15)
    local bobAimScale = numberOr(movement.BobAimScale, 0.22)
    local bobCrouchScale = numberOr(movement.BobCrouchScale, 0.6)
    local bobSprintScale = numberOr(movement.BobSprintScale, 1.25)
    local airborneBobScale = numberOr(movement.AirborneBobScale, 0)
    local bobWalkFrequency = numberOr(movement.BobFrequencyWalk, 8.6)
    local bobSprintFrequency = numberOr(movement.BobFrequencySprint, 11.4)
    local bobCrouchFrequency = numberOr(movement.BobFrequencyCrouch, 6.2)

    local baseFov = numberOr(camera.BaseFov, 70)
    local sprintFov = numberOr(camera.SprintFov, 78)
    local aimFov = numberOr(camera.AimFov, 55)

    local moving = input.moving == true
    local moveMagnitude = math.clamp(numberOr(input.moveMagnitude, moving and 1 or 0), 0, 1)
    if not moving then
        moveMagnitude = 0
    end

    local crouching = input.crouchHeld == true
    local aiming = input.aiming == true
    local sprinting = input.sprintHeld == true and moving and not crouching and not aiming
    local legImpaired = input.legImpaired == true
    local grounded = input.grounded ~= false

    local speed
    if crouching then
        speed = crouchSpeed
    elseif sprinting then
        speed = sprintSpeed
    else
        speed = walkSpeed
    end
    if legImpaired then
        speed *= impairedMultiplier
    end

    local fovTarget
    if aiming then
        fovTarget = aimFov
    elseif sprinting then
        fovTarget = sprintFov
    else
        fovTarget = baseFov
    end

    local bobScale
    if grounded then
        bobScale = moveMagnitude
        if sprinting then
            bobScale *= bobSprintScale
        elseif crouching then
            bobScale *= bobCrouchScale
        end
        if aiming then
            bobScale *= bobAimScale
        end
    else
        bobScale = airborneBobScale
    end

    local bobFrequency = bobWalkFrequency
    if crouching then
        bobFrequency = bobCrouchFrequency
    elseif sprinting then
        bobFrequency = bobSprintFrequency
    end

    return {
        moving = moving,
        sprinting = sprinting,
        crouching = crouching,
        aiming = aiming,
        legImpaired = legImpaired,
        grounded = grounded,
        walkSpeed = speed,
        fovTarget = fovTarget,
        bobScale = math.clamp(bobScale, 0, 2),
        bobFrequency = bobFrequency,
        cameraDrop = crouching and crouchDrop or 0,
        sprintWeight = sprinting and 1 or 0,
        crouchWeight = crouching and 1 or 0,
        aimWeight = aiming and 1 or 0,
        moveWeight = moveMagnitude,
    }
end

return CharacterState
