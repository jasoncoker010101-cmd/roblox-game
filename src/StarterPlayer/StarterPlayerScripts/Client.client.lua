local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild("Shoot")
local treatRemote = remotes:WaitForChild("Treat")
local stateRemote = remotes:WaitForChild("State")

player.CameraMode = Enum.CameraMode.LockFirstPerson

local blur = Instance.new("BlurEffect")
blur.Name = "InjuryBlur"
blur.Size = 0
blur.Parent = Lighting

local gui = Instance.new("ScreenGui")
gui.Name = "InjuryHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local warning = Instance.new("TextLabel")
warning.Size = UDim2.fromOffset(300, 70)
warning.Position = UDim2.new(0.5, -150, 0.16, 0)
warning.BackgroundColor3 = Color3.fromRGB(35, 12, 12)
warning.BackgroundTransparency = 0.2
warning.TextColor3 = Color3.fromRGB(255, 100, 100)
warning.Font = Enum.Font.GothamBold
warning.TextScaled = true
warning.Visible = false
warning.Parent = gui

local critical = false
local bleedoutEnd = 0
local armImpaired = false
local legImpaired = false

local function fire()
    local camera = workspace.CurrentCamera
    if not camera then return end
    shootRemote:FireServer(camera.CFrame.Position, camera.CFrame.LookVector)
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        fire()
    elseif input.KeyCode == Enum.KeyCode.G and critical then
        treatRemote:FireServer()
    end
end)

stateRemote.OnClientEvent:Connect(function(character, state, value)
    if character ~= player.Character then return end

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
        armImpaired = value
    elseif state == "LegImpaired" then
        legImpaired = value
    end
end)

task.spawn(function()
    while true do
        if critical then
            local remaining = math.max(0, math.ceil(bleedoutEnd - workspace:GetServerTimeNow()))
            warning.Text = "CRITICAL INJURY  •  " .. remaining .. "s\nPress G to stabilize"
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
