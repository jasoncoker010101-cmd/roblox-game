-- First-person viewmodel: pulse carbine, avatar arms, pose blending, recoil,
-- reload choreography and visible pulse rounds.
--
-- Every part is camera-locked and anchored, so nothing here can move the
-- character. Arms are rebuilt from the player's own avatar limbs and posed with
-- a two-bone IK solve (ReplicatedStorage/Shooter/TwoBone.lua), which keeps the
-- upper arm, forearm and hand connected instead of floating as separate pieces.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local Shooter = ReplicatedStorage:WaitForChild("Shooter")
local Config = require(Shooter:WaitForChild("Config"))
local TwoBone = require(Shooter:WaitForChild("TwoBone"))

local viewModel = Instance.new("Model")
viewModel.Name = "LocalPulseCarbine"

local viewParts = {}
local armParts = {}

-- Stance targets in camera space.
local HIP_OFFSET = CFrame.new(0.60, -0.50, -1.58) * CFrame.Angles(math.rad(-1), math.rad(-2), math.rad(-2))
local AIM_OFFSET = CFrame.new(0.025, -0.42, -1.58)
local SPRINT_OFFSET = CFrame.new(0.72, -0.66, -1.82) * CFrame.Angles(math.rad(-5), math.rad(-5), math.rad(-10))
local CROUCH_OFFSET = CFrame.new(0.56, -0.56, -1.52) * CFrame.Angles(math.rad(1), math.rad(-3), math.rad(-4))

-- Shoulder anchors and elbow hints, in camera space. Tuned so the arms read as
-- coming from the player's own body rather than floating in front of the lens.
local RIGHT_SHOULDER = Vector3.new(0.56, -0.62, 0.12)
local LEFT_SHOULDER = Vector3.new(-0.56, -0.62, 0.10)
local RIGHT_ELBOW_HINT = Vector3.new(1, -0.85, 0.15)
local LEFT_ELBOW_HINT = Vector3.new(-1, -0.85, 0.15)

-- Grip points in weapon space.
local RIGHT_HAND_GRIP = Vector3.new(0.10, -0.30, 0.17)
local LEFT_HAND_SUPPORT = Vector3.new(-0.15, -0.24, -0.54)
local LEFT_HAND_CELL = Vector3.new(-0.05, -0.40, -0.16)

local charcoal = Color3.fromRGB(32, 39, 48)
local darkMetal = Color3.fromRGB(19, 24, 31)
local steel = Color3.fromRGB(78, 91, 105)
local cyan = Color3.fromRGB(62, 220, 235)
local amber = Color3.fromRGB(255, 177, 74)

