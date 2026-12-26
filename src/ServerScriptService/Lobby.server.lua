-- Operations lobby world and server-authoritative deployment flow.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LOBBY_ORIGIN = Vector3.new(520, 0, 0)
local LOBBY_NAME = "OperationsLobby"

local previous = Workspace:FindFirstChild(LOBBY_NAME)
if previous then
    previous:Destroy()
end

local lobby = Instance.new("Model")
lobby.Name = LOBBY_NAME
lobby.Parent = Workspace

local function part(name, size, position, material, color, parent, transparency)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = size
    object.CFrame = CFrame.new(position)
    object.Anchored = true
    object.Material = material or Enum.Material.Metal
    object.Color = color or Color3.fromRGB(35, 46, 56)
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.CanCollide = true
    object.CastShadow = true
    object.Transparency = transparency or 0
    object.Parent = parent or lobby
    return object
end

local function panelText(parent, name, text, size, position, textSize, color)
    local board = part(name, size, position, Enum.Material.SmoothPlastic, Color3.fromRGB(15, 23, 31), parent)
    board.CanCollide = false
    board.CastShadow = false
    local surface = Instance.new("SurfaceGui")
    surface.Face = Enum.NormalId.Back
    surface.CanvasSize = Vector2.new(900, 360)
    surface.LightInfluence = 0
    surface.Parent = board
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.Text = text
    label.TextColor3 = color or Color3.fromRGB(226, 237, 241)
    label.TextSize = textSize or 30
    label.TextWrapped = true
    label.Parent = surface
    return board
end

-- Architecture and restrained cyan accent lighting.
part("Floor", Vector3.new(92, 2, 72), LOBBY_ORIGIN + Vector3.new(0, -1, 0), Enum.Material.Concrete, Color3.fromRGB(37, 46, 54))
part("BackWall", Vector3.new(92, 22, 2), LOBBY_ORIGIN + Vector3.new(0, 10, -35), Enum.Material.Concrete, Color3.fromRGB(25, 34, 43))
part("LeftWall", Vector3.new(2, 22, 72), LOBBY_ORIGIN + Vector3.new(-45, 10, 0), Enum.Material.Concrete, Color3.fromRGB(29, 39, 48))
part("RightWall", Vector3.new(2, 22, 72), LOBBY_ORIGIN + Vector3.new(45, 10, 0), Enum.Material.Concrete, Color3.fromRGB(29, 39, 48))
part("Ceiling", Vector3.new(92, 2, 72), LOBBY_ORIGIN + Vector3.new(0, 21, 0), Enum.Material.Metal, Color3.fromRGB(18, 26, 34))

-- Front wall closes the room. Without it the player could walk out of the lobby
-- into empty space, which reads as an unfinished map rather than an operations
-- center. The recessed entry gives the room a believable way in.
part("FrontWall", Vector3.new(92, 22, 2), LOBBY_ORIGIN + Vector3.new(0, 10, 35), Enum.Material.Concrete, Color3.fromRGB(24, 33, 42))
part("EntryRecess", Vector3.new(24, 15, 0.6), LOBBY_ORIGIN + Vector3.new(0, 7.5, 33.9), Enum.Material.Metal, Color3.fromRGB(14, 21, 28))
part("EntryLintel", Vector3.new(26, 0.5, 1.2), LOBBY_ORIGIN + Vector3.new(0, 15.6, 33.6), Enum.Material.Metal, Color3.fromRGB(58, 74, 86))
part("EntryLightLeft", Vector3.new(0.25, 9, 0.25), LOBBY_ORIGIN + Vector3.new(-11.6, 7, 33.5), Enum.Material.Neon, Color3.fromRGB(58, 158, 173))
part("EntryLightRight", Vector3.new(0.25, 9, 0.25), LOBBY_ORIGIN + Vector3.new(11.6, 7, 33.5), Enum.Material.Neon, Color3.fromRGB(58, 158, 173))

for x = -36, 36, 12 do
    part("WallRib", Vector3.new(0.22, 17, 0.35), LOBBY_ORIGIN + Vector3.new(x, 10, -33.8), Enum.Material.Metal, Color3.fromRGB(66, 82, 94))
end
part("HeaderLight", Vector3.new(76, 0.18, 0.35), LOBBY_ORIGIN + Vector3.new(0, 19.2, -33.7), Enum.Material.Neon, Color3.fromRGB(65, 190, 205))
part("FloorGuide", Vector3.new(68, 0.08, 0.28), LOBBY_ORIGIN + Vector3.new(0, 0.08, 22), Enum.Material.Neon, Color3.fromRGB(58, 137, 151))
part("FloorInset", Vector3.new(46, 0.04, 22), LOBBY_ORIGIN + Vector3.new(0, 0.04, 0), Enum.Material.Slate, Color3.fromRGB(47, 59, 68))

for _, x in ipairs({ -43.8, 43.8 }) do
    for z = -20, 20, 20 do
        local glass = part("GlazedPanel", Vector3.new(0.18, 13, 16), LOBBY_ORIGIN + Vector3.new(x, 11, z), Enum.Material.Glass, Color3.fromRGB(91, 137, 154), lobby, 0.55)
        glass.CanCollide = false
        local mullion = part("WindowFrame", Vector3.new(0.32, 13.4, 0.3), LOBBY_ORIGIN + Vector3.new(x * 1.001, 11, z + 8), Enum.Material.Metal, Color3.fromRGB(33, 44, 54))
        mullion.CanCollide = false
    end
end

