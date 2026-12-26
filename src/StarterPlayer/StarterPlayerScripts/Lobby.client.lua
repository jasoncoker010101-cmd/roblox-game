-- Operations lobby interface. The server validates and performs deployment.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("LobbyRemotes")
local deployRemote = remotes:WaitForChild("Deploy")
local resultRemote = remotes:WaitForChild("DeployResult")

local gui = Instance.new("ScreenGui")
gui.Name = "OperationsLobbyUI"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = Color3.fromRGB(8, 13, 19)
root.BackgroundTransparency = 0.12
root.BorderSizePixel = 0
root.Parent = gui

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 66)
topBar.BackgroundColor3 = Color3.fromRGB(13, 21, 29)
topBar.BackgroundTransparency = 0.06
topBar.BorderSizePixel = 0
topBar.Parent = root

local brandMark = Instance.new("Frame")
brandMark.Position = UDim2.new(0, 34, 0.5, -13)
brandMark.Size = UDim2.fromOffset(4, 26)
brandMark.BackgroundColor3 = Color3.fromRGB(75, 205, 216)
brandMark.BorderSizePixel = 0
brandMark.Parent = topBar

local brand = Instance.new("TextLabel")
brand.BackgroundTransparency = 1
brand.Position = UDim2.new(0, 49, 0, 0)
brand.Size = UDim2.new(0, 270, 1, 0)
brand.Font = Enum.Font.GothamBold
brand.Text = "FIELD OPERATIONS"
brand.TextColor3 = Color3.fromRGB(232, 240, 243)
brand.TextSize = 15
brand.TextXAlignment = Enum.TextXAlignment.Left
brand.Parent = topBar

local topRight = Instance.new("TextLabel")
topRight.BackgroundTransparency = 1
topRight.AnchorPoint = Vector2.new(1, 0)
topRight.Position = UDim2.new(1, -34, 0, 0)
topRight.Size = UDim2.new(0, 250, 1, 0)
topRight.Font = Enum.Font.GothamMedium
topRight.Text = "SECURE SESSION  /  SECTOR A"
topRight.TextColor3 = Color3.fromRGB(126, 154, 166)
topRight.TextSize = 10
topRight.TextXAlignment = Enum.TextXAlignment.Right
topRight.Parent = topBar

local content = Instance.new("Frame")
content.BackgroundTransparency = 1
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.54)
content.Size = UDim2.new(0.84, 0, 0.72, 0)
content.Parent = root

local maxWidth = Instance.new("UISizeConstraint")
maxWidth.MaxSize = Vector2.new(1080, 620)
maxWidth.MinSize = Vector2.new(300, 360)
maxWidth.Parent = content

local left = Instance.new("Frame")
left.BackgroundTransparency = 1
left.Size = UDim2.new(0.56, -18, 1, 0)
left.Parent = content

local kicker = Instance.new("TextLabel")
kicker.BackgroundTransparency = 1
kicker.Position = UDim2.new(0, 0, 0.08, 0)
kicker.Size = UDim2.new(1, 0, 0, 22)
kicker.Font = Enum.Font.GothamBold
kicker.Text = "TRAINING DIVISION     /     ACCESS TERMINAL 01"
kicker.TextColor3 = Color3.fromRGB(91, 194, 207)
kicker.TextSize = 10
kicker.TextXAlignment = Enum.TextXAlignment.Left
kicker.Parent = left

local headline = Instance.new("TextLabel")
headline.BackgroundTransparency = 1
headline.Position = UDim2.new(0, 0, 0.19, 0)
headline.Size = UDim2.new(1, 0, 0, 112)
headline.Font = Enum.Font.GothamBlack
headline.Text = "READY FOR\nDEPLOYMENT"
headline.TextColor3 = Color3.fromRGB(239, 244, 246)
headline.TextSize = 39
headline.TextXAlignment = Enum.TextXAlignment.Left
headline.TextYAlignment = Enum.TextYAlignment.Top
headline.Parent = left

local description = Instance.new("TextLabel")
description.BackgroundTransparency = 1
description.Position = UDim2.new(0, 0, 0.49, 0)
description.Size = UDim2.new(0.9, 0, 0, 54)
description.Font = Enum.Font.Gotham
description.Text = "The training facility is online. Review the session status, then enter Sector A."
description.TextColor3 = Color3.fromRGB(156, 171, 181)
description.TextSize = 14
description.TextWrapped = true
description.TextXAlignment = Enum.TextXAlignment.Left
description.TextYAlignment = Enum.TextYAlignment.Top
description.Parent = left