local function addViewPart(name, size, color, localOffset, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.Shape = shape or Enum.PartType.Block
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Parent = viewModel

    table.insert(viewParts, {
        Part = part,
        Offset = localOffset,
        Name = name,
    })
end

-- Weapon geometry -------------------------------------------------------------

addViewPart("MainReceiver", Vector3.new(0.36, 0.27, 0.78), charcoal, CFrame.new(0, 0, 0))
addViewPart("UpperHousing", Vector3.new(0.30, 0.11, 0.64), steel, CFrame.new(0, 0.18, -0.04))
addViewPart("ChargingBolt", Vector3.new(0.11, 0.055, 0.22), steel, CFrame.new(0, 0.245, 0.20))
addViewPart("FrontShroud", Vector3.new(0.29, 0.21, 0.56), darkMetal, CFrame.new(0, 0.015, -0.66))
addViewPart("RearStock", Vector3.new(0.32, 0.20, 0.42), darkMetal, CFrame.new(0, 0.005, 0.55))
addViewPart("LowerReceiver", Vector3.new(0.26, 0.12, 0.40), steel, CFrame.new(0, -0.17, 0.02))
addViewPart("Grip", Vector3.new(0.19, 0.34, 0.22), darkMetal, CFrame.new(0.10, -0.31, 0.19) * CFrame.Angles(math.rad(-9), 0, math.rad(-5)))
addViewPart("EnergyCell", Vector3.new(0.22, 0.29, 0.25), charcoal, CFrame.new(-0.015, -0.27, -0.18))
addViewPart("CellWindow", Vector3.new(0.035, 0.16, 0.13), cyan, CFrame.new(-0.137, -0.25, -0.18), Enum.Material.Neon)
addViewPart("SightBase", Vector3.new(0.16, 0.08, 0.20), darkMetal, CFrame.new(0, 0.28, -0.10))
addViewPart("SightGlass", Vector3.new(0.12, 0.10, 0.12), cyan, CFrame.new(0, 0.34, -0.10), Enum.Material.Neon)
addViewPart("SidePanelLeft", Vector3.new(0.045, 0.15, 0.34), steel, CFrame.new(-0.205, 0.015, -0.12))
addViewPart("SidePanelRight", Vector3.new(0.045, 0.15, 0.34), steel, CFrame.new(0.205, 0.015, -0.12))
addViewPart("FrontIndicator", Vector3.new(0.08, 0.07, 0.24), cyan, CFrame.new(0, 0.13, -0.74), Enum.Material.Neon)
addViewPart("MuzzleRing", Vector3.new(0.25, 0.20, 0.09), amber, CFrame.new(0, 0.015, -0.99), Enum.Material.Neon)
addViewPart("Barrel", Vector3.new(0.15, 0.14, 0.38), steel, CFrame.new(0, 0.015, -0.82))
addViewPart("TopRail", Vector3.new(0.12, 0.035, 0.52), darkMetal, CFrame.new(0, 0.255, -0.30))
addViewPart("RearSight", Vector3.new(0.15, 0.07, 0.08), charcoal, CFrame.new(0, 0.31, 0.12))
addViewPart("GripInset", Vector3.new(0.035, 0.22, 0.13), steel, CFrame.new(0.202, -0.31, 0.20))
addViewPart("LeftVentA", Vector3.new(0.025, 0.035, 0.20), cyan, CFrame.new(-0.235, 0.045, -0.25), Enum.Material.Neon)
addViewPart("LeftVentB", Vector3.new(0.025, 0.035, 0.20), cyan, CFrame.new(-0.235, -0.015, -0.25), Enum.Material.Neon)
addViewPart("RightVentA", Vector3.new(0.025, 0.035, 0.20), cyan, CFrame.new(0.235, 0.045, -0.25), Enum.Material.Neon)
addViewPart("RightVentB", Vector3.new(0.025, 0.035, 0.20), cyan, CFrame.new(0.235, -0.015, -0.25), Enum.Material.Neon)
addViewPart("CellLatch", Vector3.new(0.08, 0.055, 0.12), amber, CFrame.new(0, -0.12, -0.18), Enum.Material.Neon)

-- Arm cloning ----------------------------------------------------------------

local function stripRigging(instance)
    for _, descendant in ipairs(instance:GetDescendants()) do
        if descendant:IsA("JointInstance")
            or descendant:IsA("Constraint")
            or descendant:IsA("WeldConstraint")
            or descendant:IsA("Script")
            or descendant:IsA("LocalScript") then
            descendant:Destroy()
        end
    end
end

local function addArmClone(character, sourceName, side, grip)
    local source = character:FindFirstChild(sourceName)
    if not source or not source:IsA("BasePart") then
        return false
    end

    local clone = source:Clone()
    clone.Name = "Viewmodel" .. sourceName:gsub("%s", "")
    clone.Anchored = true
    clone.CanCollide = false
    clone.CanTouch = false
    clone.CanQuery = false
    clone.CastShadow = false
    clone.Massless = true
    clone.Transparency = 0
    clone.LocalTransparencyModifier = 0

    -- A cloned avatar limb must stay a completely separate visual part: strip
    -- copied joints so it cannot connect the live character to the viewmodel.
    stripRigging(clone)

    clone.AssemblyLinearVelocity = Vector3.zero
    clone.AssemblyAngularVelocity = Vector3.zero
    clone.Parent = viewModel

    table.insert(armParts, {
        Part = clone,
        SourceName = sourceName,
        Side = side,
        Grip = grip,
        Length = source.Size.Y,
        IsBlock = source.ClassName == "Part",
        BaseSize = source.Size,
    })
    return true
end

local function clearArmClones()
    for _, entry in ipairs(armParts) do
        if entry.Part then
            entry.Part:Destroy()
        end
    end
    table.clear(armParts)
end

local armLayouts = {}

local function rebuildArmClones(character)
    clearArmClones()
    armLayouts = {}

    if not character then
        return
    end

    local hasR15 = character:FindFirstChild("RightHand") ~= nil and character:FindFirstChild("LeftHand") ~= nil

    if hasR15 then
        armLayouts.right = {
            upper = "RightUpperArm",
            lower = "RightLowerArm",
            hand = "RightHand",
            shoulder = RIGHT_SHOULDER,
            elbowHint = RIGHT_ELBOW_HINT,
            grip = RIGHT_HAND_GRIP,
        }
        armLayouts.left = {
            upper = "LeftUpperArm",
            lower = "LeftLowerArm",
            hand = "LeftHand",
            shoulder = LEFT_SHOULDER,
            elbowHint = LEFT_ELBOW_HINT,
            grip = LEFT_HAND_SUPPORT,
        }
    else
        -- R6 avatars have one arm part per side.
        armLayouts.right = {
            upper = "Right Arm",
            lower = nil,
            hand = nil,
            shoulder = RIGHT_SHOULDER,
            elbowHint = RIGHT_ELBOW_HINT,
            grip = RIGHT_HAND_GRIP,
        }
        armLayouts.left = {
            upper = "Left Arm",
            lower = nil,
            hand = nil,
            shoulder = LEFT_SHOULDER,
            elbowHint = LEFT_ELBOW_HINT,
            grip = LEFT_HAND_SUPPORT,
        }
    end

    for side, layout in pairs(armLayouts) do
        layout.sideName = side
        addArmClone(character, layout.upper, side, layout.grip)
        if layout.lower then
            addArmClone(character, layout.lower, side, layout.grip)
        end
        if layout.hand then
            addArmClone(character, layout.hand, side, layout.grip)
        end
    end
end

local function prepareCharacterArms(character)
    task.spawn(function()
        character:WaitForChild("Humanoid", 10)
        task.wait(0.15)
        if player.Character == character then
            rebuildArmClones(character)
        end
    end)
end

player.CharacterAdded:Connect(prepareCharacterArms)
player.CharacterRemoving:Connect(clearArmClones)
if player.Character then
    prepareCharacterArms(player.Character)
end

-- Visible rounds --------------------------------------------------------------

local function drawBullet(startPosition, endPosition)
    if typeof(startPosition) ~= "Vector3" or typeof(endPosition) ~= "Vector3" then
        return
    end

    local travel = endPosition - startPosition
    if travel.Magnitude < 0.1 then
        return
    end

    local direction = travel.Unit
    local bullet = Instance.new("Part")
    bullet.Name = "VisualPulseRound"
    bullet.Shape = Enum.PartType.Ball
    bullet.Size = Vector3.new(0.10, 0.10, 0.24)
    bullet.Material = Enum.Material.Neon
    bullet.Color = amber
    bullet.Anchored = true
    bullet.CanCollide = false
    bullet.CanTouch = false
    bullet.CanQuery = false
    bullet.CastShadow = false
    bullet.CFrame = CFrame.lookAt(startPosition, endPosition)

    local trailStart = Instance.new("Attachment")
    trailStart.Position = Vector3.new(0, 0, 0.10)
    trailStart.Parent = bullet

    local trailEnd = Instance.new("Attachment")
    trailEnd.Position = Vector3.new(0, 0, -0.10)
    trailEnd.Parent = bullet

    local trail = Instance.new("Trail")
    trail.Attachment0 = trailStart
    trail.Attachment1 = trailEnd
    trail.Color = ColorSequence.new(amber, cyan)
    trail.Transparency = NumberSequence.new(0.08, 1)
    trail.Lifetime = 0.09
    trail.LightEmission = 1
    trail.FaceCamera = true
    trail.WidthScale = NumberSequence.new(0.65, 0)
    trail.Parent = bullet

    bullet.Parent = workspace

    local flash = Instance.new("Part")
    flash.Name = "MuzzleFlash"
    flash.Shape = Enum.PartType.Ball
    flash.Size = Vector3.new(0.10, 0.10, 0.10)
    flash.Material = Enum.Material.Neon
    flash.Color = amber
    flash.Anchored = true
    flash.CanCollide = false
    flash.CanTouch = false
    flash.CanQuery = false
    flash.CastShadow = false
    flash.CFrame = CFrame.new(startPosition)
    flash.Parent = workspace

    local flashTween = TweenService:Create(
        flash,
        TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Size = Vector3.new(0.34, 0.34, 0.34), Transparency = 1 }
    )
    flashTween:Play()
    Debris:AddItem(flash, 0.12)

    local flightTime = math.clamp(travel.Magnitude / 1800, 0.045, 0.13)
    local bulletTween = TweenService:Create(
        bullet,
        TweenInfo.new(flightTime, Enum.EasingStyle.Linear),
        { CFrame = CFrame.lookAt(endPosition, endPosition + direction) }
    )
    bulletTween:Play()
    Debris:AddItem(bullet, flightTime + 0.16)
