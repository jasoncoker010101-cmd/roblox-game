-- Gameplay client: input intent, weapon state mirror and screen feedback.
-- The server remains authoritative for ammunition, reload timing and hits.
-- UI, viewmodel and audio read the attributes published here, which keeps the
-- presentation scripts independent instead of sharing private tables.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild(Config.Remotes.Shoot)
local reloadRemote = remotes:WaitForChild(Config.Remotes.Reload)
local treatRemote = remotes:WaitForChild(Config.Remotes.Treat)
local weaponStateRemote = remotes:WaitForChild(Config.Remotes.WeaponState)
local hitFeedbackRemote = remotes:WaitForChild(Config.Remotes.HitFeedback)

local BLUR_SMOOTHING = 6

local magazine = Config.Weapon.MagazineSize
local reserve = Config.Weapon.ReserveAmmo
local isReloading = false
local firing = false
local aiming = false
local shotTick = 0
local hitTick = 0
local blurTarget = 0

local injuryBlur = Lighting:FindFirstChild("InjuryBlur")
if not injuryBlur then
    injuryBlur = Instance.new("BlurEffect")
    injuryBlur.Name = "InjuryBlur"
    injuryBlur.Size = 0
    injuryBlur.Parent = Lighting
end

local function publishWeaponState()
    player:SetAttribute("Magazine", magazine)
    player:SetAttribute("Reserve", reserve)
    player:SetAttribute("Reloading", isReloading)
end

player:SetAttribute("IsAiming", false)
player:SetAttribute("ShotTick", 0)
player:SetAttribute("HitTick", 0)
player:SetAttribute("HitKind", "")
player:SetAttribute("ReloadStartedAt", 0)
publishWeaponState()

local function getHumanoid()
    local character = player.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function canAct()
    local humanoid = getHumanoid()
    return player:GetAttribute("Deployed") == true and humanoid ~= nil and humanoid.Health > 0
end

local function setAiming(enabled)
    -- Aiming is a combat action. Ignore the request until the player has been
    -- deployed so the lobby cannot change weapon FOV or presentation state.
    if enabled and not canAct() then
        enabled = false
        if not aiming then
            return
        end
    end

    if aiming == enabled then
        return
    end

    aiming = enabled
    player:SetAttribute("IsAiming", aiming)
end

local function fireOnce()
    if isReloading or magazine <= 0 or not canAct() then
        return
    end

    local camera = workspace.CurrentCamera
    if not camera then
        return
    end

    shootRemote:FireServer(camera.CFrame.Position, camera.CFrame.LookVector)

    magazine = math.max(0, magazine - 1)
    shotTick += 1
    player:SetAttribute("ShotTick", shotTick)
    publishWeaponState()
end

local function beginFiring()
    if firing then
        return
    end

    firing = true
    task.spawn(function()
        while firing do
            if isReloading or magazine <= 0 or not canAct() then
                break
            end

            fireOnce()
            task.wait(Config.Weapon.FireCooldown)
        end
        firing = false
    end)
end

local function stopFiring()
    firing = false
end

local function requestReload()
    if not isReloading and magazine < Config.Weapon.MagazineSize and reserve > 0 and canAct() then
        reloadRemote:FireServer()
    end
end

local function requestStabilize()
    local character = player.Character
    if character and character:GetAttribute("Critical") then
        treatRemote:FireServer()
    end
end

-- Weapon state from the server ------------------------------------------------

weaponStateRemote.OnClientEvent:Connect(function(state)
    if typeof(state) ~= "table" then
        return
    end

    if typeof(state.Magazine) == "number" then
        magazine = math.clamp(math.floor(state.Magazine), 0, Config.Weapon.MagazineSize)
    end
    if typeof(state.Reserve) == "number" then
        reserve = math.max(0, math.floor(state.Reserve))
    end

    local wasReloading = isReloading
    isReloading = state.Reloading == true

    if isReloading and not wasReloading then
        player:SetAttribute("ReloadStartedAt", workspace:GetServerTimeNow())
    elseif not isReloading then
        player:SetAttribute("ReloadStartedAt", 0)
    end

    publishWeaponState()
end)

-- Hit confirmation ------------------------------------------------------------

hitFeedbackRemote.OnClientEvent:Connect(function(zoneName, kind)
    hitTick += 1
    player:SetAttribute("HitKind", if type(kind) == "string" then kind else "Normal")
    player:SetAttribute("HitTick", hitTick)
end)

