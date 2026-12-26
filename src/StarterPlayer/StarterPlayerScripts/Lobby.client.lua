-- Operations lobby interface. The server validates and performs deployment.
--
-- Layout intent: the lobby is a real room, so the interface sits in the lower
-- left as an access terminal instead of covering the screen. The room itself
-- stays visible, which is what tells the player where they are. On narrow or
-- short viewports the terminal reflows to full width and drops the secondary
-- readouts rather than squashing type.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("LobbyRemotes")
local deployRemote = remotes:WaitForChild("Deploy")
local resultRemote = remotes:WaitForChild("DeployResult")

local UI = {
    Panel = Color3.fromRGB(13, 21, 29),
    PanelEdge = Color3.fromRGB(58, 84, 98),
    Text = Color3.fromRGB(236, 242, 245),
    Muted = Color3.fromRGB(148, 168, 178),
    Faint = Color3.fromRGB(104, 128, 140),
    Accent = Color3.fromRGB(84, 197, 211),
    AccentBright = Color3.fromRGB(120, 222, 232),
    AccentDeep = Color3.fromRGB(56, 154, 168),
    Good = Color3.fromRGB(110, 208, 166),
}

local gui = Instance.new("ScreenGui")
gui.Name = "OperationsLobbyUI"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function newFrame(name, parent, properties)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    for key, value in pairs(properties or {}) do
        frame[key] = value
    end
    frame.Parent = parent
    return frame
end

local function newLabel(name, parent, properties)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Font = Enum.Font.Gotham
    label.TextColor3 = UI.Text
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    for key, value in pairs(properties or {}) do
        label[key] = value
    end
    label.Parent = parent
    return label
end

-- Top bar ---------------------------------------------------------------------

local topBar = newFrame("TopBar", gui, {
    Size = UDim2.new(1, 0, 0, 54),
    BackgroundColor3 = Color3.fromRGB(10, 16, 23),
    BackgroundTransparency = 0.12,
    BorderSizePixel = 0,
})

local brandMark = newFrame("BrandMark", topBar, {
    Position = UDim2.new(0, 26, 0.5, -11),
    Size = UDim2.fromOffset(3, 22),
    BackgroundColor3 = UI.Accent,
    BackgroundTransparency = 0,
})

local brand = newLabel("Brand", topBar, {
    Position = UDim2.new(0, 39, 0, 0),
    Size = UDim2.new(0, 300, 1, 0),
    Font = Enum.Font.GothamBold,
    Text = "FIELD OPERATIONS",
    TextSize = 14,
    TextColor3 = UI.Text,
})

local brandSub = newLabel("BrandSub", topBar, {
    Position = UDim2.new(0, 200, 0, 0),
    Size = UDim2.new(0, 320, 1, 0),
    Font = Enum.Font.GothamMedium,
    Text = "TRAINING DIVISION",
    TextSize = 10,
    TextColor3 = UI.Faint,
})

local topRight = newLabel("TopRight", topBar, {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -26, 0, 0),
    Size = UDim2.new(0, 280, 1, 0),
    Font = Enum.Font.GothamMedium,
    Text = "SECURE SESSION  /  SECTOR A",
    TextSize = 10,
    TextColor3 = UI.Muted,
    TextXAlignment = Enum.TextXAlignment.Right,
})

local topHairline = newFrame("TopHairline", topBar, {
    Position = UDim2.new(0, 0, 1, -1),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = Color3.fromRGB(48, 70, 84),
    BackgroundTransparency = 0.55,
    BorderSizePixel = 0,
})

-- Facility status card --------------------------------------------------------

local statusCard = newFrame("StatusCard", gui, {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -26, 0, 78),
    Size = UDim2.fromOffset(250, 112),
    BackgroundColor3 = UI.Panel,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
})

local statusCardCorner = Instance.new("UICorner")
statusCardCorner.CornerRadius = UDim.new(0, 4)
statusCardCorner.Parent = statusCard

local statusCardStroke = Instance.new("UIStroke")
statusCardStroke.Color = UI.PanelEdge
statusCardStroke.Transparency = 0.55
statusCardStroke.Thickness = 1
statusCardStroke.Parent = statusCard

newLabel("StatusCardTitle", statusCard, {
    Position = UDim2.new(0, 16, 0, 14),
    Size = UDim2.new(1, -32, 0, 14),
    Font = Enum.Font.GothamBold,
    Text = "FACILITY STATUS",
    TextSize = 9,
    TextColor3 = UI.Faint,
})