end

local muzzleWorldPosition = nil

local function connectShotFx()
    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local shotFxRemote = remotes:WaitForChild(Config.Remotes.ShotFX)
    shotFxRemote.OnClientEvent:Connect(function(shooter, serverStart, endPosition)
        local startPosition = serverStart
        if shooter == player and muzzleWorldPosition then
            startPosition = muzzleWorldPosition
        end
        drawBullet(startPosition, endPosition)
    end)
end

task.spawn(connectShotFx)

-- Pose state ------------------------------------------------------------------

local currentStance = HIP_OFFSET
local animationClock = 0
local idleClock = 0
local bobStrength = 0
local recoilAmount = 0
local reloading = false
local reloadStartedAt = 0
local reloadDip = 0

local lastShotTick = player:GetAttribute("ShotTick") or 0

local function smoothAlpha(deltaTime, rate)
    return 1 - math.exp(-rate * math.min(deltaTime, 0.1))
end

local function smooth01(value)
    local alpha = math.clamp(value, 0, 1)
    return alpha * alpha * (3 - 2 * alpha)
end

-- Builds a connected limb segment between two world positions.
local function boneCFrame(fromPosition, toPosition)
    local delta = toPosition - fromPosition
    local length = delta.Magnitude
    if length < 1e-4 then
        return nil, 0
    end

    local yAxis = delta.Unit
    local reference = if math.abs(yAxis.Y) > 0.99 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
    local xAxis = yAxis:Cross(reference)
    if xAxis.Magnitude < 1e-4 then
        xAxis = Vector3.new(1, 0, 0)
    end
    xAxis = xAxis.Unit
    local zAxis = xAxis:Cross(yAxis).Unit

    return CFrame.fromMatrix((fromPosition + toPosition) / 2, xAxis, yAxis, zAxis), length