local divider = Instance.new("Frame")
divider.Position = UDim2.new(0, 0, 0.68, 0)
divider.Size = UDim2.new(0.78, 0, 0, 1)
divider.BackgroundColor3 = Color3.fromRGB(55, 75, 87)
divider.BorderSizePixel = 0
divider.Parent = left

local sessionInfo = Instance.new("TextLabel")
sessionInfo.BackgroundTransparency = 1
sessionInfo.Position = UDim2.new(0, 0, 0.72, 0)
sessionInfo.Size = UDim2.new(0.85, 0, 0, 44)
sessionInfo.Font = Enum.Font.GothamMedium
sessionInfo.Text = "SESSION     STANDARD TRAINING\nLOCATION   SECTOR A  /  MAIN FLOOR"
sessionInfo.TextColor3 = Color3.fromRGB(125, 148, 160)
sessionInfo.TextSize = 10
sessionInfo.TextXAlignment = Enum.TextXAlignment.Left
sessionInfo.TextYAlignment = Enum.TextYAlignment.Top
sessionInfo.Parent = left

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(1, 0.5)
card.Position = UDim2.new(1, 0, 0.5, 0)
card.Size = UDim2.new(0.39, 0, 0.78, 0)
card.BackgroundColor3 = Color3.fromRGB(17, 27, 36)
card.BorderSizePixel = 0
card.Parent = content

local cardCorner = Instance.new("UICorner")
cardCorner.CornerRadius = UDim.new(0, 5)
cardCorner.Parent = card

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = Color3.fromRGB(62, 91, 105)
cardStroke.Transparency = 0.48
cardStroke.Thickness = 1
cardStroke.Parent = card

local cardTop = Instance.new("Frame")
cardTop.Size = UDim2.new(1, 0, 0, 3)
cardTop.BackgroundColor3 = Color3.fromRGB(75, 195, 207)
cardTop.BorderSizePixel = 0
cardTop.Parent = card

local cardLabel = Instance.new("TextLabel")
cardLabel.BackgroundTransparency = 1
cardLabel.Position = UDim2.new(0, 22, 0, 24)
cardLabel.Size = UDim2.new(1, -44, 0, 20)
cardLabel.Font = Enum.Font.GothamBold
cardLabel.Text = "FACILITY OVERVIEW"
cardLabel.TextColor3 = Color3.fromRGB(193, 211, 218)
cardLabel.TextSize = 11
cardLabel.TextXAlignment = Enum.TextXAlignment.Left
cardLabel.Parent = card

local statusDot = Instance.new("Frame")
statusDot.Position = UDim2.new(0, 22, 0, 68)
statusDot.Size = UDim2.fromOffset(7, 7)
statusDot.BackgroundColor3 = Color3.fromRGB(92, 214, 160)
statusDot.BorderSizePixel = 0
statusDot.Parent = card
local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = statusDot

local statusText = Instance.new("TextLabel")
statusText.BackgroundTransparency = 1
statusText.Position = UDim2.new(0, 39, 0, 59)
statusText.Size = UDim2.new(1, -61, 0, 25)
statusText.Font = Enum.Font.GothamBold
statusText.Text = "SYSTEMS ONLINE"
statusText.TextColor3 = Color3.fromRGB(135, 214, 177)
statusText.TextSize = 10
statusText.TextXAlignment = Enum.TextXAlignment.Left
statusText.Parent = card

local cardDivider = Instance.new("Frame")
cardDivider.Position = UDim2.new(0, 22, 0, 101)
cardDivider.Size = UDim2.new(1, -44, 0, 1)
cardDivider.BackgroundColor3 = Color3.fromRGB(52, 70, 82)
cardDivider.BorderSizePixel = 0
cardDivider.Parent = card

local function infoRow(labelText, valueText, y)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.new(0, 22, 0, y)
    label.Size = UDim2.new(0.45, 0, 0, 20)
    label.Font = Enum.Font.GothamMedium
    label.Text = labelText
    label.TextColor3 = Color3.fromRGB(112, 137, 149)
    label.TextSize = 9
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = card

    local value = Instance.new("TextLabel")
    value.BackgroundTransparency = 1
    value.Position = UDim2.new(0.45, 0, 0, y)
    value.Size = UDim2.new(0.55, -22, 0, 20)
    value.Font = Enum.Font.GothamBold
    value.Text = valueText
    value.TextColor3 = Color3.fromRGB(204, 219, 224)
    value.TextSize = 9
    value.TextXAlignment = Enum.TextXAlignment.Right
    value.Parent = card
