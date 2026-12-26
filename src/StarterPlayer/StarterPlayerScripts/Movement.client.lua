-- First-person movement and camera polish.
-- Speeds, field of view and bob weights are resolved by CharacterState (tested
-- in tests/run.luau). This script only applies them smoothly, so movement
-- behaves the same way every frame and never pushes the character around:
-- camera offsets are visual only and never move the HumanoidRootPart.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shooter = ReplicatedStorage:WaitForChild("Shooter")
local Config = require(Shooter:WaitForChild("Config"))
local CharacterState = require(Shooter:WaitForChild("CharacterState"))
local Spring = require(Shooter:WaitForChild("Spring"))

local function updateCameraMode()
    if player:GetAttribute("Deployed") == true then
        player.CameraMode = Enum.CameraMode.LockFirstPerson
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 0.5
    else
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMinZoomDistance = 8
        player.CameraMaxZoomDistance = 16
    end
end

updateCameraMode()

local character
local humanoid
local sprintHeld = false
local crouchHeld = false
local crouchToggled = false
local diedConnection = nil

local cameraDropSpring = Spring.new(0)
local bobPhase = 0
local bobStrength = 0
local currentFov = Config.Camera.BaseFov

local function getCharacterParts()
    character = player.Character
    humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return character, humanoid
end

local function resetCameraState()
    cameraDropSpring:snap(0)
    bobPhase = 0
    bobStrength = 0
    currentFov = Config.Camera.BaseFov

    local currentCamera = workspace.CurrentCamera
    if currentCamera then
        currentCamera.FieldOfView = Config.Camera.BaseFov
    end
end

local function bindCharacter(newCharacter)
    -- CharacterAdded and the initial "player already has a character" path can
    -- both arrive for the same character. Binding twice would leave two Died
    -- connections and two copies of the reset logic, so ignore the repeat.
    if newCharacter == character and humanoid and humanoid.Parent == newCharacter then
        return
    end

    if diedConnection then
        diedConnection:Disconnect()
        diedConnection = nil
    end

    character = newCharacter
    humanoid = newCharacter:WaitForChild("Humanoid")

    sprintHeld = false
    crouchHeld = false
    crouchToggled = false

    resetCameraState()

    player:SetAttribute("IsAiming", false)
    humanoid.CameraOffset = Vector3.zero
    -- The controller owns walk speed in both the lobby and the facility. The
    -- lobby is a real room the player can walk around in; deployment only
    -- changes where they are, not whether they can move.
    humanoid.WalkSpeed = Config.Movement.WalkSpeed
    humanoid:SetAttribute("IsCrouching", false)
    humanoid:SetAttribute("IsSprinting", false)

    local currentCamera = workspace.CurrentCamera
    if currentCamera then
        currentCamera.CameraType = Enum.CameraType.Custom
        currentCamera.CameraSubject = humanoid
        currentCamera.FieldOfView = Config.Camera.BaseFov
    end

    updateCameraMode()

    diedConnection = humanoid.Died:Connect(function()
        sprintHeld = false
        crouchHeld = false
        crouchToggled = false
        player:SetAttribute("IsAiming", false)
        resetCameraState()
    end)
end

-- Input -----------------------------------------------------------------------

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then
        return
    end

    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        sprintHeld = true
    elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.C then
        crouchHeld = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        sprintHeld = false
    elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.C then
        crouchHeld = false
    end
end)

UserInputService.WindowFocusReleased:Connect(function()
    sprintHeld = false
    crouchHeld = false
    crouchToggled = false
end)

-- Touch controls for sprint and crouch. Crouch toggles (a hold button would
-- fight the movement thumb), sprint stays held while pressed.
local function buildTouchControls()
    if not UserInputService.TouchEnabled or UserInputService.KeyboardEnabled then
        return
    end

    local touchGui = Instance.new("ScreenGui")
    touchGui.Name = "ShooterMovementTouch"
    touchGui.ResetOnSpawn = false
    touchGui.IgnoreGuiInset = true
    touchGui.DisplayOrder = 4
    touchGui.Parent = player:WaitForChild("PlayerGui")

    local function makeButton(name, text, size, position)
        local button = Instance.new("TextButton")
        button.Name = name
        button.Size = size
        button.Position = position
        button.BackgroundColor3 = Color3.fromRGB(52, 64, 74)
        button.BackgroundTransparency = 0.3
        button.TextColor3 = Color3.fromRGB(232, 238, 242)
        button.Font = Enum.Font.GothamBold
        button.TextSize = 16
        button.Text = text
        button.ZIndex = 5
        button.Parent = touchGui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = button

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(170, 200, 210)
        stroke.Transparency = 0.6
        stroke.Thickness = 1.5
        stroke.Parent = button

        return button
    end

    local sprintButton = makeButton("SprintButton", "SPRINT", UDim2.fromOffset(74, 74), UDim2.new(0, 24, 1, -190))
    local crouchButton = makeButton("CrouchButton", "CROUCH", UDim2.fromOffset(74, 74), UDim2.new(0, 108, 1, -152))

    sprintButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            sprintHeld = true
        end
    end)
    sprintButton.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            sprintHeld = false
        end
    end)

    crouchButton.Activated:Connect(function()
        crouchToggled = not crouchToggled
        crouchButton.BackgroundColor3 = if crouchToggled
            then Color3.fromRGB(88, 132, 146)
            else Color3.fromRGB(52, 64, 74)
    end)