end

local function findArmPart(side, sourceName)
    for _, entry in ipairs(armParts) do
        if entry.Side == side and entry.SourceName == sourceName then
            return entry
        end
    end
    return nil
end

-- Upper arm: solves the elbow and derives the wrist so the chain stays
-- connected even when the target is out of reach.
local function poseUpperArm(entry, layout, shoulderWorld, handWorld)
    local upperLength = if entry.IsBlock and entry.Length > 0.2
        then entry.Length
        else Config.Viewmodel.FallbackUpperArmLength

    local lowerEntry = layout.lower and findArmPart(layout.sideName, layout.lower)
    local lowerLength = if lowerEntry and lowerEntry.IsBlock and lowerEntry.Length > 0.2
        then lowerEntry.Length
        else Config.Viewmodel.FallbackLowerArmLength

    local elbowX, elbowY, elbowZ = TwoBone.solve(
        shoulderWorld.X, shoulderWorld.Y, shoulderWorld.Z,
        handWorld.X, handWorld.Y, handWorld.Z,
        upperLength, lowerLength,
        layout.elbowWorld.X, layout.elbowWorld.Y, layout.elbowWorld.Z
    )

    if not elbowX then
        return
    end

    local elbow = Vector3.new(elbowX, elbowY, elbowZ)
    local frame, length = boneCFrame(shoulderWorld, elbow)
    if not frame then
        return
    end

    entry.Part.CFrame = frame
    if entry.IsBlock then
        entry.Part.Size = Vector3.new(entry.BaseSize.X, math.max(length, 0.1), entry.BaseSize.Z)
    end

    local direction = handWorld - elbow
    layout.elbow = elbow
    layout.wrist = if direction.Magnitude > 1e-4
        then elbow + direction.Unit * lowerLength
        else handWorld
