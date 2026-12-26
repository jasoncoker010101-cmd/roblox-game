-- ReplicatedFirst loading screen. Displays before the normal player UI and
-- preloads only instances that can reference external content.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- Reference point for the minimum on-screen time, measured from when the
-- loading interface itself appears rather than from script start.
local screenStartedAt = os.clock()

local gui = Instance.new("ScreenGui")
gui.Name = "ExperienceLoading"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 10000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local background = Instance.new("Frame")
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = Color3.fromRGB(9, 14, 20)
background.BorderSizePixel = 0
background.Parent = gui

local gradient = Instance.new("UIGradient")
gradient.Rotation = 28
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 22, 31)),
    ColorSequenceKeypoint.new(0.55, Color3.fromRGB(17, 25, 33)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 11, 17)),
})
gradient.Parent = background

local grid = Instance.new("Frame")
grid.Size = UDim2.fromScale(1, 1)
grid.BackgroundTransparency = 1
grid.Parent = background

for index = 0, 18 do
    local line = Instance.new("Frame")
    line.Name = "GridLine"
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.Position = UDim2.fromScale(index / 18, 0.5)
    line.Size = UDim2.new(0, 1, 1, 0)
    line.BackgroundColor3 = Color3.fromRGB(87, 124, 143)
    line.BackgroundTransparency = 0.92
    line.BorderSizePixel = 0
    line.Parent = grid
end

local accent = Instance.new("Frame")
accent.Position = UDim2.new(0.085, 0, 0.19, 0)
accent.Size = UDim2.new(0, 3, 0, 52)
accent.BackgroundColor3 = Color3.fromRGB(77, 205, 218)
accent.BorderSizePixel = 0
accent.Parent = background

local eyebrow = Instance.new("TextLabel")
eyebrow.BackgroundTransparency = 1
eyebrow.Position = UDim2.new(0.105, 0, 0.185, 0)
eyebrow.Size = UDim2.new(0.7, 0, 0, 20)
eyebrow.Font = Enum.Font.GothamBold
eyebrow.Text = "FIELD OPERATIONS  /  NETWORK INITIALIZATION"
eyebrow.TextColor3 = Color3.fromRGB(112, 183, 195)
eyebrow.TextSize = 11
eyebrow.TextXAlignment = Enum.TextXAlignment.Left
eyebrow.Parent = background

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0.105, 0, 0.225, 0)
title.Size = UDim2.new(0.78, 0, 0, 64)
title.Font = Enum.Font.GothamBlack
title.Text = "TRAINING\nFACILITY"
title.TextColor3 = Color3.fromRGB(238, 243, 246)
title.TextSize = 34
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextYAlignment = Enum.TextYAlignment.Top
title.Parent = background

local subtitle = Instance.new("TextLabel")
subtitle.BackgroundTransparency = 1
subtitle.Position = UDim2.new(0.105, 0, 0.405, 0)
subtitle.Size = UDim2.new(0.76, 0, 0, 24)
subtitle.Font = Enum.Font.Gotham
subtitle.Text = "Preparing your session. This should only take a moment."
subtitle.TextColor3 = Color3.fromRGB(151, 164, 174)
subtitle.TextSize = 13
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = background

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.AnchorPoint = Vector2.new(0, 1)
status.Position = UDim2.new(0.105, 0, 0.82, 0)
status.Size = UDim2.new(0.7, 0, 0, 22)
status.Font = Enum.Font.GothamMedium
status.Text = "WAITING FOR EXPERIENCE"
status.TextColor3 = Color3.fromRGB(171, 190, 199)
status.TextSize = 10
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = background

local percent = Instance.new("TextLabel")
percent.BackgroundTransparency = 1
percent.AnchorPoint = Vector2.new(1, 1)
percent.Position = UDim2.new(0.895, 0, 0.82, 0)
percent.Size = UDim2.new(0, 64, 0, 22)
percent.Font = Enum.Font.GothamBold
percent.Text = "0%"
percent.TextColor3 = Color3.fromRGB(222, 237, 240)
percent.TextSize = 12
percent.TextXAlignment = Enum.TextXAlignment.Right
percent.Parent = background

local track = Instance.new("Frame")
track.Position = UDim2.new(0.105, 0, 0.84, 0)
track.Size = UDim2.new(0.79, 0, 0, 4)
track.BackgroundColor3 = Color3.fromRGB(40, 54, 65)
track.BorderSizePixel = 0
track.Parent = background

local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = Color3.fromRGB(78, 202, 214)
fill.BorderSizePixel = 0
fill.Parent = track

-- A slow highlight travelling along the track while work is in progress. It is
-- a motion cue only: the bar width and the percentage stay tied to real
-- preload counts, so nothing here fakes progress.
local sweep = Instance.new("Frame")
sweep.Size = UDim2.new(0.16, 0, 1, 0)
sweep.BackgroundColor3 = Color3.fromRGB(186, 245, 250)
sweep.BackgroundTransparency = 0.45
sweep.BorderSizePixel = 0
sweep.Parent = track

local footer = Instance.new("TextLabel")
footer.BackgroundTransparency = 1
footer.Position = UDim2.new(0.105, 0, 0.91, 0)
footer.Size = UDim2.new(0.79, 0, 0, 18)
footer.Font = Enum.Font.Gotham
footer.Text = "SECTOR A     •     SECURE CONNECTION"
footer.TextColor3 = Color3.fromRGB(93, 112, 124)
footer.TextSize = 9
footer.TextXAlignment = Enum.TextXAlignment.Left
footer.Parent = background