end

buildTouchControls()

-- Per-frame application -------------------------------------------------------

local function applyMovement(deltaTime)
    local currentCharacter, currentHumanoid = getCharacterParts()
    if not currentHumanoid or currentHumanoid.Health <= 0 then
        return
    end

    local currentCamera = workspace.CurrentCamera
    if not currentCamera then
        return
    end

    if player:GetAttribute("Deployed") ~= true then
        -- The lobby is walkable, so the controller keeps solving normal
        -- movement there. Only the camera mode differs, and it is handled by
        -- updateCameraMode; nothing here can move the player into the facility.
        if player.CameraMode ~= Enum.CameraMode.Classic then
            updateCameraMode()
        end
    elseif player.CameraMode ~= Enum.CameraMode.LockFirstPerson then
        updateCameraMode()
    end

    local moveDirection = currentHumanoid.MoveDirection
    local moveMagnitude = math.min(moveDirection.Magnitude, 1)
    local grounded = currentHumanoid.FloorMaterial ~= Enum.Material.Air

    local state = CharacterState.solve({
        moving = moveMagnitude > 0.05,
        moveMagnitude = moveMagnitude,
        sprintHeld = sprintHeld,
        crouchHeld = crouchHeld or crouchToggled,
        aiming = player:GetAttribute("IsAiming") == true,
        legImpaired = currentCharacter:GetAttribute("LegImpaired") == true,
        grounded = grounded,
    }, Config.Movement, Config.Camera)

    currentHumanoid.WalkSpeed = state.walkSpeed

    if currentHumanoid:GetAttribute("IsCrouching") ~= state.crouching then
        currentHumanoid:SetAttribute("IsCrouching", state.crouching)
    end
    if currentHumanoid:GetAttribute("IsSprinting") ~= state.sprinting then
        currentHumanoid:SetAttribute("IsSprinting", state.sprinting)
    end

    -- Crouch camera drop: spring so standing up never snaps.
    local drop = cameraDropSpring:step(-state.cameraDrop, deltaTime, 190, 26)
    local dropOffset = math.clamp(drop, -Config.Movement.CrouchCameraDrop - 0.05, 0.05)

    -- Head bob advances with real movement only, and fades out in the air.
    local targetStrength = state.bobScale
    local strengthAlpha = 1 - math.exp(-8 * math.min(deltaTime, 0.1))
    bobStrength += (targetStrength - bobStrength) * strengthAlpha

    if state.moving and grounded then
        bobPhase += deltaTime * state.bobFrequency
    end

    local verticalAmplitude = Config.Movement.BobVertical * bobStrength
    local horizontalAmplitude = Config.Movement.BobHorizontal * bobStrength
    local verticalBob = math.sin(bobPhase) * verticalAmplitude
    local horizontalBob = math.cos(bobPhase * 0.5) * horizontalAmplitude

    local maxOffset = Config.Movement.BobMaxOffset
    verticalBob = math.clamp(verticalBob, -maxOffset, maxOffset)
    horizontalBob = math.clamp(horizontalBob, -maxOffset, maxOffset)

    -- Bob is applied along the camera's own right/up axes, so it reads the same
    -- whether the player walks forward, backwards or strafes.
    local cameraRight = currentCamera.CFrame.RightVector
    local cameraUp = currentCamera.CFrame.UpVector
    currentHumanoid.CameraOffset = cameraRight * horizontalBob
        + cameraUp * (verticalBob + dropOffset)

    -- Field of view: exponential smoothing keeps sprint/aim transitions soft
    -- without tween bookkeeping or overshoot.
    local fovAlpha = 1 - math.exp(-Config.Camera.FovSmoothing * math.min(deltaTime, 0.1))
    currentFov += (state.fovTarget - currentFov) * fovAlpha
    if math.abs(currentCamera.FieldOfView - currentFov) > 0.01 then
        currentCamera.FieldOfView = currentFov
    end
end

RunService.RenderStepped:Connect(applyMovement)

player:GetAttributeChangedSignal("Deployed"):Connect(function()
    updateCameraMode()
    resetCameraState()
    if humanoid then
        humanoid.WalkSpeed = Config.Movement.WalkSpeed
        humanoid.CameraOffset = Vector3.zero
    end
end)

player.CharacterAdded:Connect(bindCharacter)

if player.Character then
    task.spawn(bindCharacter, player.Character)
end
