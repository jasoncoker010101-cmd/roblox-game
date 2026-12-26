-- First-person movement controller.
-- Client-side input and camera polish; the server still owns gameplay authority.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local WALK_SPEED = 16
local SPRINT_SPEED = 23
local CROUCH_SPEED = 8
local BASE_FOV = 70
local SPRINT_FOV = 78
local AIM_FOV = 55
local CAMERA_SMOOTHING = 12
local STAND_CAMERA_OFFSET = Vector3.zero
local CROUCH_CAMERA_OFFSET = Vector3.new(0, -1.15, 0)

player.CameraMode = Enum.CameraMode.LockFirstPerson
player.CameraMinZoomDistance = 0.5
player.CameraMaxZoomDistance = 0.5

local character
local humanoid
local sprintHeld = false
local crouchHeld = false
local fovTween
local currentCameraOffset = STAND_CAMERA_OFFSET
local lastFovTarget = nil

local function setCameraFov(target)
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end

    if fovTween then
        fovTween:Cancel()
    end

    fovTween = TweenService:Create(
        camera,
        TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { FieldOfView = target }
    )
    fovTween:Play()
end

local function updateMovementState()
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    local moving = humanoid.MoveDirection.Magnitude > 0.05
    local isCrouching = crouchHeld
    local isAiming = player:GetAttribute("IsAiming") == true
    local isSprinting = sprintHeld and moving and not isCrouching and not isAiming

    local targetSpeed = if isCrouching then CROUCH_SPEED elseif isSprinting then SPRINT_SPEED else WALK_SPEED
    if humanoid.WalkSpeed ~= targetSpeed then
        humanoid.WalkSpeed = targetSpeed
    end

    if humanoid:GetAttribute("IsCrouching") ~= isCrouching then
        humanoid:SetAttribute("IsCrouching", isCrouching)
    end
    if humanoid:GetAttribute("IsSprinting") ~= isSprinting then
        humanoid:SetAttribute("IsSprinting", isSprinting)
    end

    local targetFov = if isAiming then AIM_FOV elseif isSprinting then SPRINT_FOV else BASE_FOV
    if lastFovTarget ~= targetFov then
        lastFovTarget = targetFov
        setCameraFov(targetFov)
    end
end

local function bindCharacter(newCharacter)
    character = newCharacter
    humanoid = character:WaitForChild("Humanoid")

    sprintHeld = false
    crouchHeld = false
    currentCameraOffset = STAND_CAMERA_OFFSET
    lastFovTarget = nil
    player:SetAttribute("IsAiming", false)

    humanoid.WalkSpeed = WALK_SPEED
    humanoid.CameraOffset = STAND_CAMERA_OFFSET
    humanoid:SetAttribute("IsCrouching", false)
    humanoid:SetAttribute("IsSprinting", false)

    local camera = workspace.CurrentCamera
    if camera then
        camera.CameraType = Enum.CameraType.Custom
        camera.CameraSubject = humanoid
        camera.FieldOfView = BASE_FOV
    end

    player.CameraMode = Enum.CameraMode.LockFirstPerson
    updateMovementState()

    humanoid.Died:Connect(function()
        sprintHeld = false
        crouchHeld = false
        player:SetAttribute("IsAiming", false)
        setCameraFov(BASE_FOV)
    end)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then
        return
    end

    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        sprintHeld = true
        updateMovementState()
    elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.C then
        crouchHeld = true
        updateMovementState()
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
        sprintHeld = false
        updateMovementState()
    elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.C then
        crouchHeld = false
        updateMovementState()
    end
end)

UserInputService.WindowFocusReleased:Connect(function()
    sprintHeld = false
    crouchHeld = false
    player:SetAttribute("IsAiming", false)
    updateMovementState()
end)

RunService.RenderStepped:Connect(function(deltaTime)
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    local targetOffset = crouchHeld and CROUCH_CAMERA_OFFSET or STAND_CAMERA_OFFSET
    local alpha = 1 - math.exp(-CAMERA_SMOOTHING * deltaTime)
    currentCameraOffset = currentCameraOffset:Lerp(targetOffset, alpha)
    humanoid.CameraOffset = currentCameraOffset

    if player.CameraMode ~= Enum.CameraMode.LockFirstPerson then
        player.CameraMode = Enum.CameraMode.LockFirstPerson
    end

    updateMovementState()
end)

player.CharacterAdded:Connect(bindCharacter)

if player.Character then
    task.spawn(bindCharacter, player.Character)
end
