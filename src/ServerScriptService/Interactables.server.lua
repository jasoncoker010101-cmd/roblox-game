-- Interactables.server.lua
-- Server-authoritative sliding security doors. The facility build script tags
-- door models with "FacilityDoor"; this script wires their ProximityPrompts,
-- validates distance, tweens the panels and keeps the prompt text in sync.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))

local DOOR_TAG = "FacilityDoor"
local SLIDE_SECONDS = 0.55
local DEBOUNCE_SECONDS = 0.7
local MAX_INTERACT_DISTANCE = 16

local doorStates = {}
local promptConnections = {}

local function makeSound(parent, soundId, volume)
    if soundId == "" then
        return nil
    end

    local sound = Instance.new("Sound")
    sound.Name = "DoorSound"
    sound.SoundId = soundId
    sound.Volume = volume
    sound.RollOffMaxDistance = 60
    sound.Parent = parent
    return sound
end

local function playSound(sound)
    if sound and sound.SoundId ~= "" then
        sound:Play()
    end
end

local function applyDoorState(state, isOpen, instant)
    state.isOpen = isOpen

    if state.prompt and state.prompt.Parent then
        state.prompt.ActionText = if isOpen then "Close" else "Open"
    end

    for _, panel in ipairs(state.panels) do
        local target = if isOpen then panel.openCFrame else panel.closedCFrame

        if panel.tween then
            panel.tween:Cancel()
            panel.tween = nil
        end

        if instant then
            panel.instance.CFrame = target
        else
            panel.tween = TweenService:Create(
                panel.instance,
                TweenInfo.new(SLIDE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
                { CFrame = target }
            )
            panel.tween:Play()
        end
    end

    if isOpen then
        playSound(state.openSound)
    else
        playSound(state.closeSound)
    end
end

local function onPromptTriggered(state, player)
    local now = os.clock()
    if now - state.lastUsedAt < DEBOUNCE_SECONDS then
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    -- Re-validate range server-side; prompts are a client-visible convenience.
    if (root.Position - state.center).Magnitude > MAX_INTERACT_DISTANCE then
        return
    end

    state.lastUsedAt = now
    applyDoorState(state, not state.isOpen, false)
end

local function teardownDoor(model)
    local state = doorStates[model]
    if state then
        for _, panel in ipairs(state.panels) do
            if panel.tween then
                panel.tween:Cancel()
            end
        end
        doorStates[model] = nil
    end

    local connection = promptConnections[model]
    if connection then
        connection:Disconnect()
        promptConnections[model] = nil
    end
end

local function setupDoor(model)
    if doorStates[model] or not model:IsA("Model") then
        return
    end

    local panels = {}
    local centerSum = Vector3.zero
    local prompt = nil

    for _, descendant in ipairs(model:GetDescendants()) do
        if descendant:IsA("BasePart") and descendant:GetAttribute("DoorPanel") then
            local slideSide = descendant:GetAttribute("SlideSide") or 1
            local closedCFrame = descendant.CFrame

            table.insert(panels, {
                instance = descendant,
                closedCFrame = closedCFrame,
                openCFrame = closedCFrame * CFrame.new(slideSide * (descendant.Size.X + 0.15), 0, 0),
                tween = nil,
            })

            centerSum += closedCFrame.Position

            if not prompt then
                prompt = descendant:FindFirstChildOfClass("ProximityPrompt")
            end
        end
    end

    if #panels == 0 then
        return
    end

    local state = {
        model = model,
        panels = panels,
        isOpen = false,
        lastUsedAt = 0,
        prompt = prompt,
        center = centerSum / #panels,
        openSound = makeSound(panels[1].instance, Config.Audio.SoundIds.DoorOpen, 0.45),
        closeSound = makeSound(panels[1].instance, Config.Audio.SoundIds.DoorClose, 0.4),
    }

    doorStates[model] = state
    applyDoorState(state, false, true)

    if prompt then
        promptConnections[model] = prompt.Triggered:Connect(function(player)
            if not Players:GetPlayerByUserId(player.UserId) then
                return
            end
            onPromptTriggered(state, player)
        end)
    end

    model.AncestryChanged:Connect(function()
        if not model:IsDescendantOf(workspace) then
            teardownDoor(model)
        end
    end)
end

local function onDoorAdded(instance)
    setupDoor(instance)
end

for _, instance in ipairs(CollectionService:GetTagged(DOOR_TAG)) do
    onDoorAdded(instance)
end

CollectionService:GetInstanceAddedSignal(DOOR_TAG):Connect(onDoorAdded)

print("[Interactables] Facility doors armed.")