local statusDot = newFrame("StatusDot", statusCard, {
    Position = UDim2.new(0, 16, 0, 40),
    Size = UDim2.fromOffset(6, 6),
    BackgroundColor3 = UI.Good,
    BackgroundTransparency = 0,
    BorderSizePixel = 0,
})
local statusDotCorner = Instance.new("UICorner")
statusDotCorner.CornerRadius = UDim.new(1, 0)
statusDotCorner.Parent = statusDot

newLabel("StatusCardValue", statusCard, {
    Position = UDim2.new(0, 30, 0, 34),
    Size = UDim2.new(1, -46, 0, 16),
    Font = Enum.Font.GothamBold,
    Text = "ALL SYSTEMS ONLINE",
    TextSize = 10,
    TextColor3 = UI.Good,
})

newLabel("StatusCardLocation", statusCard, {
    Position = UDim2.new(0, 16, 0, 62),
    Size = UDim2.new(1, -32, 0, 14),
    Font = Enum.Font.GothamMedium,
    Text = "SECTOR A  /  MAIN FLOOR",
    TextSize = 9,
    TextColor3 = UI.Muted,
})

newLabel("StatusCardSession", statusCard, {
    Position = UDim2.new(0, 16, 0, 82),
    Size = UDim2.new(1, -32, 0, 14),
    Font = Enum.Font.Gotham,
    Text = "ACCESS LEVEL  STANDARD",
    TextSize = 9,
    TextColor3 = UI.Faint,
})

-- Terminal panel --------------------------------------------------------------

local panel = newFrame("Terminal", gui, {
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 26, 1, -26),
    Size = UDim2.fromOffset(468, 420),
    BackgroundColor3 = UI.Panel,
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
})

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 5)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = UI.PanelEdge
panelStroke.Transparency = 0.45
panelStroke.Thickness = 1
panelStroke.Parent = panel

local panelAccent = newFrame("PanelAccent", panel, {
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, 0, 0, 2),
    BackgroundColor3 = UI.Accent,
    BackgroundTransparency = 0,
    BorderSizePixel = 0,
})

local kicker = newLabel("Kicker", panel, {
    Size = UDim2.new(1, -56, 0, 16),
    Font = Enum.Font.GothamBold,
    Text = "ACCESS TERMINAL 01  /  TRAINING DIVISION",
    TextSize = 9,
    TextColor3 = UI.Accent,
})

local headline = newLabel("Headline", panel, {
    Size = UDim2.fromOffset(360, 72),
    Font = Enum.Font.GothamBlack,
    Text = "READY FOR\nDEPLOYMENT",
    TextSize = 29,
    TextColor3 = UI.Text,
    TextYAlignment = Enum.TextYAlignment.Top,
})

local description = newLabel("Description", panel, {
    Size = UDim2.new(1, -72, 0, 36),
    Font = Enum.Font.Gotham,
    Text = "The training facility is online. Review the session status, then enter Sector A.",
    TextSize = 12,
    TextColor3 = UI.Muted,
    TextWrapped = true,
    TextYAlignment = Enum.TextYAlignment.Top,
})

local divider = newFrame("Divider", panel, {
    Size = UDim2.new(1, -56, 0, 1),
    BackgroundColor3 = Color3.fromRGB(52, 74, 88),
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
})

local rows = {}
local function infoRow(key, labelText, valueText)
    local label = newLabel("RowLabel" .. key, panel, {
        Size = UDim2.fromOffset(140, 16),
        Font = Enum.Font.GothamMedium,
        Text = labelText,
        TextSize = 9,
        TextColor3 = UI.Faint,
    })

    local value = newLabel("RowValue" .. key, panel, {
        Size = UDim2.fromOffset(200, 16),
        Font = Enum.Font.GothamBold,
        Text = valueText,
        TextSize = 9,
        TextColor3 = Color3.fromRGB(206, 221, 226),
        TextXAlignment = Enum.TextXAlignment.Left,
    })

    table.insert(rows, { label = label, value = value })
end

infoRow("Status", "FACILITY", "ONLINE")
infoRow("Location", "LOCATION", "SECTOR A  /  MAIN FLOOR")
infoRow("Mode", "MODE", "STANDARD TRAINING")