end

local function poseLowerArm(entry, layout, handWorld)
    local elbow = layout.elbow
    if not elbow then
        return
    end

    local wrist = layout.wrist or handWorld
    local frame, length = boneCFrame(elbow, wrist)
    if not frame then
        return
    end

    entry.Part.CFrame = frame
    if entry.IsBlock then
        entry.Part.Size = Vector3.new(entry.BaseSize.X, math.max(length, 0.1), entry.BaseSize.Z)
    end
end

local function poseHand(entry, layout, handWorld, weaponCFrame)
    local wrist = layout.wrist or handWorld

    -- The hand continues the forearm rather than inheriting the weapon's
    -- rotation outright. Snapping the hand to the gun made the wrist read as a
    -- broken joint whenever the weapon angled away from the arm, so the hand
    -- now keeps the forearm as its up axis and only takes its facing from the
    -- weapon. This keeps the wrist continuous during aim, sprint and reload.
    local handCFrame = nil
    if layout.elbow then
        local forearm = wrist - layout.elbow
        if forearm.Magnitude > 1e-4 then
            local up = forearm.Unit
            local forward = weaponCFrame.LookVector
            local projected = forward - up * forward:Dot(up)
            if projected.Magnitude < 1e-3 then
                local fallback = weaponCFrame.UpVector
                projected = fallback - up * fallback:Dot(up)
            end
            if projected.Magnitude > 1e-3 then
                handCFrame = CFrame.lookAt(wrist, wrist + projected.Unit, up)
            end
        end
    end

    entry.Part.CFrame = handCFrame or (CFrame.new(wrist) * weaponCFrame.Rotation)
    if entry.IsBlock then
        entry.Part.Size = entry.BaseSize
    end
end

local function poseR6Arm(entry, shoulderWorld, handWorld)
    local frame = boneCFrame(shoulderWorld, handWorld)
    if frame then
        entry.Part.CFrame = frame
        if entry.IsBlock then
            entry.Part.Size = entry.BaseSize
        end
    end
end

