local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function getRemote(name)
    local remote = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
    remote.Name = name
    remote.Parent = remotes
    return remote
end

local shootRemote = getRemote("Shoot")
local treatRemote = getRemote("Treat")
local stateRemote = getRemote("State")

local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))
local lastShot = {}

local function setInjury(character, zone)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    if zone.Kind == "Fatal" then
        humanoid.Health = 0
        return
    end

    humanoid:TakeDamage(zone.Damage)

    if zone.Kind == "Arm" then
        character:SetAttribute("ArmImpaired", true)
        stateRemote:FireAllClients(character, "ArmImpaired", true)
    elseif zone.Kind == "Leg" then
        character:SetAttribute("LegImpaired", true)
        humanoid.WalkSpeed = 10
        stateRemote:FireAllClients(character, "LegImpaired", true)
    elseif zone.Kind == "Critical" then
        if character:GetAttribute("Critical") then return end
        character:SetAttribute("Critical", true)
        character:SetAttribute("BleedoutAt", workspace:GetServerTimeNow() + zone.BleedoutSeconds)
        stateRemote:FireAllClients(character, "Critical", zone.BleedoutSeconds)

        task.delay(zone.BleedoutSeconds, function()
            if character.Parent and character:GetAttribute("Critical") then
                local currentHumanoid = character:FindFirstChildOfClass("Humanoid")
                if currentHumanoid and currentHumanoid.Health > 0 then
                    currentHumanoid.Health = 0
                end
            end
        end)
    end
end

shootRemote.OnServerEvent:Connect(function(player, origin, direction)
    if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then return end
    if direction.Magnitude < 0.9 or direction.Magnitude > 1.1 then return end

    local now = os.clock()
    if lastShot[player] and now - lastShot[player] < Config.Weapon.FireCooldown then return end
    lastShot[player] = now

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or (origin - root.Position).Magnitude > 12 then return end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character }

    local result = workspace:Raycast(origin, direction.Unit * Config.Weapon.Range, params)
    if not result then return end

    local targetModel = result.Instance:FindFirstAncestorOfClass("Model")
    local targetHumanoid = targetModel and targetModel:FindFirstChildOfClass("Humanoid")
    if not targetHumanoid or targetModel == character then return end

    local zoneName = result.Instance:GetAttribute("HitZone")
    if not zoneName then
        local partName = result.Instance.Name
        if partName == "Head" then zoneName = "Head"
        elseif partName == "HumanoidRootPart" or partName == "UpperTorso" then zoneName = "Core"
        elseif partName:find("Arm") then zoneName = partName:find("Left") and "LeftArm" or "RightArm"
        elseif partName:find("Leg") then zoneName = partName:find("Left") and "LeftLeg" or "RightLeg"
        else zoneName = "Default" end
    end

    local zone = Config.HitZones[zoneName] or Config.HitZones.Default
    setInjury(targetModel, zone)
end)

treatRemote.OnServerEvent:Connect(function(player)
    local character = player.Character
    if not character or not character:GetAttribute("Critical") then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    character:SetAttribute("Critical", false)
    character:SetAttribute("BleedoutAt", nil)
    stateRemote:FireAllClients(character, "Critical", false)
end)

Players.PlayerRemoving:Connect(function(player)
    lastShot[player] = nil
end)

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        character:SetAttribute("ArmImpaired", false)
        character:SetAttribute("LegImpaired", false)
        character:SetAttribute("Critical", false)
        local humanoid = character:WaitForChild("Humanoid")
        humanoid.WalkSpeed = 16
    end)
end)
