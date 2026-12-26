local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild("Shoot")
local treatRemote = remotes:WaitForChild("Treat")
local stateRemote = remotes:WaitForChild("State")
local reloadRemote = remotes:WaitForChild("Reload")
local weaponStateRemote = remotes:WaitForChild("WeaponState")
local shotFxRemote = remotes:WaitForChild("ShotFX")
local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))

player.CameraMode = Enum.CameraMode.LockFirstPerson
player:SetAttribute("IsAiming", false)

local blur = Instance.new("BlurEffect")
blur.Name = "InjuryBlur"
blur.Size = 0
blur.Parent = Lighting

local gui = Instance.new("ScreenGui")
gui.Name = "ShooterHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local warning = Instance.new("TextLabel")
warning.Name = "StatusWarning"
warning.Size = UDim2.fromOffset(330, 66)
warning.Position = UDim2.new(0.5, -165, 0.13, 0)
warning.BackgroundColor3 = Color3.fromRGB(35, 12, 12)
warning.BackgroundTransparency = 0.2
warning.TextColor3 = Color3.fromRGB(255, 110, 110)
warning.Font = Enum.Font.GothamBold
warning.TextScaled = true
warning.Visible = false
warning.Parent = gui

local crosshair = Instance.new("TextLabel")
crosshair.Name = "Crosshair"
crosshair.Size = UDim2.fromOffset(30, 30)
crosshair.Position = UDim2.new(0.5, -15, 0.5, -15)
crosshair.BackgroundTransparency = 1
crosshair.Text = "+"
crosshair.TextColor3 = Color3.fromRGB(235, 240, 245)
crosshair.TextStrokeTransparency = 0.35
crosshair.Font = Enum.Font.Gotham
crosshair.TextSize = 22
crosshair.Parent = gui

local ammoLabel = Instance.new("TextLabel")
ammoLabel.Name = "Ammo"
ammoLabel.Size = UDim2.fromOffset(190, 48)
ammoLabel.Position = UDim2.new(1, -212, 1, -82)
ammoLabel.BackgroundColor3 = Color3.fromRGB(18, 22, 28)
ammoLabel.BackgroundTransparency = 0.18
ammoLabel.TextColor3 = Color3.fromRGB(245, 247, 250)
ammoLabel.Font = Enum.Font.GothamBold
ammoLabel.TextSize = 25
ammoLabel.TextXAlignment = Enum.TextXAlignment.Center
ammoLabel.Text = "-- / --"
ammoLabel.Parent = gui

local weaponStatus = Instance.new("TextLabel")
weaponStatus.Name = "WeaponStatus"
weaponStatus.Size = UDim2.fromOffset(190, 22)
weaponStatus.Position = UDim2.new(1, -212, 1, -108)
weaponStatus.BackgroundTransparency = 1
weaponStatus.TextColor3 = Color3.fromRGB(220, 225, 230)
weaponStatus.Font = Enum.Font.Gotham
weaponStatus.TextSize = 14
weaponStatus.TextXAlignment = Enum.TextXAlignment.Right
weaponStatus.Text = ""
weaponStatus.Parent = gui

local magazine = Config.Weapon.MagazineSize
local reserve = Config.Weapon.ReserveAmmo
local isReloading = false
local firing = false
local aiming = false
local critical = false
local bleedoutEnd = 0
local armImpaired = false
local legImpaired = false
local recoilAmount = 0
local reloadStartedAt = 0

local function updateAmmoHud()
    ammoLabel.Text = string.format("%02d  /  %03d", magazine, reserve)

    if isReloading then
        weaponStatus.Text = "RELOADING"
    elseif magazine <= 0 and reserve > 0 then
        weaponStatus.Text = "PRESS R TO RELOAD"
    elseif reserve <= 0 and magazine <= 0 then
        weaponStatus.Text = "EMPTY"
    else
        weaponStatus.Text = ""
    end
end