local hint = newLabel("Hint", panel, {
    Size = UDim2.new(1, -56, 0, 14),
    Font = Enum.Font.GothamMedium,
    Text = "DEPLOYMENT WILL BEGIN IMMEDIATELY",
    TextSize = 8,
    TextColor3 = UI.Faint,
})

local button = Instance.new("TextButton")
button.Name = "DeployButton"
button.AnchorPoint = Vector2.new(0, 1)
button.Position = UDim2.new(0, 28, 1, -20)
button.Size = UDim2.new(1, -56, 0, 44)
button.BackgroundColor3 = UI.Accent
button.BackgroundTransparency = 0
button.BorderSizePixel = 0
button.AutoButtonColor = false
button.Font = Enum.Font.GothamBold
button.Text = "ENTER TRAINING"
button.TextColor3 = Color3.fromRGB(7, 20, 26)
button.TextSize = 12
button.ZIndex = 2
button.Parent = panel

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 3)
buttonCorner.Parent = button

local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = UI.AccentBright
buttonStroke.Transparency = 0.55
buttonStroke.Thickness = 1
buttonStroke.Parent = button

-- Responsive layout -----------------------------------------------------------

local camera = workspace.CurrentCamera
local viewportConnection = nil
local destroyed = false

-- Pixel-exact stacking: each element is placed from the bottom of the panel up,
-- so no two elements can overlap at any supported panel height.
local function applyLayout()
    if destroyed then
        return
    end

    local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
    local narrow = viewport.X < 760
    local short = viewport.Y < 560

    local panelWidth = if narrow then math.max(viewport.X - 32, 260) else math.clamp(viewport.X * 0.4, 380, 468)
    local panelHeight = math.clamp(viewport.Y - 132, 268, 420)
    local compact = panelHeight < 372

    panel.Size = UDim2.fromOffset(panelWidth, panelHeight)
    panel.Position = if narrow
        then UDim2.new(0.5, 0, 1, -16)
        else UDim2.new(0, 26, 1, -26)
    panel.AnchorPoint = if narrow then Vector2.new(0.5, 1) else Vector2.new(0, 1)

    -- Title block type scales with the available height, never below readable.
    local headlineSize = if compact then 21 else math.clamp(math.floor(panelHeight * 0.069), 24, 29)
    local headlineHeight = headlineSize * 2.5
    local bodySize = if compact then 11 else 12
    -- The description wraps to a third line on very narrow panels, so reserve
    -- room for it instead of clipping the sentence.
    local bodyLines = if panelWidth < 330 then 4.4 else 2.9
    local bodyHeight = bodySize * bodyLines

    local buttonHeight = if compact then 40 else 44
    local buttonY = panelHeight - 20 - buttonHeight
    button.Size = UDim2.new(1, -56, 0, buttonHeight)
    button.Position = UDim2.new(0, 28, 0, buttonY)

    local hintY = buttonY - 22
    hint.Position = UDim2.new(0, 28, 0, hintY)
    hint.Size = UDim2.new(1, -56, 0, 14)

    local rowsVisible = not compact and panelWidth >= 340
    local valueX = math.min(132, panelWidth * 0.38)
    for _, row in ipairs(rows) do
        row.label.Visible = rowsVisible
        row.value.Visible = rowsVisible
        -- Column widths derive from the label column so the two can never
        -- overlap, whatever the panel width resolves to.
        row.label.Size = UDim2.fromOffset(math.max(valueX - 36, 60), 16)
        row.value.Position = UDim2.new(0, valueX, 0, row.value.Position.Y.Offset)
        row.value.Size = UDim2.new(1, -(valueX + 28), 0, 16)
    end

    local cursor = hintY - 12
    if rowsVisible then
        for index = #rows, 1, -1 do
            local row = rows[index]
            cursor -= 18
            row.label.Position = UDim2.new(0, 28, 0, cursor)
            row.value.Position = UDim2.new(0, valueX, 0, cursor)
            cursor -= 8
        end
        cursor -= 6
    end

    divider.Position = UDim2.new(0, 28, 0, cursor)
    divider.Size = UDim2.new(1, -56, 0, 1)
    cursor -= 14

    description.Position = UDim2.new(0, 28, 0, cursor - bodyHeight)
    description.Size = UDim2.new(1, -64, 0, bodyHeight)
    description.TextSize = bodySize

    headline.Position = UDim2.new(0, 27, 0, cursor - bodyHeight - 10 - headlineHeight)
    headline.Size = UDim2.fromOffset(panelWidth - 60, headlineHeight)
    headline.TextSize = headlineSize

    kicker.Position = UDim2.new(0, 28, 0, cursor - bodyHeight - 10 - headlineHeight - 26)
    kicker.Size = UDim2.new(1, -56, 0, 16)
    kicker.TextSize = if compact then 8 else 9

    topBar.Size = UDim2.new(1, 0, 0, if short then 44 else 54)
    brand.Position = UDim2.new(0, 39, 0, 0)
    brand.TextSize = if narrow then 12 else 14
    brandSub.Visible = not narrow
    topRight.Visible = viewport.X >= 720
    topRight.TextSize = if narrow then 8 else 10

    statusCard.Visible = viewport.X >= 1080 and viewport.Y >= 560
    panelAccent.Size = UDim2.new(1, 0, 0, 2)
