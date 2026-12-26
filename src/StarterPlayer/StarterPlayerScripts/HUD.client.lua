-- HUD: ammunition, reload feedback, player status, crosshair and critical
-- countdown. Everything here reads replicated attributes, so the interface
-- cannot drift out of sync with gameplay state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))

local COLORS = {
    panel = Color3.fromRGB(18, 22, 28),
    panelEdge = Color3.fromRGB(96, 122, 134),
    text = Color3.fromRGB(238, 242, 246),
    textMuted = Color3.fromRGB(150, 168, 178),
    accent = Color3.fromRGB(120, 200, 215),
    health = Color3.fromRGB(126, 208, 176),
    warning = Color3.fromRGB(226, 172, 84),
    critical = Color3.fromRGB(232, 96, 84),
}

local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- Build helpers ---------------------------------------------------------------

local function create(className, properties, parent)
    local instance = Instance.new(className)
    for key, value in pairs(properties) do
        instance[key] = value
    end
    instance.Parent = parent
    return instance
end

local function addCorner(radius, parent)
    return create("UICorner", { CornerRadius = radius }, parent)
end

local function addStroke(color, transparency, thickness, parent)
    return create("UIStroke", {
        Color = color,
        Transparency = transparency,
        Thickness = thickness,
    }, parent)
end

local gui = create("ScreenGui", {
    Name = "ShooterHUD",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 3,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

-- The HUD is combat presentation. It stays hidden until the player has been
-- deployed so the lobby terminal is not competing with ammo and health panels.
local function applyDeployedVisibility()
    gui.Enabled = player:GetAttribute("Deployed") == true
end
applyDeployedVisibility()
player:GetAttributeChangedSignal("Deployed"):Connect(applyDeployedVisibility)

-- Critical vignette: four soft edge gradients, kept at the screen border so it
-- never washes out the centre of the view.
local vignette = create("Frame", {
    Name = "CriticalVignette",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Visible = false,
}, gui)

local vignetteEdges = {}
for _, spec in ipairs({
    { name = "Left", size = UDim2.fromScale(0.14, 1), position = UDim2.fromScale(0, 0), rotation = 0 },
    { name = "Right", size = UDim2.fromScale(0.14, 1), position = UDim2.fromScale(0.86, 0), rotation = 180 },
    { name = "Top", size = UDim2.fromScale(1, 0.11), position = UDim2.fromScale(0, 0), rotation = 270 },
    { name = "Bottom", size = UDim2.fromScale(1, 0.11), position = UDim2.fromScale(0, 0.89), rotation = 90 },
}) do
    local edge = create("Frame", {
        Name = spec.name .. "Edge",
        Size = spec.size,
        Position = spec.position,
        BackgroundColor3 = COLORS.critical,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
    }, vignette)

    create("UIGradient", {
        Rotation = spec.rotation,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
    }, edge)

    table.insert(vignetteEdges, edge)
end

-- Critical banner -------------------------------------------------------------

local banner = create("Frame", {
    Name = "CriticalBanner",
    Size = UDim2.fromOffset(360, 84),
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 84),
    BackgroundColor3 = COLORS.panel,
    BackgroundTransparency = 0.72,
    Visible = false,
}, gui)
addCorner(UDim.new(0, 10), banner)
addStroke(COLORS.critical, 0.35, 1.5, banner)

local bannerTitle = create("TextLabel", {
    Name = "Title",
    Size = UDim2.new(1, -32, 0, 26),
    Position = UDim2.fromOffset(16, 12),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextColor3 = COLORS.critical,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "CRITICAL STATUS",
}, banner)

create("TextLabel", {
    Name = "Hint",
    Size = UDim2.new(1, -32, 0, 18),
    Position = UDim2.fromOffset(16, 38),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 13,
    TextColor3 = COLORS.textMuted,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = if IS_TOUCH then "Tap STAB to stabilize" else "Press G to stabilize",
}, banner)

local bannerBarBackground = create("Frame", {
    Name = "BarBackground",
    Size = UDim2.new(1, -32, 0, 5),
    Position = UDim2.fromOffset(16, 64),
    BackgroundColor3 = Color3.fromRGB(48, 32, 30),
    BorderSizePixel = 0,
}, banner)
addCorner(UDim.new(0, 3), bannerBarBackground)

local bannerBarFill = create("Frame", {
    Name = "BarFill",
    Size = UDim2.fromScale(0, 1),
    BackgroundColor3 = COLORS.critical,
    BorderSizePixel = 0,
}, bannerBarBackground)
addCorner(UDim.new(0, 3), bannerBarFill)

-- Status chips ----------------------------------------------------------------

local chipRow = create("Frame", {
    Name = "StatusChips",
    Size = UDim2.fromOffset(360, 24),
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 176),
    BackgroundTransparency = 1,
}, gui)

