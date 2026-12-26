-- Server-authoritative gameplay bootstrap.
-- Owns ammunition, reload timing, raycast hit validation, injury state and
-- replicated shot effects. The client only ever sends intent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shooter = ReplicatedStorage:WaitForChild("Shooter")
local Config = require(Shooter:WaitForChild("Config"))
local HitZones = require(Shooter:WaitForChild("HitZones"))
local Validation = require(Shooter:WaitForChild("Validation"))

-- Remotes ---------------------------------------------------------------------

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "Remotes"
    remotes.Parent = ReplicatedStorage
end

local function ensureRemote(name)
    local remote = remotes:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = remotes
    end
    return remote
end

local shootRemote = ensureRemote(Config.Remotes.Shoot)
local treatRemote = ensureRemote(Config.Remotes.Treat)
local reloadRemote = ensureRemote(Config.Remotes.Reload)
local weaponStateRemote = ensureRemote(Config.Remotes.WeaponState)
local shotFxRemote = ensureRemote(Config.Remotes.ShotFX)
local hitFeedbackRemote = ensureRemote(Config.Remotes.HitFeedback)

-- Weapon state ----------------------------------------------------------------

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

-- Injury ----------------------------------------------------------------------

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
        -- Attributes replicate to every client, so no status remote is needed.
        character:SetAttribute("ArmImpaired", true)
    elseif zone.Kind == "Leg" then
        character:SetAttribute("LegImpaired", true)
        -- Movement speed is owned by the client controller, which reads this
        -- attribute. Setting Humanoid.WalkSpeed here as well would be
        -- overwritten every frame and cause a visible speed fight.
    elseif zone.Kind == "Critical" then
        if character:GetAttribute("Critical") then
            return
        end

        character:SetAttribute("Critical", true)
        character:SetAttribute("BleedoutAt", workspace:GetServerTimeNow() + zone.BleedoutSeconds)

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

-- Reserve ammunition ----------------------------------------------------------

local function refillWeapon(player)
    local state = weaponStates[player]
    if not state then
        return
    end

    state.Magazine = Config.Weapon.MagazineSize
    state.Reserve = Config.Weapon.ReserveAmmo
    state.Reloading = false
    state.ReloadToken += 1
    state.LastShotAt = 0
end

-- Firing ----------------------------------------------------------------------

shootRemote.OnServerEvent:Connect(function(player, origin, direction)
    if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
        return
    end

    local ox, oy, oz = origin.X, origin.Y, origin.Z
    local dx, dy, dz = direction.X, direction.Y, direction.Z
    if not Validation.isFiniteVectorComponents(ox, oy, oz) then
        return
    end
    if not Validation.isNearUnitVector(dx, dy, dz) then
        return
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root then
        return
    end

    -- Reject shots that do not plausibly originate from the player's position.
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
    if not targetHumanoid or targetModel == character or targetHumanoid.Health <= 0 then
        return
    end

    local zoneName = HitZones.resolve(result.Instance.Name, result.Instance:GetAttribute("HitZone"))
    local zone = Config.HitZones[zoneName] or Config.HitZones.Default
    setInjury(targetModel, zone)

    -- Abstract, non-graphic hit confirmation for the shooter only.
    hitFeedbackRemote:FireClient(player, zoneName, zone.Kind)
end)

-- Reloading -------------------------------------------------------------------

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

-- Self-stabilization ----------------------------------------------------------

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
end)

-- Lifecycle -------------------------------------------------------------------

local function setupCharacter(player, character)
    refillWeapon(player)

    character:SetAttribute("ArmImpaired", false)
    character:SetAttribute("LegImpaired", false)
    character:SetAttribute("Critical", false)
    character:SetAttribute("BleedoutAt", nil)

    -- Walk speed is owned end to end by the client movement controller, which
    -- solves it from movement state every frame in both the lobby and the
    -- facility. The server deliberately does not write Humanoid.WalkSpeed here:
    -- two writers on the same property would fight each other.

    task.defer(function()
        if player.Parent and player.Character == character then
            sendWeaponState(player)
        end
    end)
end

local function setupPlayer(player)
    weaponStates[player] = newWeaponState()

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
