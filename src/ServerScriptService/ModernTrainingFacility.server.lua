-- ModernTrainingFacility.server.lua
-- Builds a grounded industrial arena environment for the Roblox prototype.
-- This is presentation geometry only; it does not change weapon or damage logic.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

if Workspace:FindFirstChild("ModernTrainingFacility") then
    return
end

local map = Instance.new("Model")
map.Name = "ModernTrainingFacility"
map.Parent = Workspace

local function part(name, size, cframe, material, color, parent, transparency)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = size
    object.CFrame = cframe
    object.Anchored = true
    object.Material = material or Enum.Material.Concrete
    object.Color = color or Color3.fromRGB(90, 96, 102)
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.CastShadow = true
    object.CanCollide = true
    object.Transparency = transparency or 0
    object.Parent = parent or map
    return object
end

local function model(name)
    local group = Instance.new("Model")
    group.Name = name
    group.Parent = map
    return group
end

local concrete = Color3.fromRGB(82, 88, 94)
local darkConcrete = Color3.fromRGB(48, 55, 62)
local steel = Color3.fromRGB(48, 58, 67)
local trim = Color3.fromRGB(22, 29, 36)
local safety = Color3.fromRGB(218, 153, 55)
local glass = Color3.fromRGB(111, 155, 170)

-- Main shell.
part("Foundation", Vector3.new(260, 2, 190), CFrame.new(0, -1, 0), Enum.Material.Concrete, darkConcrete)
part("ArenaFloor", Vector3.new(248, 0.35, 178), CFrame.new(0, 0.05, 0), Enum.Material.Concrete, Color3.fromRGB(116, 119, 119))
part("NorthWall", Vector3.new(260, 30, 3), CFrame.new(0, 15, -94), Enum.Material.Concrete, concrete)
part("SouthWall", Vector3.new(260, 30, 3), CFrame.new(0, 15, 94), Enum.Material.Concrete, concrete)
part("WestWall", Vector3.new(3, 30, 190), CFrame.new(-129, 15, 0), Enum.Material.Concrete, concrete)
part("EastWall", Vector3.new(3, 30, 190), CFrame.new(129, 15, 0), Enum.Material.Concrete, concrete)
part("Ceiling", Vector3.new(260, 2, 190), CFrame.new(0, 31, 0), Enum.Material.Metal, darkConcrete)

-- Structural beams and wall trim.
for x = -120, 120, 40 do
    part("RoofBeam", Vector3.new(1.4, 1.4, 184), CFrame.new(x, 29.4, 0), Enum.Material.Metal, steel)
    part("FloorExpansionJoint", Vector3.new(0.16, 0.025, 176), CFrame.new(x, 0.24, 0), Enum.Material.Metal, darkConcrete)
end
for z = -80, 80, 40 do
    part("CrossBeam", Vector3.new(256, 1.2, 1.2), CFrame.new(0, 29.2, z), Enum.Material.Metal, steel)
end

-- Repeated industrial columns with visible base plates.
for x = -110, 110, 55 do
    for z = -75, 75, 50 do
        local column = model("StructuralColumn")
        part("Column", Vector3.new(2.4, 27, 2.4), CFrame.new(x, 14, z), Enum.Material.Metal, steel, column)
        part("BasePlate", Vector3.new(4.2, 0.45, 4.2), CFrame.new(x, 0.48, z), Enum.Material.DiamondPlate, darkConcrete, column)
        part("CapPlate", Vector3.new(3.4, 0.5, 3.4), CFrame.new(x, 27.5, z), Enum.Material.Metal, darkConcrete, column)
        part("ColumnBand", Vector3.new(2.48, 0.35, 2.48), CFrame.new(x, 2.1, z), Enum.Material.Metal, safety, column)
    end
end

-- Raised service walkways along the long sides.
for _, side in ipairs({-1, 1}) do
    local z = side * 70
    local walkway = model("ServiceWalkway")
    part("WalkwayDeck", Vector3.new(220, 1.2, 12), CFrame.new(0, 7, z), Enum.Material.DiamondPlate, steel, walkway)
    part("WalkwayFrontLip", Vector3.new(220, 1.2, 0.5), CFrame.new(0, 7.8, z - side * 6), Enum.Material.Metal, safety, walkway)
    for x = -105, 105, 15 do
        part("GuardPost", Vector3.new(0.45, 4, 0.45), CFrame.new(x, 9.5, z - side * 5.7), Enum.Material.Metal, darkConcrete, walkway)
    end
    part("GuardRail", Vector3.new(220, 0.35, 0.35), CFrame.new(0, 11.4, z - side * 5.7), Enum.Material.Metal, steel, walkway)
end

-- Glass observation panels set into the end walls.
for x = -85, 85, 34 do
    part("ObservationGlass", Vector3.new(20, 7, 0.35), CFrame.new(x, 20, -92.35), Enum.Material.Glass, glass, map, 0.48)
    part("WindowSill", Vector3.new(21, 0.45, 1), CFrame.new(x, 16.3, -92), Enum.Material.Metal, steel)
    part("WindowHeader", Vector3.new(21, 0.45, 1), CFrame.new(x, 23.7, -92), Enum.Material.Metal, steel)
end