create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, chipRow)

local function makeChip(name, text, color, order)
    local chip = create("Frame", {
        Name = name,
        Size = UDim2.fromOffset(122, 22),
        BackgroundColor3 = color,
        BackgroundTransparency = 0.72,
        Visible = false,
        LayoutOrder = order,
    }, chipRow)
    addCorner(UDim.new(0, 5), chip)

    create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = COLORS.text,
        Text = text,
    }, chip)

    return chip
end

local armChip = makeChip("ArmChip", "ARM IMPAIRED", COLORS.warning, 1)
local legChip = makeChip("LegChip", "LEG IMPAIRED", COLORS.warning, 2)

-- Hit marker ------------------------------------------------------------------

local hitMarker = create("Frame", {
    Name = "HitMarker",
    Size = UDim2.fromOffset(28, 28),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
}, gui)

local hitMarkerTicks = {}
for index = 1, 4 do
    local tick = create("Frame", {
        Name = "Tick" .. index,
        Size = UDim2.fromOffset(11, 2),
        Position = UDim2.fromOffset(14, 14),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = COLORS.text,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Rotation = (index - 1) * 90 + 45,
    }, hitMarker)
    table.insert(hitMarkerTicks, tick)
end

-- Crosshair -------------------------------------------------------------------

local CROSSHAIR_SIZE = 64
local TICK_THICKNESS = 2
local TICK_LENGTH = 9

local crosshair = create("Frame", {
    Name = "Crosshair",
    Size = UDim2.fromOffset(CROSSHAIR_SIZE, CROSSHAIR_SIZE),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
}, gui)

local crosshairTicks = {}
for index = 1, 4 do
    local isVertical = index <= 2
    local tick = create("Frame", {
        Name = "Tick" .. index,
        Size = if isVertical
            then UDim2.fromOffset(TICK_THICKNESS, TICK_LENGTH)
            else UDim2.fromOffset(TICK_LENGTH, TICK_THICKNESS),
        Position = UDim2.fromOffset(CROSSHAIR_SIZE / 2, CROSSHAIR_SIZE / 2),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = COLORS.text,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
    }, crosshair)
    table.insert(crosshairTicks, tick)
end

local centerDot = create("Frame", {
    Name = "CenterDot",
    Size = UDim2.fromOffset(2, 2),
    Position = UDim2.fromOffset(CROSSHAIR_SIZE / 2, CROSSHAIR_SIZE / 2),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = COLORS.text,
    BackgroundTransparency = 0.45,
    BorderSizePixel = 0,
}, crosshair)

-- Ammo panel ------------------------------------------------------------------

local ammoPanel = create("Frame", {
    Name = "AmmoPanel",
    Size = UDim2.fromOffset(206, 92),
    AnchorPoint = Vector2.new(1, 1),
    -- On touch the aim and fire buttons own the bottom-right corner, so the
    -- ammo panel sits above them instead of underneath.
    Position = if IS_TOUCH then UDim2.new(1, -20, 1, -268) else UDim2.new(1, -24, 1, -24),
    BackgroundColor3 = COLORS.panel,
    BackgroundTransparency = 0.22,
}, gui)
addCorner(UDim.new(0, 10), ammoPanel)
addStroke(COLORS.panelEdge, 0.7, 1.2, ammoPanel)

create("TextLabel", {
    Name = "WeaponName",
    Size = UDim2.new(1, -28, 0, 16),
    Position = UDim2.fromOffset(14, 10),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextColor3 = COLORS.textMuted,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "PC-7  PULSE CARBINE",
}, ammoPanel)

