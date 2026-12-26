local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "Remotes"
    remotes.Parent = ReplicatedStorage
end

local function getRemote(name)
    local remote = remotes:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = remotes
    end
    return remote
end

local shootRemote = getRemote("Shoot")
local treatRemote = getRemote("Treat")
local stateRemote = getRemote("State")
local reloadRemote = getRemote("Reload")
local weaponStateRemote = getRemote("WeaponState")
local shotFxRemote = getRemote("ShotFX")

local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))
local weaponStates = {}

local function newWeaponState()
    return {
        Magazine = Config.Weapon.MagazineSize,
        Reserve = Config.Weapon.ReserveAmmo,
        Reloading = false,
        LastShotAt = 0,
        ReloadToken = 0,
    }
end

local function sendWeaponState(player)
    local state = weaponStates[player]
    if not state then
        return
    end

    weaponStateRemote:FireClient(player, {
        Magazine = state.Magazine,
        Reserve = state.Reserve,
        Reloading = state.Reloading,
    })
end

local function isFiniteVector(vector)
    return vector.X == vector.X
        and vector.Y == vector.Y
        and vector.Z == vector.Z
        and math.abs(vector.X) < 100000
        and math.abs(vector.Y) < 100000
        and math.abs(vector.Z) < 100000
end

local function setInjury(character, zone)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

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
        if character:GetAttribute("Critical") then
            return
        end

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
    if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
        return
    end
    if not isFiniteVector(origin) or not isFiniteVector(direction) then
        return
    end

    local directionMagnitude = direction.Magnitude
    if directionMagnitude < 0.9 or directionMagnitude > 1.1 then
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root then
        return
    end
    if (origin - root.Position).Magnitude > 12 then
        return
    end

    local state = weaponStates[player]
    if not state or state.Reloading then
        return
    end
    if state.Magazine <= 0 then
        sendWeaponState(player)
        return
    end

    local now = os.clock()
    if now - state.LastShotAt < Config.Weapon.FireCooldown then
        return
    end

    state.LastShotAt = now
    state.Magazine -= 1
    sendWeaponState(player)

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character }

    local result = workspace:Raycast(origin, direction.Unit * Config.Weapon.Range, params)
    local fxStart = root.CFrame:PointToWorldSpace(Vector3.new(0.48, 1.18, -0.55))
    local fxEnd = if result then result.Position else origin + direction.Unit * Config.Weapon.Range
    shotFxRemote:FireAllClients(player, fxStart, fxEnd)

    if not result then
        return
    end

    local targetModel = result.Instance:FindFirstAncestorOfClass("Model")
    local targetHumanoid = targetModel and targetModel:FindFirstChildOfClass("Humanoid")
    if not targetHumanoid or targetModel == character then
        return
    end

    local zoneName = result.Instance:GetAttribute("HitZone")
    if not zoneName then
        local partName = result.Instance.Name
        if partName == "Head" then
            zoneName = "Head"
        elseif partName == "HumanoidRootPart" or partName == "UpperTorso" then
            zoneName = "Core"
        elseif partName:find("Arm") then
            zoneName = partName:find("Left") and "LeftArm" or "RightArm"
        elseif partName:find("Leg") then
            zoneName = partName:find("Left") and "LeftLeg" or "RightLeg"
        else
            zoneName = "Default"
        end
    end

    local zone = Config.HitZones[zoneName] or Config.HitZones.Default
    setInjury(targetModel, zone)
end)

reloadRemote.OnServerEvent:Connect(function(player)
    local state = weaponStates[player]
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if not state or not humanoid or humanoid.Health <= 0 then
        return
    end
    if state.Reloading or state.Magazine >= Config.Weapon.MagazineSize or state.Reserve <= 0 then
        sendWeaponState(player)
        return
    end

    state.Reloading = true
    state.ReloadToken += 1
    local reloadToken = state.ReloadToken
    local reloadCharacter = character
    sendWeaponState(player)

    task.delay(Config.Weapon.ReloadSeconds, function()
        if not player.Parent or weaponStates[player] ~= state or state.ReloadToken ~= reloadToken then
            return
        end

        if player.Character ~= reloadCharacter then
            return
        end

        local currentHumanoid = reloadCharacter:FindFirstChildOfClass("Humanoid")
        if not currentHumanoid or currentHumanoid.Health <= 0 then
            state.Reloading = false
            sendWeaponState(player)
            return
        end

        local needed = Config.Weapon.MagazineSize - state.Magazine
        local loaded = math.min(needed, state.Reserve)
        state.Magazine += loaded
        state.Reserve -= loaded
        state.Reloading = false
        sendWeaponState(player)
    end)
end)

treatRemote.OnServerEvent:Connect(function(player)
    local character = player.Character
    if not character or not character:GetAttribute("Critical") then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    character:SetAttribute("Critical", false)
    character:SetAttribute("BleedoutAt", nil)
    stateRemote:FireAllClients(character, "Critical", false)
end)

local function setupCharacter(player, character)
    weaponStates[player] = newWeaponState()

    character:SetAttribute("ArmImpaired", false)
    character:SetAttribute("LegImpaired", false)
    character:SetAttribute("Critical", false)

    local humanoid = character:WaitForChild("Humanoid")
    humanoid.WalkSpeed = 16

    task.defer(function()
        if player.Parent and player.Character == character then
            sendWeaponState(player)
        end
    end)
end

local function setupPlayer(player)
    player.CharacterAdded:Connect(function(character)
        setupCharacter(player, character)
    end)

    if player.Character then
        setupCharacter(player, player.Character)
    end
end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in Players:GetPlayers() do
    setupPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
    weaponStates[player] = nil
end)