-- Large industrial doors and loading-bay details.
for _, x in ipairs({-88, 88}) do
    local bay = model("LoadingBay")
    part("BayFrame", Vector3.new(24, 17, 1.2), CFrame.new(x, 8.5, 92.1), Enum.Material.Metal, trim, bay)
    part("BayDoor", Vector3.new(21, 14, 0.5), CFrame.new(x, 8, 91.3), Enum.Material.Metal, Color3.fromRGB(91, 101, 108), bay)
    for y = 2, 14, 2 do
        part("DoorRib", Vector3.new(20.5, 0.18, 0.18), CFrame.new(x, y, 91), Enum.Material.Metal, steel, bay)
    end
    part("DoorWarningStripe", Vector3.new(21, 0.35, 0.7), CFrame.new(x, 0.8, 91), Enum.Material.Metal, safety, bay)
end

-- Non-interactive industrial set dressing.
for _, position in ipairs({
    Vector3.new(-82, 0, -35), Vector3.new(-45, 0, 42),
    Vector3.new(38, 0, -40), Vector3.new(82, 0, 34),
    Vector3.new(-8, 0, 63), Vector3.new(12, 0, -65),
}) do
    local crate = model("IndustrialStorageCrate")
    part("CrateBody", Vector3.new(9, 7, 8), CFrame.new(position + Vector3.new(0, 3.5, 0)), Enum.Material.Metal, Color3.fromRGB(73, 83, 88), crate)
    for y = 1, 6, 2 do
        part("CrateRib", Vector3.new(9.1, 0.22, 8.1), CFrame.new(position + Vector3.new(0, y, 0)), Enum.Material.DiamondPlate, steel, crate)
    end
    for x = -3, 3, 6 do
        part("CornerGuard", Vector3.new(0.5, 7.2, 0.5), CFrame.new(position + Vector3.new(x, 3.6, 0)), Enum.Material.Metal, safety, crate)
    end
end

-- Wall-mounted light fixtures with restrained pools of light.
for x = -110, 110, 22 do
    for z = -65, 65, 65 do
        local fixture = model("CeilingLight")
        part("Housing", Vector3.new(8, 0.5, 2), CFrame.new(x, 28.2, z), Enum.Material.Metal, trim, fixture)
        local lens = part("Diffuser", Vector3.new(7.3, 0.12, 1.5), CFrame.new(x, 27.88, z), Enum.Material.Neon, Color3.fromRGB(206, 222, 225), fixture)
        lens.CastShadow = false
        local light = Instance.new("SurfaceLight")
        light.Face = Enum.NormalId.Bottom
        light.Range = 34
        light.Brightness = 1.25
        light.Angle = 105
        light.Color = Color3.fromRGB(205, 222, 230)
        light.Parent = lens
    end
end

-- Floor markings: broad lane guides and numbered bay plates.
for _, x in ipairs({-90, -45, 0, 45, 90}) do
    part("LaneGuide", Vector3.new(0.28, 0.035, 150), CFrame.new(x, 0.245, 0), Enum.Material.Neon, Color3.fromRGB(175, 181, 178))
end
for index, x in ipairs({-90, -45, 0, 45, 90}) do
    local sign = part("BayMarker", Vector3.new(10, 0.08, 4), CFrame.new(x, 0.27, -78), Enum.Material.Metal, trim)
    local surface = Instance.new("SurfaceGui")
    surface.Face = Enum.NormalId.Top
    surface.CanvasSize = Vector2.new(400, 160)
    surface.Parent = sign
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = string.format("BAY %02d", index)
    label.TextColor3 = Color3.fromRGB(225, 230, 232)
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = surface
end

-- Spawn point near the facility entrance.
local spawn = Instance.new("SpawnLocation")
spawn.Name = "FacilitySpawn"
spawn.Size = Vector3.new(8, 1, 8)
spawn.CFrame = CFrame.new(0, 0.9, 78)
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Material = Enum.Material.Metal
spawn.Color = Color3.fromRGB(75, 120, 130)
spawn.Parent = map

-- A clean, cool industrial lighting setup.
Lighting.ClockTime = 14
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(105, 113, 122)
Lighting.OutdoorAmbient = Color3.fromRGB(125, 133, 140)
Lighting.EnvironmentDiffuseScale = 0.35
Lighting.EnvironmentSpecularScale = 0.55

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Density = 0.18
atmosphere.Offset = 0.05
atmosphere.Color = Color3.fromRGB(190, 205, 215)
atmosphere.Decay = Color3.fromRGB(75, 88, 100)
atmosphere.Glare = 0.08
atmosphere.Haze = 0.6
atmosphere.Parent = Lighting

local colorCorrection = Lighting:FindFirstChild("FacilityColorCorrection") or Instance.new("ColorCorrectionEffect")
colorCorrection.Name = "FacilityColorCorrection"
colorCorrection.Brightness = -0.015
colorCorrection.Contrast = 0.12
colorCorrection.Saturation = -0.12
colorCorrection.TintColor = Color3.fromRGB(220, 230, 238)
colorCorrection.Parent = Lighting

local bloom = Lighting:FindFirstChild("FacilityBloom") or Instance.new("BloomEffect")
bloom.Name = "FacilityBloom"
bloom.Intensity = 0.18
bloom.Size = 18
bloom.Threshold = 1.4
bloom.Parent = Lighting

print("[ModernTrainingFacility] Environment generated.")