local magazineLabel = create("TextLabel", {
    Name = "Magazine",
    Size = UDim2.fromOffset(96, 44),
    Position = UDim2.fromOffset(14, 26),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 38,
    TextColor3 = COLORS.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "--",
}, ammoPanel)

local reserveLabel = create("TextLabel", {
    Name = "Reserve",
    Size = UDim2.fromOffset(74, 26),
    Position = UDim2.fromOffset(112, 42),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    TextColor3 = COLORS.textMuted,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "/ --",
}, ammoPanel)

local weaponStatus = create("TextLabel", {
    Name = "WeaponStatus",
    Size = UDim2.new(1, -28, 0, 16),
    Position = UDim2.fromOffset(14, 66),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = COLORS.textMuted,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "",
}, ammoPanel)

local reloadBarBackground = create("Frame", {
    Name = "ReloadBar",
    Size = UDim2.new(1, -28, 0, Config.Ui.ReloadBarHeight),
    Position = UDim2.new(0, 14, 1, -12),
    BackgroundColor3 = Color3.fromRGB(46, 58, 66),
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
}, ammoPanel)
addCorner(UDim.new(0, 3), reloadBarBackground)

local reloadBarFill = create("Frame", {
    Name = "Fill",
    Size = UDim2.fromScale(0, 1),
    BackgroundColor3 = COLORS.accent,
    BorderSizePixel = 0,
}, reloadBarBackground)
addCorner(UDim.new(0, 3), reloadBarFill)

-- Health panel ----------------------------------------------------------------

local healthPanel = create("Frame", {
    Name = "HealthPanel",
    Size = UDim2.fromOffset(206, 54),
    AnchorPoint = Vector2.new(0, 1),
    -- Lifted clear of the crouch and sprint touch buttons on the left.
    Position = if IS_TOUCH then UDim2.new(0, 20, 1, -200) else UDim2.new(0, 24, 1, -24),
    BackgroundColor3 = COLORS.panel,
    BackgroundTransparency = 0.22,
}, gui)
addCorner(UDim.new(0, 10), healthPanel)
addStroke(COLORS.panelEdge, 0.7, 1.2, healthPanel)

create("TextLabel", {
    Name = "Label",
    Size = UDim2.new(1, -24, 0, 14),
    Position = UDim2.fromOffset(12, 9),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = COLORS.textMuted,
    TextXAlignment = Enum.TextXAlignment.Left,
    Text = "INTEGRITY",
}, healthPanel)

local healthValueLabel = create("TextLabel", {
    Name = "Value",
    Size = UDim2.fromOffset(70, 14),
    Position = UDim2.new(1, -82, 0, 9),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = COLORS.health,
    TextXAlignment = Enum.TextXAlignment.Right,
    Text = "100%",
}, healthPanel)

local healthBarBackground = create("Frame", {
    Name = "Bar",
    Size = UDim2.new(1, -24, 0, 6),
    Position = UDim2.fromOffset(12, 30),
    BackgroundColor3 = Color3.fromRGB(40, 52, 56),
    BackgroundTransparency = 0.2,
    BorderSizePixel = 0,
}, healthPanel)
addCorner(UDim.new(0, 3), healthBarBackground)

local healthBarFill = create("Frame", {
    Name = "Fill",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = COLORS.health,
    BorderSizePixel = 0,
}, healthBarBackground)
addCorner(UDim.new(0, 3), healthBarFill)

-- Responsive scaling ----------------------------------------------------------
-- Panels grow from their own screen corner, so a single UIScale per panel keeps
-- spacing and type proportional without rebuilding layouts per device.

local scaledPanels = { ammoPanel, healthPanel, banner, chipRow }
for _, panel in ipairs(scaledPanels) do
    create("UIScale", { Scale = 1 }, panel)
end

local function updateScale()
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local factor = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.74, 1.4)

    for _, panel in ipairs(scaledPanels) do
        local uiScale = panel:FindFirstChildOfClass("UIScale")
        if uiScale then
            uiScale.Scale = factor
        end
    end
end

local viewportConnection = nil

local function bindViewport()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
    end

    updateScale()
end