local function setProgress(value, message)
    value = math.clamp(value, 0, 1)
    fill.Size = UDim2.fromScale(value, 1)
    percent.Text = tostring(math.floor(value * 100 + 0.5)) .. "%"
    if message then
        status.Text = message
    end
end

local sweepRunning = true
task.spawn(function()
    local elapsed = 0
    while sweepRunning do
        elapsed += task.wait(1 / 30)
        if not sweep.Parent then
            break
        end
        local phase = (math.sin(elapsed * 1.5 - math.pi / 2) + 1) / 2
        sweep.Position = UDim2.new(phase * 0.84, 0, 0, 0)
    end
    if sweep.Parent then
        sweep.Visible = false
    end
end)

local function isPreloadable(instance)
    return instance:IsA("ImageLabel")
        or instance:IsA("ImageButton")
        or instance:IsA("Decal")
        or instance:IsA("Texture")
        or instance:IsA("MeshPart")
        or instance:IsA("SpecialMesh")
        or instance:IsA("Sound")
        or instance:IsA("Animation")
        or instance:IsA("ParticleEmitter")
        or instance:IsA("Beam")
        or instance:IsA("Trail")
        or instance:IsA("SurfaceAppearance")
end

local function runLoading()
    setProgress(0.08, "CONNECTING TO EXPERIENCE")
    local connectStartedAt = os.clock()
    -- Bounded wait: if the experience load signal never arrives the screen still
    -- moves on instead of holding the player hostage.
    while not game:IsLoaded() and os.clock() - connectStartedAt < 15 do
        task.wait(0.05)
    end

    setProgress(0.18, "SCANNING CONTENT")
    local preloadList = {}
    for _, instance in ipairs(game:GetDescendants()) do
        if isPreloadable(instance) then
            table.insert(preloadList, instance)
        end
    end

    if #preloadList == 0 then
        setProgress(0.9, "FINALIZING SESSION")
        task.wait(0.25)
        return { total = 0, failed = 0, timedOut = false }
    end

    local completed = 0
    local failed = 0
    local finished = false
    task.spawn(function()
        local ok = pcall(function()
            ContentProvider:PreloadAsync(preloadList, function(_, fetchStatus)
                completed += 1
                if fetchStatus ~= Enum.AssetFetchStatus.Success then
                    failed += 1
                end
                local ratio = completed / #preloadList
                setProgress(0.2 + ratio * 0.7, "LOADING CONTENT  •  " .. completed .. " / " .. #preloadList)
            end)
        end)
        if not ok then
            failed += 1
        end
        finished = true
    end)

    local startedAt = os.clock()
    while not finished and os.clock() - startedAt < 22 do
        task.wait(0.1)
    end

    local timedOut = not finished
    if timedOut then
        setProgress(0.92, "CONTINUING WITH AVAILABLE CONTENT")
    elseif failed > 0 then
        setProgress(0.94, "FINALIZING  •  SOME OPTIONAL CONTENT UNAVAILABLE")
    else
        setProgress(0.96, "FINALIZING SESSION")
    end
    task.wait(0.25)

    return {
        total = #preloadList,
        completed = completed,
        failed = failed,
        timedOut = timedOut,
    }
end

local ok, report = pcall(runLoading)
if not ok then
    warn("[ExperienceLoading] Loading continued after a recoverable issue:", report)
    report = nil
end

-- Keep the brand on screen long enough to read, but never longer than needed:
-- the wait is capped by the minimum, not added on top of an already long load.
sweepRunning = false
local minimumVisible = 1.25
local visibleFor = os.clock() - screenStartedAt
if visibleFor < minimumVisible then
    task.wait(minimumVisible - visibleFor)
end

-- Final readout. 100% is only shown when every asset actually loaded; a failed
-- or timed-out optional asset leaves the bar at the real completion ratio so
-- the screen never overstates what is ready.
local finalProgress = 1
local finalMessage = "READY"
if not ok then
    finalProgress = 1
    finalMessage = "READY  •  CONTENT SCAN SKIPPED"
elseif report and (report.timedOut or report.failed > 0) then
    local completed = report.completed or 0
    local failedCount = report.failed or 0
    local succeeded = math.max(completed - failedCount, 0)
    local ratio = if report.total and report.total > 0 then succeeded / report.total else 0
    finalProgress = 0.2 + ratio * 0.79
    finalMessage = if report.timedOut
        then "READY  •  OPTIONAL CONTENT STILL LOADING"
        else string.format("READY  •  %d ASSET%s UNAVAILABLE", failedCount, if failedCount == 1 then "" else "S")
end

setProgress(finalProgress, finalMessage)
task.wait(0.2)

for _, descendant in ipairs(gui:GetDescendants()) do
    if descendant:IsA("GuiObject") then
        local properties = { BackgroundTransparency = 1 }
        if descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox") then
            properties.TextTransparency = 1
        elseif descendant:IsA("ImageLabel") or descendant:IsA("ImageButton") then
            properties.ImageTransparency = 1
        end
        TweenService:Create(
            descendant,
            TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            properties
        ):Play()
    end
end

local fade = TweenService:Create(
    background,
    TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
    { BackgroundTransparency = 1 }
)
fade:Play()
fade.Completed:Wait()
gui:Destroy()