local function updateViewmodel(deltaTime)
    local currentCamera = workspace.CurrentCamera
    if not currentCamera then
        return
    end

    if viewModel.Parent ~= currentCamera then
        viewModel.Parent = currentCamera
    end

    if player:GetAttribute("Deployed") ~= true then
        for _, entry in ipairs(viewParts) do
            entry.Part.LocalTransparencyModifier = 1
        end
        for _, entry in ipairs(armParts) do
            if entry.Part then
                entry.Part.LocalTransparencyModifier = 1
            end
        end
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if not humanoid or humanoid.Health <= 0 then
        for _, entry in ipairs(viewParts) do
            entry.Part.LocalTransparencyModifier = 1
        end
        for _, entry in ipairs(armParts) do
            if entry.Part then
                entry.Part.LocalTransparencyModifier = 1
            end
        end
        return
    end

    for _, entry in ipairs(viewParts) do
        entry.Part.LocalTransparencyModifier = 0
    end
    for _, entry in ipairs(armParts) do
        if entry.Part then
            entry.Part.LocalTransparencyModifier = 0
        end
    end

    local aiming = player:GetAttribute("IsAiming") == true
    local moving = humanoid.MoveDirection.Magnitude > 0.05
    local sprinting = humanoid:GetAttribute("IsSprinting") == true
    local crouching = humanoid:GetAttribute("IsCrouching") == true
    local moveAmount = if moving then math.clamp(humanoid.MoveDirection.Magnitude, 0, 1) else 0

    -- Shot feedback is driven by the published shot counter, so this script
    -- does not need to duplicate firing logic.
    local shotTick = player:GetAttribute("ShotTick") or 0
    if shotTick > lastShotTick then
        recoilAmount = math.min(recoilAmount + Config.Weapon.RecoilKick * (shotTick - lastShotTick), Config.Weapon.RecoilMax)
    end
    lastShotTick = shotTick

    reloading = player:GetAttribute("Reloading") == true
    local reloadStartedAtServer = player:GetAttribute("ReloadStartedAt") or 0
    if reloading and reloadStartedAtServer > 0 then
        reloadStartedAt = reloadStartedAtServer
    elseif not reloading then
        reloadStartedAt = 0
    end

    local reloadProgress = 0
    if reloading and reloadStartedAt > 0 then
        reloadProgress = math.clamp((workspace:GetServerTimeNow() - reloadStartedAt) / Config.Weapon.ReloadSeconds, 0, 1)
    end

    -- Blend stance instead of switching: Lerp on CFrame plus an exponential
    -- alpha means sprint/aim/crouch transitions are continuous.
    local targetStance = HIP_OFFSET
    if aiming then
        targetStance = AIM_OFFSET
    elseif sprinting then
        targetStance = SPRINT_OFFSET
    elseif crouching then
        targetStance = CROUCH_OFFSET
    end
    currentStance = currentStance:Lerp(targetStance, smoothAlpha(deltaTime, Config.Viewmodel.BlendSmoothing))

    recoilAmount = math.max(0, recoilAmount - deltaTime * Config.Weapon.RecoilRecovery)
    local recoilWeight = math.clamp(recoilAmount / Config.Weapon.RecoilMax, 0, 1)

    animationClock += deltaTime * (if sprinting then 11 else 7.5)
    idleClock += deltaTime

    -- Movement sway follows the stance: sprinting exaggerates it, crouching
    -- settles it, aiming suppresses it. The weapon should never bob as hard in a
    -- stable firing stance as it does while running.
    local stanceSwayScale = 1
    if sprinting then
        stanceSwayScale = Config.Viewmodel.SprintSwayScale
    elseif crouching then
        stanceSwayScale = Config.Viewmodel.CrouchSwayScale
    end

    local targetBobStrength = if moving then moveAmount * stanceSwayScale else 0
    if aiming then
        targetBobStrength *= Config.Viewmodel.AimSwayScale
    end
    bobStrength += (targetBobStrength - bobStrength) * smoothAlpha(deltaTime, 7)

    local swayX = math.sin(animationClock) * Config.Viewmodel.BobHorizontal * bobStrength
    local swayY = math.abs(math.cos(animationClock * 2)) * Config.Viewmodel.BobVertical * bobStrength
    local idleSwayScale = if aiming then Config.Viewmodel.AimIdleSwayScale else 1
    local idleSway = math.sin(idleClock * 1.15) * Config.Viewmodel.IdleSway * idleSwayScale
    local movementOffset = CFrame.new(swayX, swayY + idleSway, 0)
        * CFrame.Angles(math.rad(-swayY * 22), math.rad(swayX * 12), math.rad(-swayX * 26))

    local recoilOffset = CFrame.new(0, -0.028 * recoilWeight, 0.07 * recoilWeight)
        * CFrame.Angles(math.rad(-2.2 * recoilWeight), 0, math.rad(-0.4 * recoilWeight))

    -- Reload dip eases in and out; `reloadDip` is smoothed so an interrupted
    -- reload settles back instead of snapping upright.
    local targetDip = math.sin(math.pi * reloadProgress)
    reloadDip += (targetDip - reloadDip) * smoothAlpha(deltaTime, 12)

    local lowerPhase = smooth01(reloadProgress / 0.20)
    local settlePhase = smooth01((reloadProgress - 0.78) / 0.22)
    local reloadOffset = CFrame.new(-0.055 * reloadDip, -0.24 * reloadDip, 0.08 * reloadDip)
        * CFrame.Angles(math.rad(15 * reloadDip), math.rad(-10 * reloadDip), math.rad(-16 * reloadDip))

    local renderedWeaponCFrame = currentCamera.CFrame
        * currentStance
        * movementOffset
        * reloadOffset
        * recoilOffset

    local cellOut = smooth01((reloadProgress - 0.18) / 0.18)
    local cellReturn = smooth01((reloadProgress - 0.61) / 0.18)
    cellOut = cellOut * (1 - cellReturn)
    local cellOffset = CFrame.new(0.035 * cellOut, -0.42 * cellOut, 0.08 * cellOut)
        * CFrame.Angles(math.rad(12 * cellOut), 0, math.rad(5 * cellOut))

    muzzleWorldPosition = (renderedWeaponCFrame * CFrame.new(0, 0.015, -1.06)).Position

    for _, entry in ipairs(viewParts) do
        local partOffset = entry.Offset
        if entry.Name == "EnergyCell" or entry.Name == "CellWindow" then
            partOffset = partOffset * cellOffset
        elseif entry.Name == "CellLatch" then
            partOffset = partOffset * CFrame.new(0, -0.035 * cellOut, 0)
        elseif entry.Name == "ChargingBolt" then
            local boltTravel = math.max(recoilWeight, lowerPhase * (1 - settlePhase) * 0.25)
            partOffset = partOffset * CFrame.new(0, 0, 0.085 * boltTravel)
        end
        entry.Part.CFrame = renderedWeaponCFrame * partOffset
    end

    -- Arms -------------------------------------------------------------------
    local cameraCFrame = currentCamera.CFrame

    for side, layout in pairs(armLayouts) do
        local shoulderWorld = (cameraCFrame * CFrame.new(layout.shoulder)).Position
        layout.elbowWorld = cameraCFrame:VectorToWorldSpace(layout.elbowHint)
        layout.elbow = nil
        layout.wrist = nil

        local gripPoint = layout.grip
        if side == "left" then
            -- During a reload the support hand travels down to the energy cell.
            gripPoint = LEFT_HAND_SUPPORT:Lerp(LEFT_HAND_CELL, cellOut)
        end

        local handWorld = (renderedWeaponCFrame * CFrame.new(gripPoint)).Position

        -- Keep the hand in front of the camera plane so the support hand never
        -- pokes through the lens during the reload reach.
        local cameraSpace = cameraCFrame:PointToObjectSpace(handWorld)
        local clearance = Config.Viewmodel.CameraClearance
        if cameraSpace.Z > -clearance then
            local corrected = cameraCFrame:PointToWorldSpace(Vector3.new(cameraSpace.X, cameraSpace.Y, -clearance))
            handWorld = corrected
        end

        local upperEntry = findArmPart(side, layout.upper)
        if upperEntry then
            poseUpperArm(upperEntry, layout, shoulderWorld, handWorld)
        end

        if layout.lower then
            local lowerEntry = findArmPart(side, layout.lower)
            if lowerEntry then
                poseLowerArm(lowerEntry, layout, handWorld)
            elseif upperEntry then
                poseR6Arm(upperEntry, shoulderWorld, handWorld)
            end
        elseif upperEntry then
            poseR6Arm(upperEntry, shoulderWorld, handWorld)
        end

        if layout.hand then
            local handEntry = findArmPart(side, layout.hand)
            if handEntry then
                poseHand(handEntry, layout, handWorld, renderedWeaponCFrame)
            end
        end
    end
end

local camera = workspace.CurrentCamera
if camera then
    viewModel.Parent = camera
end

RunService:BindToRenderStep("ShooterViewmodel", Enum.RenderPriority.Camera.Value + 1, updateViewmodel)

player.CharacterAdded:Connect(function()
    recoilAmount = 0
    reloadDip = 0
    reloadStartedAt = 0
    currentStance = HIP_OFFSET
    lastShotTick = 0
    bobStrength = 0
    animationClock = 0
    idleClock = 0
end)