-- Input -----------------------------------------------------------------------

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        beginFiring()
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        setAiming(true)
    elseif input.KeyCode == Enum.KeyCode.R then
        requestReload()
    elseif input.KeyCode == Enum.KeyCode.G then
        requestStabilize()
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        stopFiring()
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        setAiming(false)
    end
end)

UserInputService.WindowFocusReleased:Connect(function()
    stopFiring()
    setAiming(false)
end)

-- Touch controls --------------------------------------------------------------
-- Only shown on touch-first devices, so keyboard/mouse players keep a clean
-- screen. Buttons mirror the same functions the keyboard path uses.

local function buildTouchControls()
    if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then
        return
    end

    local touchGui = Instance.new("ScreenGui")
    touchGui.Name = "ShooterTouchControls"
    touchGui.ResetOnSpawn = false
    touchGui.IgnoreGuiInset = true
    touchGui.DisplayOrder = 4
    touchGui.Parent = player:WaitForChild("PlayerGui")

    -- Combat controls belong to the facility, not the lobby. Hiding the whole
    -- layer keeps the lobby terminal readable on phones.
    local function applyDeployedVisibility()
        touchGui.Enabled = player:GetAttribute("Deployed") == true
    end
    applyDeployedVisibility()
    player:GetAttributeChangedSignal("Deployed"):Connect(applyDeployedVisibility)

    local function makeButton(name, text, size, position, color)
        local button = Instance.new("TextButton")
        button.Name = name
        button.Size = size
        button.Position = position
        button.BackgroundColor3 = color
        button.BackgroundTransparency = 0.25
        button.TextColor3 = Color3.fromRGB(238, 242, 246)
        button.Font = Enum.Font.GothamBold
        button.TextSize = 18
        button.Text = text
        button.AutoButtonColor = true
        button.ZIndex = 5
        button.Parent = touchGui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = button

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(180, 210, 220)
        stroke.Transparency = 0.6
        stroke.Thickness = 1.5
        stroke.Parent = button

        return button
    end

    local fireButton = makeButton("FireButton", "FIRE", UDim2.fromOffset(96, 96), UDim2.new(1, -124, 1, -124), Color3.fromRGB(190, 96, 70))
    local aimButton = makeButton("AimButton", "AIM", UDim2.fromOffset(66, 66), UDim2.new(1, -132, 1, -212), Color3.fromRGB(60, 90, 110))
    local reloadButton = makeButton("ReloadButton", "R", UDim2.fromOffset(62, 62), UDim2.new(1, -214, 1, -104), Color3.fromRGB(60, 74, 86))
    local stabilizeButton = makeButton("StabilizeButton", "STAB", UDim2.fromOffset(76, 76), UDim2.new(0.5, -38, 1, -132), Color3.fromRGB(120, 84, 60))
    stabilizeButton.Visible = false

    fireButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            beginFiring()
        end
    end)
    fireButton.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            stopFiring()
        end
    end)

    aimButton.Activated:Connect(function()
        setAiming(not aiming)
    end)

    reloadButton.Activated:Connect(function()
        requestReload()
    end)

    stabilizeButton.Activated:Connect(function()
        requestStabilize()
    end)

    RunService.Heartbeat:Connect(function()
        local character = player.Character
        local critical = character and character:GetAttribute("Critical") == true
        stabilizeButton.Visible = critical
    end)
end

buildTouchControls()

-- Screen feedback -------------------------------------------------------------

local function updateFeedback(deltaTime)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if not humanoid or humanoid.Health <= 0 then
        blurTarget = 0
    elseif character:GetAttribute("Critical") == true then
        blurTarget = 7
    elseif humanoid.Health / math.max(humanoid.MaxHealth, 1) < 0.3 then
        blurTarget = 2
    else
        blurTarget = 0
    end

    if humanoid and humanoid.Health <= 0 and aiming then
        setAiming(false)
    end

    local alpha = 1 - math.exp(-BLUR_SMOOTHING * math.min(deltaTime, 0.1))
    injuryBlur.Size += (blurTarget - injuryBlur.Size) * alpha
    if injuryBlur.Size < 0.05 then
        injuryBlur.Size = 0
    end
end

RunService.RenderStepped:Connect(updateFeedback)

player.CharacterAdded:Connect(function()
    firing = false
    setAiming(false)
    blurTarget = 0
    injuryBlur.Size = 0
end)

-- Keep the blur from surviving a respawn even if the effect is re-parented.
player.CharacterRemoving:Connect(function()
    injuryBlur.Size = 0
    blurTarget = 0
end)
