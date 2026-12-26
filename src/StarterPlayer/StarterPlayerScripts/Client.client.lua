local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild("Shoot")
local treatRemote = remotes:WaitForChild("Treat")
local stateRemote = remotes:WaitForChild("State")
local reloadRemote = remotes:WaitForChild("Reload")
local weaponStateRemote = remotes:WaitForChild("WeaponState")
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
local recoilKick = 0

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
    recoilKick = math.min(recoilKick + 0.55, 2.8)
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
    isReloading = state.Reloading == true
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

-- Local-only placeholder viewmodel. Server-side raycasts still decide hits and damage.
local viewModel = Instance.new("Model")
viewModel.Name = "LocalTrainingWeapon"

local viewParts = {}

local function addViewPart(name, size, color, localOffset)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = Enum.Material.SmoothPlastic
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Parent = viewModel

    table.insert(viewParts, {
        Part = part,
        Offset = localOffset,
    })
end

local dark = Color3.fromRGB(38, 43, 50)
local darker = Color3.fromRGB(25, 29, 35)
local accent = Color3.fromRGB(78, 103, 125)

addViewPart("Receiver", Vector3.new(0.34, 0.27, 0.78), dark, CFrame.new(0, 0, 0))
addViewPart("RearSection", Vector3.new(0.30, 0.22, 0.34), darker, CFrame.new(0, 0, 0.52))
addViewPart("FrontSection", Vector3.new(0.16, 0.16, 0.62), darker, CFrame.new(0, 0.015, -0.66))
addViewPart("TopRail", Vector3.new(0.24, 0.07, 0.40), accent, CFrame.new(0, 0.17, -0.08))
addViewPart("Sight", Vector3.new(0.18, 0.14, 0.18), dark, CFrame.new(0, 0.27, -0.08))
addViewPart("Grip", Vector3.new(0.18, 0.32, 0.20), darker, CFrame.new(0, -0.27, 0.12) * CFrame.Angles(math.rad(-8), 0, 0))
addViewPart("Magazine", Vector3.new(0.22, 0.30, 0.24), dark, CFrame.new(0, -0.27, -0.16))

viewModel.Parent = workspace.CurrentCamera

local hipOffset = CFrame.new(0.62, -0.55, -1.25) * CFrame.Angles(math.rad(-2), math.rad(-2), math.rad(-2))
local aimOffset = CFrame.new(0.02, -0.43, -1.12)
local sprintOffset = CFrame.new(0.82, -0.78, -1.08) * CFrame.Angles(math.rad(-8), math.rad(-12), math.rad(-18))
local currentWeaponCFrame

RunService:BindToRenderStep("ShooterViewmodel", Enum.RenderPriority.Camera.Value + 1, function(deltaTime)
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end

    if viewModel.Parent ~= camera then
        viewModel.Parent = camera
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local sprinting = humanoid and humanoid:GetAttribute("IsSprinting") == true
    local targetOffset = if aiming then aimOffset elseif sprinting then sprintOffset else hipOffset
    local targetCFrame = camera.CFrame * targetOffset

    local alpha = 1 - math.exp(-14 * deltaTime)
    if currentWeaponCFrame then
        currentWeaponCFrame = currentWeaponCFrame:Lerp(targetCFrame, alpha)
    else
        currentWeaponCFrame = targetCFrame
    end

    recoilKick = math.max(0, recoilKick - deltaTime * 8)
    camera.CFrame = camera.CFrame * CFrame.Angles(math.rad(recoilKick), 0, 0)

    for _, entry in viewParts do
        entry.Part.CFrame = currentWeaponCFrame * entry.Offset
    end
end)

updateAmmoHud()