end

infoRow("LOCATION", "SECTOR A", 119)
infoRow("MODE", "TRAINING", 151)
infoRow("ACCESS", "GRANTED", 183)

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -24)
button.Size = UDim2.new(1, -44, 0, 48)
button.BackgroundColor3 = Color3.fromRGB(65, 171, 185)
button.BorderSizePixel = 0
button.AutoButtonColor = false
button.Font = Enum.Font.GothamBold
button.Text = "ENTER TRAINING"
button.TextColor3 = Color3.fromRGB(8, 22, 29)
button.TextSize = 12
button.Parent = card

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 3)
buttonCorner.Parent = button

local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = Color3.fromRGB(137, 226, 232)
buttonStroke.Transparency = 0.62
buttonStroke.Parent = button

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 1, -6)
hint.Size = UDim2.new(1, -40, 0, 15)
hint.Font = Enum.Font.Gotham
hint.Text = "DEPLOYMENT WILL BEGIN IMMEDIATELY"
hint.TextColor3 = Color3.fromRGB(111, 137, 148)
hint.TextSize = 8
hint.Parent = card

-- Reflow the two-column terminal into a stacked layout on narrow screens.
local camera = workspace.CurrentCamera
local function applyLayout()
    local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
    if viewport.X < 720 then
        content.Size = UDim2.new(0.9, 0, 0.78, 0)
        maxWidth.MinSize = Vector2.new(260, 280)
        left.Size = UDim2.new(1, 0, 0.39, 0)
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 0, 0.43, 0)
        card.Size = UDim2.new(1, 0, 0.55, 0)
        headline.TextSize = math.clamp(math.floor(viewport.X * 0.075), 24, 32)
        description.TextSize = 12
        brand.TextSize = 12
        topRight.TextSize = 8
    else
        content.Size = UDim2.new(0.84, 0, 0.72, 0)
        maxWidth.MinSize = Vector2.new(300, 360)
        left.Size = UDim2.new(0.56, -18, 1, 0)
        card.AnchorPoint = Vector2.new(1, 0.5)
        card.Position = UDim2.new(1, 0, 0.5, 0)
        card.Size = UDim2.new(0.39, 0, 0.78, 0)
        headline.TextSize = 39
        description.TextSize = 14
        brand.TextSize = 15
        topRight.TextSize = 10
    end
end

applyLayout()
if camera then
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    camera = workspace.CurrentCamera
    if camera then
        camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
        applyLayout()
    end
end)

local pending = false
local function setPending(value, message)
    pending = value
    button.Active = not value
    button.AutoButtonColor = not value
    button.BackgroundColor3 = if value then Color3.fromRGB(59, 101, 111) else Color3.fromRGB(65, 171, 185)
    button.Text = if value then "CONNECTING..." else "ENTER TRAINING"
    if message then
        hint.Text = message
    end
end

button.MouseEnter:Connect(function()
    if not pending then
        TweenService:Create(button, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(93, 199, 208) }):Play()
    end
end)
button.MouseLeave:Connect(function()
    if not pending then
        TweenService:Create(button, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(65, 171, 185) }):Play()
    end
end)

button.Activated:Connect(function()
    if pending or player:GetAttribute("Deployed") == true then
        return
    end
    setPending(true, "CONTACTING TRAINING FACILITY")
    deployRemote:FireServer()
end)

resultRemote.OnClientEvent:Connect(function(success, message)
    if success then
        hint.Text = "DEPLOYMENT CONFIRMED"
        for _, descendant in ipairs(root:GetDescendants()) do
            if descendant:IsA("GuiObject") then
                local properties = { BackgroundTransparency = 1 }
                if descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox") then
                    properties.TextTransparency = 1
                elseif descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
                    properties.ImageTransparency = 1
                end
                TweenService:Create(descendant, TweenInfo.new(0.35), properties):Play()
            end
        end
        local fade = TweenService:Create(root, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
        fade:Play()
        fade.Completed:Wait()
        gui:Destroy()
    else
        setPending(false, message or "DEPLOYMENT UNAVAILABLE — TRY AGAIN")
    end
end)

player:GetAttributeChangedSignal("Deployed"):Connect(function()
    if player:GetAttribute("Deployed") == true and gui.Parent then
        gui:Destroy()
    end
end)

if player:GetAttribute("Deployed") == true then
    gui:Destroy()
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed or not gui.Parent then
        return
    end
    if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
        button:Activate()
    end
end)