local function setAiming(enabled)
    aiming = enabled
    player:SetAttribute("IsAiming", enabled)
end

local function fireOnce()
    if isReloading or magazine <= 0 then
        return
    end

    local camera = workspace.CurrentCamera
    if not camera then
        return
    end

    shootRemote:FireServer(camera.CFrame.Position, camera.CFrame.LookVector)
    recoilAmount = math.min(recoilAmount + 1.8, 3.4)
end

local function beginFiring()
    if firing then
        return
    end

    firing = true
    task.spawn(function()
        while firing do
            if isReloading or magazine <= 0 then
                break
            end

            fireOnce()
            task.wait(Config.Weapon.FireCooldown)
        end
        firing = false
    end)
end

local function requestReload()
    if not isReloading and magazine < Config.Weapon.MagazineSize and reserve > 0 then
        reloadRemote:FireServer()
    end
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed or UserInputService:GetFocusedTextBox() then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        beginFiring()
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        setAiming(true)
    elseif input.KeyCode == Enum.KeyCode.R then
        requestReload()
    elseif input.KeyCode == Enum.KeyCode.G and critical then
        treatRemote:FireServer()
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        firing = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        setAiming(false)
    end
end)

UserInputService.WindowFocusReleased:Connect(function()
    firing = false
    setAiming(false)
end)

weaponStateRemote.OnClientEvent:Connect(function(state)
    if typeof(state) ~= "table" then
        return
    end

    magazine = state.Magazine or magazine
    reserve = state.Reserve or reserve

    local serverReloading = state.Reloading == true
    if serverReloading and not isReloading then
        reloadStartedAt = os.clock()
    elseif not serverReloading then
        reloadStartedAt = 0
    end
    isReloading = serverReloading

    updateAmmoHud()
end)

stateRemote.OnClientEvent:Connect(function(character, state, value)
    if character ~= player.Character then
        return
    end

    if state == "Critical" then
        critical = value ~= false
        if critical then
            bleedoutEnd = workspace:GetServerTimeNow() + value
            blur.Size = 5
        else
            bleedoutEnd = 0
            blur.Size = 0
        end
    elseif state == "ArmImpaired" then
        armImpaired = value == true
    elseif state == "LegImpaired" then
        legImpaired = value == true
    end
end)

player.CharacterAdded:Connect(function()
    critical = false
    bleedoutEnd = 0
    armImpaired = false
    legImpaired = false
    blur.Size = 0
    setAiming(false)
end)

task.spawn(function()
    while true do
        if critical then
            local remaining = math.max(0, math.ceil(bleedoutEnd - workspace:GetServerTimeNow()))
            warning.Text = "CRITICAL STATUS  •  " .. remaining .. "s\nPress G to stabilize"
            warning.Visible = true
            blur.Size = math.clamp(5 + (30 - remaining) * 0.35, 5, 16)
        elseif armImpaired then
            warning.Text = "ARM IMPAIRED"
            warning.Visible = true
        elseif legImpaired then
            warning.Text = "LEG IMPAIRED"
            warning.Visible = true
        else
            warning.Visible = false
            blur.Size = 0
        end
        task.wait(0.1)
    end
end)

-- Local-only first-person model. All visible shots are cosmetic;
-- the server raycast remains responsible for deciding hits.
local viewModel = Instance.new("Model")
viewModel.Name = "LocalPulseCarbine"

local viewParts = {}
local armParts = {}
local currentWeaponCFrame = nil
local muzzleWorldPosition = nil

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

local charcoal = Color3.fromRGB(32, 39, 48)
local darkMetal = Color3.fromRGB(19, 24, 31)
local steel = Color3.fromRGB(78, 91, 105)
local cyan = Color3.fromRGB(62, 220, 235)
local amber = Color3.fromRGB(255, 177, 74)

-- A fictional compact pulse carbine, built from clean, joined-looking shapes.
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