panelText(lobby, "LobbyTitle", "OPERATIONS\nCENTER", Vector3.new(34, 9, 0.35), LOBBY_ORIGIN + Vector3.new(-20, 12, -33.65), 48, Color3.fromRGB(230, 240, 244))
panelText(lobby, "LobbySubTitle", "SECTOR A  /  TRAINING DIVISION", Vector3.new(34, 2.2, 0.35), LOBBY_ORIGIN + Vector3.new(-20, 5.8, -33.62), 22, Color3.fromRGB(99, 195, 207))
panelText(lobby, "StatusBoard", "FACILITY STATUS  •  ONLINE\nTRAINING FLOOR  •  READY\nACCESS LEVEL  •  STANDARD", Vector3.new(25, 8, 0.35), LOBBY_ORIGIN + Vector3.new(25, 11, -33.65), 25, Color3.fromRGB(178, 207, 216))

for index = -2, 2 do
    local x = index * 7
    part("ConsoleDesk", Vector3.new(5.8, 2.4, 2.2), LOBBY_ORIGIN + Vector3.new(x, 1.2, -23), Enum.Material.Metal, Color3.fromRGB(31, 42, 51))
    local screen = part("ConsoleScreen", Vector3.new(5.2, 3.1, 0.18), LOBBY_ORIGIN + Vector3.new(x, 4, -24.1), Enum.Material.Glass, Color3.fromRGB(35, 91, 106), lobby, 0.12)
    screen.CanCollide = false
    local glow = Instance.new("SurfaceLight")
    glow.Face = Enum.NormalId.Front
    glow.Range = 8
    glow.Brightness = 0.35
    glow.Color = Color3.fromRGB(82, 190, 205)
    glow.Parent = screen
end

for _, x in ipairs({ -28, 0, 28 }) do
    local fixture = part("CeilingFixture", Vector3.new(10, 0.25, 1.4), LOBBY_ORIGIN + Vector3.new(x, 19.7, 0), Enum.Material.Neon, Color3.fromRGB(185, 218, 225))
    fixture.CanCollide = false
    local light = Instance.new("SurfaceLight")
    light.Face = Enum.NormalId.Bottom
    light.Range = 30
    light.Brightness = 1.1
    light.Color = Color3.fromRGB(184, 215, 224)
    light.Parent = fixture
end

local spawn = Instance.new("SpawnLocation")
spawn.Name = "LobbySpawn"
spawn.Size = Vector3.new(8, 1, 8)
spawn.CFrame = CFrame.new(LOBBY_ORIGIN + Vector3.new(0, 0.5, 12))
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Parent = lobby

local remotes = ReplicatedStorage:FindFirstChild("LobbyRemotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "LobbyRemotes"
    remotes.Parent = ReplicatedStorage
end

local deployRemote = remotes:FindFirstChild("Deploy")
if not deployRemote then
    deployRemote = Instance.new("RemoteEvent")
    deployRemote.Name = "Deploy"
    deployRemote.Parent = remotes
end

local resultRemote = remotes:FindFirstChild("DeployResult")
if not resultRemote then
    resultRemote = Instance.new("RemoteEvent")
    resultRemote.Name = "DeployResult"
    resultRemote.Parent = remotes
end

local function getFacilitySpawn()
    local facility = Workspace:FindFirstChild("ModernTrainingFacility")
    local spawnArea = facility and facility:FindFirstChild("SpawnArea")
    local facilitySpawn = spawnArea and spawnArea:FindFirstChild("FacilitySpawn")
    if facilitySpawn and facilitySpawn:IsA("SpawnLocation") then
        return facilitySpawn
    end
    return nil
end

local function moveCharacterTo(player, character, targetSpawn)
    local root = character:WaitForChild("HumanoidRootPart", 10)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not root or not humanoid or humanoid.Health <= 0 then
        return
    end
    root.CFrame = targetSpawn.CFrame + Vector3.new(0, 3, 0)
end

local function setupPlayer(player)
    player:SetAttribute("Deployed", false)
    player.RespawnLocation = spawn

    local function onCharacter(character)
        task.spawn(function()
            if player:GetAttribute("Deployed") == true then
                local facilitySpawn = getFacilitySpawn()
                local startedAt = os.clock()
                while not facilitySpawn and os.clock() - startedAt < 20 do
                    task.wait(0.2)
                    facilitySpawn = getFacilitySpawn()
                end
                if facilitySpawn and player.Character == character then
                    player.RespawnLocation = facilitySpawn
                    moveCharacterTo(player, character, facilitySpawn)
                end
            else
                moveCharacterTo(player, character, spawn)
            end
        end)
    end

    player.CharacterAdded:Connect(onCharacter)
    if player.Character then
        onCharacter(player.Character)
    end
end

deployRemote.OnServerEvent:Connect(function(player)
    if player:GetAttribute("Deployed") == true then
        resultRemote:FireClient(player, true, "Already deployed.")
        return
    end

    local facilitySpawn = getFacilitySpawn()
    if not facilitySpawn then
        resultRemote:FireClient(player, false, "Facility is still initializing. Please try again.")
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then
        resultRemote:FireClient(player, false, "Your character is not ready yet.")
        return
    end

    player:SetAttribute("Deployed", true)
    player.RespawnLocation = facilitySpawn
    root.CFrame = facilitySpawn.CFrame + Vector3.new(0, 3, 0)
    resultRemote:FireClient(player, true, "Deployment confirmed.")
end)

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
    setupPlayer(player)
end

print("[OperationsLobby] Lobby and deployment flow ready.")