end

local function bindViewport()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
    end

    applyLayout()
end

bindViewport()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)

-- Deployment ------------------------------------------------------------------

local pending = false
local baseColor = UI.Accent

local function setPending(value, message)
    pending = value
    button.Active = not value
    button.AutoButtonColor = not value
    button.BackgroundColor3 = if value then UI.AccentDeep else baseColor
    button.Text = if value then "CONNECTING..." else "ENTER TRAINING"
    if message then
        hint.Text = message
        hint.TextColor3 = if value then UI.Accent else UI.Faint
    end
end

button.MouseEnter:Connect(function()
    if pending or destroyed then
        return
    end
    TweenService:Create(button, TweenInfo.new(0.14), { BackgroundColor3 = UI.AccentBright }):Play()
    TweenService:Create(buttonStroke, TweenInfo.new(0.14), { Transparency = 0.2 }):Play()
end)

button.MouseLeave:Connect(function()
    if pending or destroyed then
        return
    end
    TweenService:Create(button, TweenInfo.new(0.18), { BackgroundColor3 = baseColor }):Play()
    TweenService:Create(buttonStroke, TweenInfo.new(0.18), { Transparency = 0.55 }):Play()
end)

local deployAttempt = 0

button.Activated:Connect(function()
    if pending or destroyed or player:GetAttribute("Deployed") == true then
        return
    end
    setPending(true, "CONTACTING TRAINING FACILITY")
    deployRemote:FireServer()

    -- The server always answers, but if a reply is ever lost the button must not
    -- sit disabled forever. This watchdog only releases the interface; it never
    -- claims deployment succeeded.
    deployAttempt += 1
    local attempt = deployAttempt
    task.delay(10, function()
        if destroyed or not pending or attempt ~= deployAttempt then
            return
        end
        if player:GetAttribute("Deployed") == true then
            return
        end
        setPending(false, "NO RESPONSE FROM FACILITY — TRY AGAIN")
        hint.TextColor3 = Color3.fromRGB(226, 150, 132)
    end)
end)

local function teardown()
    if destroyed then
        return
    end

    destroyed = true
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end

    for _, descendant in ipairs(gui:GetDescendants()) do
        if descendant:IsA("GuiObject") then
            local properties = { BackgroundTransparency = 1 }
            if descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox") then
                properties.TextTransparency = 1
            elseif descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
                properties.ImageTransparency = 1
            end
            TweenService:Create(descendant, TweenInfo.new(0.3), properties):Play()
        elseif descendant:IsA("UIStroke") then
            TweenService:Create(descendant, TweenInfo.new(0.3), { Transparency = 1 }):Play()
        end
    end

    task.delay(0.34, function()
        gui:Destroy()
    end)
end

resultRemote.OnClientEvent:Connect(function(success, message)
    if destroyed then
        return
    end

    if success then
        hint.Text = "DEPLOYMENT CONFIRMED"
        hint.TextColor3 = UI.AccentBright
        button.Text = "DEPLOYED"
        teardown()
    else
        setPending(false, message or "DEPLOYMENT UNAVAILABLE — TRY AGAIN")
        hint.TextColor3 = Color3.fromRGB(226, 150, 132)
    end
end)

-- The attribute is the authoritative signal: the interface leaves as soon as
-- the server-confirmed deployment lands, even if the result remote is delayed.
player:GetAttributeChangedSignal("Deployed"):Connect(function()
    if player:GetAttribute("Deployed") == true then
        teardown()
    end
end)

if player:GetAttribute("Deployed") == true then
    gui:Destroy()
    destroyed = true
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed or destroyed or not gui.Parent then
        return
    end
    if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
        button:Activate()
    end
end)