bindViewport()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)

-- State -----------------------------------------------------------------------

local lastMagazine = nil
local lastHitTick = 0
local hitMarkerUntil = 0
local crosshairGap = 8
local textAccumulator = 0

local function getCharacter()
    return player.Character
end

local function getHumanoid()
    local character = getCharacter()
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function refreshAmmo()
    local magazine = player:GetAttribute("Magazine")
    local reserve = player:GetAttribute("Reserve")
    local reloading = player:GetAttribute("Reloading") == true

    if typeof(magazine) ~= "number" then
        magazine = Config.Weapon.MagazineSize
    end
    if typeof(reserve) ~= "number" then
        reserve = Config.Weapon.ReserveAmmo
    end

    magazineLabel.Text = string.format("%02d", math.floor(magazine))
    reserveLabel.Text = string.format("/ %03d", math.floor(reserve))

    if reloading then
        weaponStatus.Text = "RELOADING"
        weaponStatus.TextColor3 = COLORS.accent
    elseif magazine <= 0 and reserve > 0 then
        weaponStatus.Text = if IS_TOUCH then "TAP R TO RELOAD" else "PRESS R TO RELOAD"
        weaponStatus.TextColor3 = COLORS.warning
    elseif magazine <= 0 and reserve <= 0 then
        weaponStatus.Text = "OUT OF CELLS"
        weaponStatus.TextColor3 = COLORS.critical
    else
        weaponStatus.Text = ""
    end

    if lastMagazine ~= nil and magazine ~= lastMagazine then
        magazineLabel.TextColor3 = if magazine == 0 then COLORS.critical else COLORS.text
    end
    lastMagazine = magazine

    if not reloading then
        reloadBarFill.Size = UDim2.fromScale(0, 1)
    end
end

local function refreshStatus()
    local character = getCharacter()
    local humanoid = getHumanoid()

    local healthFraction = 1
    if humanoid and humanoid.MaxHealth > 0 then
        healthFraction = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
    end

    healthBarFill.Size = UDim2.fromScale(healthFraction, 1)
    healthValueLabel.Text = string.format("%d%%", math.floor(healthFraction * 100 + 0.5))

    local healthColor = COLORS.health
    if healthFraction < 0.3 then
        healthColor = COLORS.critical
    elseif healthFraction < 0.6 then
        healthColor = COLORS.warning
    end
    healthBarFill.BackgroundColor3 = healthColor
    healthValueLabel.TextColor3 = healthColor

    armChip.Visible = character ~= nil and character:GetAttribute("ArmImpaired") == true
    legChip.Visible = character ~= nil and character:GetAttribute("LegImpaired") == true

    local critical = character ~= nil and character:GetAttribute("Critical") == true
    banner.Visible = critical
    vignette.Visible = critical
end

-- Hit marker ------------------------------------------------------------------

local function showHitMarker(kind)
    hitMarkerUntil = os.clock() + Config.Ui.HitMarkerSeconds

    local color = COLORS.text
    if kind == "Fatal" then
        color = Color3.fromRGB(255, 244, 236)
    elseif kind == "Critical" then
        color = COLORS.critical
    elseif kind == "Arm" or kind == "Leg" then
        color = COLORS.warning
    end

    for _, tick in ipairs(hitMarkerTicks) do
        tick.BackgroundColor3 = color
        tick.BackgroundTransparency = 0.05
    end
end

player:GetAttributeChangedSignal("HitTick"):Connect(function()
    local tick = player:GetAttribute("HitTick")
    if typeof(tick) ~= "number" or tick == lastHitTick then
        return
    end
    lastHitTick = tick
    showHitMarker(player:GetAttribute("HitKind"))
end)

player:GetAttributeChangedSignal("Magazine"):Connect(refreshAmmo)
player:GetAttributeChangedSignal("Reserve"):Connect(refreshAmmo)
player:GetAttributeChangedSignal("Reloading"):Connect(refreshAmmo)