local function addArmClone(character, sourceName, offset)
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

    -- A cloned avatar limb must be a completely separate visual part.
    -- Strip copied rig joints/constraints so it cannot connect the live character
    -- to the anchored first-person viewmodel.
    for _, descendant in ipairs(clone:GetDescendants()) do
        if descendant:IsA("JointInstance")
            or descendant:IsA("Constraint")
            or descendant:IsA("WeldConstraint")
            or descendant:IsA("Script")
            or descendant:IsA("LocalScript") then
            descendant:Destroy()
        end
    end

    clone.AssemblyLinearVelocity = Vector3.zero
    clone.AssemblyAngularVelocity = Vector3.zero
    clone.Parent = viewModel
    table.insert(armParts, {
        Part = clone,
        Offset = offset,
        SourceName = sourceName,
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

local function rebuildArmClones(character)
    clearArmClones()
    if not character then
        return
    end

    local hasR15 = character:FindFirstChild("RightHand") ~= nil
        and character:FindFirstChild("LeftHand") ~= nil

    if hasR15 then
        -- Clone the player's actual avatar limbs so their hand style and skin tone match.
        -- Right hand sits on the grip and trigger area.
        addArmClone(character, "RightUpperArm", CFrame.new(0.47, -0.57, 0.62) * CFrame.Angles(math.rad(8), 0, math.rad(-24)))
        addArmClone(character, "RightLowerArm", CFrame.new(0.29, -0.43, 0.37) * CFrame.Angles(math.rad(-8), 0, math.rad(-12)))
        addArmClone(character, "RightHand", CFrame.new(0.10, -0.31, 0.16) * CFrame.Angles(0, 0, math.rad(-8)))

        -- Left hand supports the front shroud, then reaches down to the energy cell on reload.
        addArmClone(character, "LeftUpperArm", CFrame.new(-0.47, -0.56, 0.28) * CFrame.Angles(math.rad(8), 0, math.rad(25)))
        addArmClone(character, "LeftLowerArm", CFrame.new(-0.32, -0.42, -0.16) * CFrame.Angles(math.rad(-8), 0, math.rad(12)))
        addArmClone(character, "LeftHand", CFrame.new(-0.17, -0.27, -0.50) * CFrame.Angles(0, 0, math.rad(8)))
    else
        -- R6 avatars use one arm part per side.
        addArmClone(character, "Right Arm", CFrame.new(0.17, -0.40, 0.18) * CFrame.Angles(math.rad(8), 0, math.rad(-13)))
        addArmClone(character, "Left Arm", CFrame.new(-0.30, -0.41, -0.34) * CFrame.Angles(math.rad(-8), 0, math.rad(13)))
    end
end

local function prepareCharacterArms(character)
    task.spawn(function()
        character:WaitForChild("Humanoid", 10)
        task.wait(0.15)
        rebuildArmClones(character)
    end)
end

player.CharacterAdded:Connect(prepareCharacterArms)
if player.Character then
    prepareCharacterArms(player.Character)
end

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

shotFxRemote.OnClientEvent:Connect(function(shooter, serverStart, endPosition)
    local startPosition = serverStart
    if shooter == player and muzzleWorldPosition then
        startPosition = muzzleWorldPosition
    end
    drawBullet(startPosition, endPosition)
end)

local hipOffset = CFrame.new(0.60, -0.50, -1.58) * CFrame.Angles(math.rad(-1), math.rad(-2), math.rad(-2))
local aimOffset = CFrame.new(0.025, -0.42, -1.58)
local sprintOffset = CFrame.new(0.72, -0.66, -1.82) * CFrame.Angles(math.rad(-5), math.rad(-5), math.rad(-10))
local animationClock = 0
local previousReloading = false

local function smooth01(value)
    local alpha = math.clamp(value, 0, 1)
    return alpha * alpha * (3 - 2 * alpha)
end

local camera = workspace.CurrentCamera
if camera then
    viewModel.Parent = camera
end

RunService:BindToRenderStep("ShooterViewmodel", Enum.RenderPriority.Camera.Value + 1, function(deltaTime)
    local currentCamera = workspace.CurrentCamera
    if not currentCamera then
        return
    end

    if viewModel.Parent ~= currentCamera then
        viewModel.Parent = currentCamera
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.05
    local sprinting = humanoid and humanoid:GetAttribute("IsSprinting") == true
    local moveAmount = if moving then math.clamp(humanoid.MoveDirection.Magnitude, 0, 1) else 0
    local targetOffset = if aiming then aimOffset elseif sprinting then sprintOffset else hipOffset

    -- The base transform stays camera-locked. Only intentional animation offsets
    -- are layered on top; there is no world-space lag or camera feedback loop.
    currentWeaponCFrame = currentCamera.CFrame * targetOffset
    animationClock += deltaTime * (if sprinting then 12 else 8)

    recoilAmount = math.max(0, recoilAmount - deltaTime * 11)
    local recoilWeight = math.clamp(recoilAmount / 3.4, 0, 1)
    local aimScale = if aiming then 0.16 else 1
    local movementScale = if aiming then 0.18 elseif sprinting then 1.25 else 1

    local bobX = math.sin(animationClock) * 0.018 * moveAmount * movementScale
    local bobY = math.abs(math.cos(animationClock * 2)) * 0.025 * moveAmount * movementScale
    local idleSway = math.sin(os.clock() * 1.15) * 0.004
    local movementOffset = CFrame.new(bobX * aimScale, (bobY + idleSway) * aimScale, 0)
        * CFrame.Angles(math.rad(-bobY * 18 * aimScale), 0, math.rad(-bobX * 28 * aimScale))

    local recoilOffset = CFrame.new(0, -0.035 * recoilWeight, 0.085 * recoilWeight)
        * CFrame.Angles(math.rad(-2.4 * recoilWeight), 0, math.rad(-0.5 * recoilWeight))

    local reloadProgress = 0
    if isReloading and reloadStartedAt > 0 then
        reloadProgress = math.clamp((os.clock() - reloadStartedAt) / Config.Weapon.ReloadSeconds, 0, 1)
    end

    -- Reload phases: lower the rifle, release the cell, reach for it, seat it,
    -- then return the weapon to its ready position.
    local lowerPhase = smooth01(reloadProgress / 0.20)
    local settlePhase = smooth01((reloadProgress - 0.78) / 0.22)
    local reloadDip = math.sin(math.pi * reloadProgress)
    local reloadOffset = CFrame.new(-0.055 * reloadDip, -0.24 * reloadDip, 0.08 * reloadDip)
        * CFrame.Angles(math.rad(15 * reloadDip), math.rad(-10 * reloadDip), math.rad(-16 * reloadDip))
    local renderedWeaponCFrame = currentWeaponCFrame * movementOffset * reloadOffset * recoilOffset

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

    for _, entry in ipairs(armParts) do
        local armOffset = entry.Offset
        local reach = cellOut
        if entry.SourceName == "LeftUpperArm" then
            armOffset = armOffset * CFrame.new(0.035 * reach, -0.12 * reach, 0.16 * reach)
        elseif entry.SourceName == "LeftLowerArm" then
            armOffset = armOffset * CFrame.new(0.09 * reach, -0.08 * reach, 0.23 * reach)
        elseif entry.SourceName == "LeftHand" then
            armOffset = armOffset * CFrame.new(0.18 * reach, -0.14 * reach, 0.34 * reach)
                * CFrame.Angles(math.rad(-18 * reach), 0, math.rad(12 * reach))
        elseif entry.SourceName == "Left Arm" then
            armOffset = armOffset * CFrame.new(0.14 * reach, -0.10 * reach, 0.24 * reach)
        end
        entry.Part.CFrame = renderedWeaponCFrame * armOffset
    end
end)

updateAmmoHud()