local function bindCharacter(character)
    refreshStatus()

    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid then
        humanoid.HealthChanged:Connect(refreshStatus)
        humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(refreshStatus)
    end

    character:GetAttributeChangedSignal("Critical"):Connect(refreshStatus)
    character:GetAttributeChangedSignal("ArmImpaired"):Connect(refreshStatus)
    character:GetAttributeChangedSignal("LegImpaired"):Connect(refreshStatus)
    character:GetAttributeChangedSignal("BleedoutAt"):Connect(refreshStatus)
end

player.CharacterAdded:Connect(bindCharacter)

if player.Character then
    task.spawn(bindCharacter, player.Character)
end

-- Per-frame presentation ------------------------------------------------------

local function updateCriticalState()
    local character = getCharacter()
    if not character or character:GetAttribute("Critical") ~= true then
        bannerBarFill.Size = UDim2.fromScale(0, 1)
        return
    end

    local bleedoutAt = character:GetAttribute("BleedoutAt")
    local remaining = 0
    if typeof(bleedoutAt) == "number" then
        remaining = math.max(0, bleedoutAt - workspace:GetServerTimeNow())
    end

    bannerTitle.Text = string.format("CRITICAL STATUS  •  %ds", math.ceil(remaining))

    local fraction = math.clamp(remaining / math.max(Config.HitZones.Critical.BleedoutSeconds, 1), 0, 1)
    bannerBarFill.Size = UDim2.fromScale(fraction, 1)
    bannerBarFill.BackgroundColor3 = if fraction < 0.25 then COLORS.critical else COLORS.warning
end

local function updateCrosshair(deltaTime)
    local humanoid = getHumanoid()
    local aiming = player:GetAttribute("IsAiming") == true
    local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.05
    local sprinting = humanoid and humanoid:GetAttribute("IsSprinting") == true

    local targetGap = 8
    if aiming then
        targetGap = 3
    elseif sprinting then
        targetGap = 16
    elseif moving then
        targetGap = 12
    end

    local alpha = 1 - math.exp(-10 * math.min(deltaTime, 0.1))
    crosshairGap += (targetGap - crosshairGap) * alpha

    local center = CROSSHAIR_SIZE / 2
    local offset = math.floor(crosshairGap + TICK_LENGTH / 2)

    crosshairTicks[1].Position = UDim2.fromOffset(center, center - offset)
    crosshairTicks[2].Position = UDim2.fromOffset(center, center + offset)
    crosshairTicks[3].Position = UDim2.fromOffset(center - offset, center)
    crosshairTicks[4].Position = UDim2.fromOffset(center + offset, center)

    centerDot.BackgroundTransparency = if aiming then 1 else 0.45
end

local function updateReloadBar()
    local reloading = player:GetAttribute("Reloading") == true
    if not reloading then
        return
    end

    local startedAt = player:GetAttribute("ReloadStartedAt")
    if typeof(startedAt) ~= "number" or startedAt <= 0 then
        return
    end

    local progress = math.clamp((workspace:GetServerTimeNow() - startedAt) / Config.Weapon.ReloadSeconds, 0, 1)
    reloadBarFill.Size = UDim2.fromScale(progress, 1)
end

local function updateHitMarker()
    local visible = os.clock() < hitMarkerUntil
    for _, tick in ipairs(hitMarkerTicks) do
        tick.BackgroundTransparency = if visible then 0.05 else 1
    end
end

local function updateVignette()
    if not vignette.Visible then
        return
    end

    local pulse = math.clamp(
        0.55 + math.sin(os.clock() * math.pi * 2 * Config.Ui.CriticalPulseHz) * 0.06,
        0.4,
        0.7
    )

    for _, edge in ipairs(vignetteEdges) do
        edge.BackgroundTransparency = pulse
    end
end

RunService.RenderStepped:Connect(function(deltaTime)
    updateCrosshair(deltaTime)
    updateReloadBar()
    updateHitMarker()
    updateVignette()

    textAccumulator += deltaTime
    if textAccumulator >= 0.05 then
        textAccumulator = 0
        updateCriticalState()
    end
end)

refreshAmmo()
refreshStatus()

player.CharacterAdded:Connect(function()
    lastMagazine = nil
    hitMarkerUntil = 0
    reloadBarFill.Size = UDim2.fromScale(0, 1)
    banner.Visible = false
    vignette.Visible = false
    task.defer(refreshStatus)
end)
