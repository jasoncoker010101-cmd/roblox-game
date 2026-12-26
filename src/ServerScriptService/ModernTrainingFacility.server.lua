-- ModernTrainingFacility.server.lua
-- Builds the industrial training facility: shell, structure, walkways, storage,
-- observation room, functional door frames, signage and lighting.
-- Presentation geometry only. Gameplay logic is owned by Bootstrap.server.lua
-- and Interactables.server.lua.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shooter"):WaitForChild("Config"))

local MAP_NAME = "ModernTrainingFacility"

if Workspace:FindFirstChild(MAP_NAME) then
    return
end

local map = Instance.new("Model")
map.Name = MAP_NAME
map.Parent = Workspace

-- Palette ---------------------------------------------------------------------

local CONCRETE = Color3.fromRGB(96, 99, 102)
local CONCRETE_LIGHT = Color3.fromRGB(126, 128, 126)
local CONCRETE_DARK = Color3.fromRGB(52, 58, 64)
local STEEL = Color3.fromRGB(58, 68, 78)
local STEEL_LIGHT = Color3.fromRGB(104, 116, 128)
local TRIM = Color3.fromRGB(28, 34, 41)
local SAFETY = Color3.fromRGB(214, 146, 52)
local GLASS = Color3.fromRGB(122, 164, 180)
local GUIDE = Color3.fromRGB(150, 198, 208)
local WARM = Color3.fromRGB(255, 196, 130)

-- Builders --------------------------------------------------------------------

-- Solid geometry: collides, blocks raycasts and casts shadows.
local function solid(name, size, cframe, material, color, parent)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = size
    object.CFrame = cframe
    object.Anchored = true
    object.Material = material or Enum.Material.Concrete
    object.Color = color or CONCRETE
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.CastShadow = true
    object.CanCollide = true
    object.CanQuery = true
    object.Parent = parent or map
    return object
end

-- Decorative geometry: never blocks movement and never eats raycasts, so
-- dressing cannot trap players or stop bullets in mid air.
local function decor(name, size, cframe, material, color, parent, transparency)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = size
    object.CFrame = cframe
    object.Anchored = true
    object.Material = material or Enum.Material.Metal
    object.Color = color or STEEL
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.CastShadow = false
    object.CanCollide = false
    object.CanQuery = false
    object.Transparency = transparency or 0
    object.Parent = parent or map
    return object
end

local function group(name, parent)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent or map
    return model
end

local function signText(text, width, height, cframe, parent, color, background)
    local board = decor("SignBoard", Vector3.new(width, height, 0.12), cframe, Enum.Material.SmoothPlastic, background or TRIM, parent)
    local surface = Instance.new("SurfaceGui")
    surface.Face = Enum.NormalId.Front
    surface.CanvasSize = Vector2.new(600, math.max(80, math.floor(600 * height / width)))
    surface.LightInfluence = 0.35
    surface.Parent = board

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.TextColor3 = color or Color3.fromRGB(226, 232, 236)
    label.Text = text
    label.Parent = surface

    return board
end

local function stripe(parent, cframe, length, width)
    for index = 0, math.floor(length / 2) - 1 do
        local offset = -length / 2 + index * 2 + 1
        local part = decor(
            "HazardStripe",
            Vector3.new(1, 0.03, width),
            cframe * CFrame.new(offset, 0, 0),
            Enum.Material.SmoothPlastic,
            SAFETY,
            parent
        )
        part.CastShadow = false
    end
end

local function railing(parent, length, cframe, side)
    local railGroup = group("Railing", parent)
    local sign = side or 1

    decor("TopRail", Vector3.new(length, 0.24, 0.24), cframe * CFrame.new(0, 3.4, 0), Enum.Material.Metal, STEEL_LIGHT, railGroup)
    decor("MidRail", Vector3.new(length, 0.12, 0.12), cframe * CFrame.new(0, 1.8, 0), Enum.Material.Metal, STEEL_LIGHT, railGroup)
    decor("KickPlate", Vector3.new(length, 0.5, 0.1), cframe * CFrame.new(0, 0.25, 0), Enum.Material.Metal, TRIM, railGroup)

    for x = -length / 2, length / 2, 10 do
        solid(
            "GuardPost",
            Vector3.new(0.24, 3.4, 0.24),
            cframe * CFrame.new(x, 1.7, 0),
            Enum.Material.Metal,
            STEEL,
            railGroup
        )
    end

    -- Collision is provided by a single invisible slab so players cannot slip
    -- between posts or clip the decorative rails.
    local blocker = solid(
        "RailingBlocker",
        Vector3.new(length, 3.6, 0.4),
        cframe * CFrame.new(0, 1.8, 0),
        Enum.Material.Metal,
        STEEL,
        railGroup
    )
    blocker.Transparency = 1
    blocker.CanQuery = false
    blocker.CastShadow = false

    return railGroup
end

local function stairs(parent, baseFrame, steps, rise, run, width)
    -- Steps ascend along local +Z so a staircase can be dropped in front of a
    -- deck edge and land on it without manual offset maths.
    local stairGroup = group("Stairs", parent)
    for index = 1, steps do
        local step = solid(
            "Step",
            Vector3.new(width, rise, run),
            baseFrame * CFrame.new(0, rise * index - rise / 2, run * index - run / 2),
            Enum.Material.DiamondPlate,
            STEEL,
            stairGroup
        )
        step.Reflectance = 0.02
    end

    return stairGroup
end

-- Shell -----------------------------------------------------------------------

local shell = group("Shell")

solid("Foundation", Vector3.new(300, 4, 236), CFrame.new(0, -2, 0), Enum.Material.Concrete, CONCRETE_DARK, shell)
solid("ArenaFloor", Vector3.new(252, 0.4, 182), CFrame.new(0, 0.2, 0), Enum.Material.Concrete, CONCRETE_LIGHT, shell)

-- Perimeter walls are built in segments so the two entrance openings are real
-- holes in the collision geometry rather than doors sitting against a solid wall.
local WALL_HEIGHT = 30
local DOOR_HALF_WIDTH = 7
local DOOR_HEIGHT = 11

local function wallWithDoor(name, cframe, size, axis)
    local wallGroup = group(name, shell)
    local half = size.X / 2
    local sideWidth = half - DOOR_HALF_WIDTH

    if axis == "x" then
        -- Wall running along X, opening centered on X = 0.
        solid(name .. "Left", Vector3.new(sideWidth, WALL_HEIGHT, size.Z), cframe * CFrame.new(-(DOOR_HALF_WIDTH + sideWidth / 2), 0, 0), Enum.Material.Concrete, CONCRETE, wallGroup)
        solid(name .. "Right", Vector3.new(sideWidth, WALL_HEIGHT, size.Z), cframe * CFrame.new(DOOR_HALF_WIDTH + sideWidth / 2, 0, 0), Enum.Material.Concrete, CONCRETE, wallGroup)
        solid(name .. "Header", Vector3.new(DOOR_HALF_WIDTH * 2, WALL_HEIGHT - DOOR_HEIGHT, size.Z), cframe * CFrame.new(0, DOOR_HEIGHT + (WALL_HEIGHT - DOOR_HEIGHT) / 2 - WALL_HEIGHT / 2, 0), Enum.Material.Concrete, CONCRETE, wallGroup)
    end

    return wallGroup
end

wallWithDoor("SouthWall", CFrame.new(0, WALL_HEIGHT / 2, 92), Vector3.new(260, 0, 3), "x")
wallWithDoor("NorthWall", CFrame.new(0, WALL_HEIGHT / 2, -92), Vector3.new(260, 0, 3), "x")
solid("WestWall", Vector3.new(3, WALL_HEIGHT, 186), CFrame.new(-130, WALL_HEIGHT / 2, 0), Enum.Material.Concrete, CONCRETE, shell)
-- East wall is built in bands around the observation window opening so the
-- room behind it is actually visible from the training floor.
solid("EastWallLower", Vector3.new(3, 8.5, 186), CFrame.new(130, 4.25, 0), Enum.Material.Concrete, CONCRETE, shell)
solid("EastWallUpper", Vector3.new(3, 14, 186), CFrame.new(130, 23, 0), Enum.Material.Concrete, CONCRETE, shell)
solid("EastWallNorth", Vector3.new(3, 7.5, 65), CFrame.new(130, 12.25, -60.5), Enum.Material.Concrete, CONCRETE, shell)
solid("EastWallSouth", Vector3.new(3, 7.5, 65), CFrame.new(130, 12.25, 60.5), Enum.Material.Concrete, CONCRETE, shell)
solid("Ceiling", Vector3.new(272, 2, 202), CFrame.new(0, 31, 0), Enum.Material.Metal, CONCRETE_DARK, shell)

-- Wall base trim and upper band run around the interior to break up the flat
-- concrete and give the eye a consistent horizon.
for _, wall in ipairs({
    { CFrame.new(0, 2.2, 90.2), Vector3.new(256, 0.9, 0.5) },
    { CFrame.new(0, 2.2, -90.2), Vector3.new(256, 0.9, 0.5) },
    { CFrame.new(-128.2, 2.2, 0), Vector3.new(0.5, 0.9, 180) },
    { CFrame.new(128.2, 2.2, 0), Vector3.new(0.5, 0.9, 180) },
    { CFrame.new(0, 24.5, 90.2), Vector3.new(256, 0.7, 0.5) },
    { CFrame.new(0, 24.5, -90.2), Vector3.new(256, 0.7, 0.5) },
}) do
    decor("WallBand", wall[2], wall[1], Enum.Material.Metal, TRIM)
end

-- Skylight strips: glass panels in the ceiling with thin mullions, which gives
-- the hall a believable daylight gradient instead of pure artificial lighting.
local skylights = group("Skylights", shell)
for z = -66, 66, 44 do
    local glassPanel = solid("SkylightGlass", Vector3.new(150, 0.35, 7), CFrame.new(0, 30.6, z), Enum.Material.Glass, GLASS, skylights)
    glassPanel.Transparency = 0.55
    glassPanel.CanQuery = false
    for x = -72, 72, 12 do
        decor("SkylightMullion", Vector3.new(0.35, 0.5, 7), CFrame.new(x, 30.4, z), Enum.Material.Metal, TRIM, skylights)
    end
end

-- Structure -------------------------------------------------------------------

local structure = group("Structure")

for x = -120, 120, 40 do
    decor("RoofBeam", Vector3.new(1.2, 1.2, 184), CFrame.new(x, 29.3, 0), Enum.Material.Metal, STEEL, structure)
end
for z = -80, 80, 40 do
    decor("CrossBeam", Vector3.new(258, 1.1, 1.1), CFrame.new(0, 29.6, z), Enum.Material.Metal, STEEL, structure)
end

-- Cable trays and conduit runs along the ceiling.
for _, z in ipairs({ -52, -18, 18, 52 }) do
    decor("CableTray", Vector3.new(240, 0.18, 2.2), CFrame.new(0, 27.4, z), Enum.Material.DiamondPlate, STEEL, structure)
    for x = -110, 110, 20 do
        decor("TrayBracket", Vector3.new(0.3, 1.2, 2.2), CFrame.new(x, 28.1, z), Enum.Material.Metal, TRIM, structure)
    end
end

for x = -110, 110, 55 do
    for z = -75, 75, 50 do
        local column = group("StructuralColumn", structure)
        solid("Column", Vector3.new(2.2, 27, 2.2), CFrame.new(x, 14.5, z), Enum.Material.Metal, STEEL, column)
        solid("BasePlate", Vector3.new(4, 0.4, 4), CFrame.new(x, 0.55, z), Enum.Material.DiamondPlate, CONCRETE_DARK, column)
        decor("CapPlate", Vector3.new(3.2, 0.5, 3.2), CFrame.new(x, 27.7, z), Enum.Material.Metal, CONCRETE_DARK, column)
        decor("ColumnBand", Vector3.new(2.28, 0.4, 2.28), CFrame.new(x, 2.2, z), Enum.Material.Metal, SAFETY, column)
        decor("ColumnBandLow", Vector3.new(2.28, 0.4, 2.28), CFrame.new(x, 22, z), Enum.Material.Metal, SAFETY, column)
    end
end

-- Service walkways ------------------------------------------------------------

local WALKWAY_Y = 7
local WALKWAY_Z = 70

for _, side in ipairs({ -1, 1 }) do
    local z = side * WALKWAY_Z
    local walkway = group("ServiceWalkway", map)
    solid("WalkwayDeck", Vector3.new(224, 0.9, 12), CFrame.new(0, WALKWAY_Y, z), Enum.Material.DiamondPlate, STEEL, walkway)
    decor("DeckEdge", Vector3.new(224, 0.35, 0.6), CFrame.new(0, WALKWAY_Y + 0.45, z - side * 5.8), Enum.Material.Metal, SAFETY, walkway)

    for x = -100, 100, 25 do
        decor("DeckSupport", Vector3.new(0.6, 0.6, 11), CFrame.new(x, WALKWAY_Y - 0.75, z), Enum.Material.Metal, TRIM, walkway)
        solid("DeckBracket", Vector3.new(0.9, 2.6, 0.9), CFrame.new(x, WALKWAY_Y - 1.9, z), Enum.Material.Metal, STEEL, walkway)
    end

    -- Railings on both long edges: the hall side is where players fall, the
    -- wall side keeps the silhouette consistent. The hall-side railing is split
    -- so the stair heads stay walkable.
    railing(walkway, 224, CFrame.new(0, WALKWAY_Y, z + side * 5.6), side)
    railing(walkway, 15, CFrame.new(-104.5, WALKWAY_Y, z - side * 5.6), side)
    railing(walkway, 174, CFrame.new(0, WALKWAY_Y, z - side * 5.6), side)
    railing(walkway, 15, CFrame.new(104.5, WALKWAY_Y, z - side * 5.6), side)

    -- Access stairs at both ends of each walkway. Each flight is 11.2 studs
    -- long and starts 11.2 studs off the deck edge so the top step meets it.
    for _, x in ipairs({ -92, 92 }) do
        local rotation = if side > 0 then 0 else math.rad(180)
        local stairBase = CFrame.new(x, 0.4, side * (WALKWAY_Z - 6 - 11.2)) * CFrame.Angles(0, rotation, 0)
        stairs(walkway, stairBase, 14, 0.5, 0.8, 6)
    end
end

-- Observation room (behind the east wall, seen through the window band) --------

local observation = group("ObservationRoom", map)
solid("ObservationFloor", Vector3.new(16, 1, 70), CFrame.new(139.5, 7, 0), Enum.Material.Concrete, CONCRETE_DARK, observation)
solid("ObservationCeiling", Vector3.new(16, 1, 70), CFrame.new(139.5, 16.5, 0), Enum.Material.Metal, TRIM, observation)
solid("ObservationBackWall", Vector3.new(1, 10, 70), CFrame.new(147, 12, 0), Enum.Material.Concrete, CONCRETE_DARK, observation)
solid("ObservationSideWallNorth", Vector3.new(16, 10, 1), CFrame.new(139.5, 12, -35), Enum.Material.Concrete, CONCRETE_DARK, observation)
solid("ObservationSideWallSouth", Vector3.new(16, 10, 1), CFrame.new(139.5, 12, 35), Enum.Material.Concrete, CONCRETE_DARK, observation)

for _, z in ipairs({ -30, 30 }) do
    decor("ObservationSupport", Vector3.new(1.2, 7, 1.2), CFrame.new(139, 3.5, z), Enum.Material.Metal, STEEL, observation)
end

-- Glazing sits inside the wall opening, with mullions on the hall side.
local observationGlass = solid("ObservationGlass", Vector3.new(0.4, 7, 56), CFrame.new(130, 12.25, 0), Enum.Material.Glass, GLASS, observation)
observationGlass.Transparency = 0.5
observationGlass.CanQuery = false
for z = -24, 24, 8 do
    decor("WindowMullion", Vector3.new(0.5, 7.2, 0.5), CFrame.new(129.2, 12.25, z), Enum.Material.Metal, TRIM, observation)
end
solid("WindowSill", Vector3.new(3.6, 0.8, 60), CFrame.new(128.2, 8.4, 0), Enum.Material.Metal, STEEL, observation)
decor("WindowHeader", Vector3.new(3.4, 0.7, 60), CFrame.new(128.3, 16.3, 0), Enum.Material.Metal, STEEL, observation)

-- Console desks and monitor banks inside the observation room, facing the glass.
for index, z in ipairs({ -24, -8, 8, 24 }) do
    local desk = group("ConsoleDesk", observation)
    solid("DeskTop", Vector3.new(4, 0.4, 10), CFrame.new(142, 8.6, z), Enum.Material.Metal, STEEL, desk)
    decor("DeskFront", Vector3.new(0.3, 2.2, 10), CFrame.new(143.8, 7.5, z), Enum.Material.Metal, TRIM, desk)
    for monitor = -1, 1, 2 do
        local screen = decor(
            "Monitor",
            Vector3.new(0.2, 1.6, 2.6),
            CFrame.new(141.2, 9.9, z + monitor * 2.6),
            Enum.Material.Neon,
            Color3.fromRGB(70, 130, 150),
            desk
        )
        screen.Transparency = 0.35
    end
    if index % 2 == 0 then
        local deskLight = Instance.new("PointLight")
        deskLight.Brightness = 1.1
        deskLight.Range = 16
        deskLight.Color = Color3.fromRGB(150, 200, 220)
        deskLight.Parent = decor("DeskLamp", Vector3.new(0.6, 0.6, 0.6), CFrame.new(142, 11, z), Enum.Material.Neon, Color3.fromRGB(170, 220, 240), desk)
    end
end

-- Storage room (west end) with a partition wall and a security door ------------

local storage = group("StorageRoom", map)
solid("PartitionNorth", Vector3.new(1.4, 26, 55), CFrame.new(-96, 13, -62), Enum.Material.Concrete, CONCRETE, storage)
solid("PartitionSouth", Vector3.new(1.4, 26, 55), CFrame.new(-96, 13, 62), Enum.Material.Concrete, CONCRETE, storage)
solid("PartitionHeader", Vector3.new(1.4, 15, 14), CFrame.new(-96, 18.5, 0), Enum.Material.Concrete, CONCRETE, storage)

for _, z in ipairs({ -40, -20, 4, 26 }) do
    local rack = group("StorageRack", storage)
    for _, x in ipairs({ -122, -114, -106 }) do
        solid("RackUpright", Vector3.new(0.4, 12, 0.4), CFrame.new(x, 6.4, z - 3), Enum.Material.Metal, STEEL, rack)
        solid("RackUprightBack", Vector3.new(0.4, 12, 0.4), CFrame.new(x, 6.4, z + 3), Enum.Material.Metal, STEEL, rack)
    end
    for _, y in ipairs({ 1.2, 4.4, 7.6, 10.4 }) do
        solid("RackShelf", Vector3.new(18, 0.28, 6.4), CFrame.new(-114, y, z), Enum.Material.DiamondPlate, STEEL, rack)
        for index = -2, 2 do
            if (y + index) % 2 == 0 then
                decor(
                    "ShelfCrate",
                    Vector3.new(2.6, 2.2, 2.6),
                    CFrame.new(-114 + index * 3.4, y + 1.25, z + 0.6) * CFrame.Angles(0, math.rad(index * 9), 0),
                    Enum.Material.WoodPlanks,
                    Color3.fromRGB(120, 96, 68),
                    rack
                )
            end
        end
    end
end

-- Doors -----------------------------------------------------------------------

local doors = group("Doors", map)

local function slidingDoor(name, doorId, center, width, height, label, facing)
    local doorModel = group(name, doors)
    doorModel:SetAttribute("DoorId", doorId)

    local frame = group("Frame", doorModel)
    solid("FrameTop", Vector3.new(width + 2, 1, 2.4), center * CFrame.new(0, height / 2 + 0.5, 0), Enum.Material.Metal, STEEL, frame)
    solid("FrameLeft", Vector3.new(1, height + 1, 2.4), center * CFrame.new(-width / 2 - 0.5, 0, 0), Enum.Material.Metal, STEEL, frame)
    solid("FrameRight", Vector3.new(1, height + 1, 2.4), center * CFrame.new(width / 2 + 0.5, 0, 0), Enum.Material.Metal, STEEL, frame)
    decor("FrameTrim", Vector3.new(width + 2.4, 0.25, 2.6), center * CFrame.new(0, height / 2 + 0.9, 0), Enum.Material.Metal, SAFETY, frame)

    for _, side in ipairs({ -1, 1 }) do
        local panel = solid(
            ("DoorPanel%s"):format(if side < 0 then "Left" else "Right"),
            Vector3.new(width / 2 - 0.1, height - 0.3, 0.6),
            center * CFrame.new(side * (width / 4), 0, 0),
            Enum.Material.Metal,
            Color3.fromRGB(92, 102, 112),
            doorModel
        )
        panel:SetAttribute("DoorPanel", true)
        panel:SetAttribute("SlideSide", side)

        decor("PanelRib", Vector3.new(width / 2 - 0.6, 0.18, 0.72), panel.CFrame * CFrame.new(0, 2, 0), Enum.Material.Metal, TRIM, doorModel)
        decor("PanelRibLow", Vector3.new(width / 2 - 0.6, 0.18, 0.72), panel.CFrame * CFrame.new(0, -2, 0), Enum.Material.Metal, TRIM, doorModel)
        decor("PanelStripe", Vector3.new(width / 2 - 0.7, 0.5, 0.74), panel.CFrame * CFrame.new(0, -height / 2 + 1.2, 0), Enum.Material.Metal, SAFETY, doorModel)
        if side < 0 then
            local prompt = Instance.new("ProximityPrompt")
            prompt.Name = "DoorPrompt"
            prompt.ActionText = "Open"
            prompt.ObjectText = label
            prompt.KeyboardKeyCode = Enum.KeyCode.E
            prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
            prompt.RequiresLineOfSight = false
            prompt.MaxActivationDistance = 12
            prompt.HoldDuration = 0
            prompt.Parent = panel
        end
    end

    if facing then
        signText(label, math.min(width, 10), 1.3, center * CFrame.new(0, height / 2 + 2.2, -3.6), doorModel, Color3.fromRGB(236, 240, 244), Color3.fromRGB(38, 46, 54))
    end

    CollectionService:AddTag(doorModel, "FacilityDoor")
    return doorModel
end

slidingDoor("SouthSecurityDoor", "south_main", CFrame.new(0, 5.5, 92), 14, 11, "SECTOR A  •  EXIT", true)
slidingDoor("NorthSecurityDoor", "north_main", CFrame.new(0, 5.5, -92), 14, 11, "SERVICE ACCESS", true)
slidingDoor("StorageSecurityDoor", "storage", CFrame.new(-96, 5.5, 0) * CFrame.Angles(0, math.rad(90), 0), 14, 11, "STORAGE", false)

-- Exterior vestibules so the entrances read as real airlocks, not portals.
for _, entry in ipairs({
    { z = 96, facing = 1, name = "SouthVestibule" },
    { z = -96, facing = -1, name = "NorthVestibule" },
}) do
    local room = group(entry.name, map)
    solid("VestibuleFloor", Vector3.new(24, 0.4, 16), CFrame.new(0, 0.2, entry.z), Enum.Material.Concrete, CONCRETE_DARK, room)
    solid("VestibuleCeiling", Vector3.new(24, 0.6, 16), CFrame.new(0, 13, entry.z), Enum.Material.Metal, TRIM, room)
    solid("VestibuleEndWall", Vector3.new(24, 14, 1), CFrame.new(0, 7, entry.z + entry.facing * 8), Enum.Material.Concrete, CONCRETE_DARK, room)
    solid("VestibuleSideWallLeft", Vector3.new(1, 14, 16), CFrame.new(-12, 7, entry.z), Enum.Material.Concrete, CONCRETE_DARK, room)
    solid("VestibuleSideWallRight", Vector3.new(1, 14, 16), CFrame.new(12, 7, entry.z), Enum.Material.Concrete, CONCRETE_DARK, room)
    for _, x in ipairs({ -5, 5 }) do
        local lamp = decor("VestibuleLamp", Vector3.new(3, 0.2, 0.6), CFrame.new(x, 12.5, entry.z), Enum.Material.Neon, Color3.fromRGB(255, 232, 198), room)
        local light = Instance.new("SurfaceLight")
        light.Face = Enum.NormalId.Bottom
        light.Brightness = 1.4
        light.Range = 20
        light.Color = Color3.fromRGB(255, 226, 190)
        light.Parent = lamp
    end
end

-- Storage access corridor lighting and cover.
for _, z in ipairs({ -18, 18 }) do
    local crateStack = group("StorageCover", storage)
    solid("Container", Vector3.new(6, 5, 6), CFrame.new(-88, 2.9, z), Enum.Material.CorrodedMetal, Color3.fromRGB(86, 96, 96), crateStack)
    decor("ContainerRib", Vector3.new(6.1, 0.3, 6.1), CFrame.new(-88, 4.4, z), Enum.Material.Metal, TRIM, crateStack)
end

-- Cover and set dressing in the main hall --------------------------------------

local dressing = group("SetDressing", map)

local COVER_LAYOUT = {
    { position = Vector3.new(-34, 0, -26), rotation = 12, size = Vector3.new(8, 5, 8) },
    { position = Vector3.new(34, 0, -26), rotation = -8, size = Vector3.new(8, 5, 8) },
    { position = Vector3.new(-34, 0, 26), rotation = 4, size = Vector3.new(9, 4, 6) },
    { position = Vector3.new(34, 0, 26), rotation = -14, size = Vector3.new(9, 4, 6) },
    { position = Vector3.new(0, 0, -46), rotation = 0, size = Vector3.new(12, 3.5, 5) },
    { position = Vector3.new(0, 0, 46), rotation = 0, size = Vector3.new(12, 3.5, 5) },
    { position = Vector3.new(-72, 0, -20), rotation = 21, size = Vector3.new(7, 6, 7) },
    { position = Vector3.new(74, 0, 18), rotation = -18, size = Vector3.new(7, 6, 7) },
}

for index, cover in ipairs(COVER_LAYOUT) do
    local coverGroup = group("CoverCrate", dressing)
    local base = CFrame.new(cover.position + Vector3.new(0, cover.size.Y / 2 + 0.4, 0))
        * CFrame.Angles(0, math.rad(cover.rotation), 0)

    solid("CrateBody", cover.size, base, Enum.Material.Metal, Color3.fromRGB(78, 88, 92), coverGroup)
    for y = -cover.size.Y / 2 + 1, cover.size.Y / 2 - 0.5, 1.7 do
        decor("CrateRib", Vector3.new(cover.size.X + 0.12, 0.2, cover.size.Z + 0.12), base * CFrame.new(0, y, 0), Enum.Material.DiamondPlate, STEEL, coverGroup)
    end
    for _, side in ipairs({ -1, 1 }) do
        decor(
            "CornerGuard",
            Vector3.new(0.45, cover.size.Y + 0.2, 0.45),
            base * CFrame.new(side * (cover.size.X / 2 - 0.2), 0, cover.size.Z / 2 - 0.2),
            Enum.Material.Metal,
            SAFETY,
            coverGroup
        )
    end
end

-- Barrels near the storage entrance and walls.
for index, position in ipairs({
    Vector3.new(-82, 0, 40), Vector3.new(-76, 0, 44), Vector3.new(-80, 0, 48),
    Vector3.new(88, 0, -52), Vector3.new(92, 0, -46),
    Vector3.new(52, 0, 62), Vector3.new(58, 0, 66),
}) do
    local barrel = solid(
        "Barrel",
        Vector3.new(3.2, 2.4, 2.4),
        CFrame.new(position + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
        Enum.Material.CorrodedMetal,
        Color3.fromRGB(96, 108, 100),
        dressing
    )
    barrel.Shape = Enum.PartType.Cylinder
    decor("BarrelBand", Vector3.new(0.16, 2.42, 2.42), barrel.CFrame * CFrame.new(0.9, 0, 0), Enum.Material.Metal, TRIM, dressing)
    decor("BarrelBandLow", Vector3.new(0.16, 2.42, 2.42), barrel.CFrame * CFrame.new(-0.9, 0, 0), Enum.Material.Metal, TRIM, dressing)
end

-- Pipe runs: horizontal conduits with brackets, plus vertical drops and valves.
for _, z in ipairs({ -88, -58, 58, 88 }) do
    decor("ConduitPipe", Vector3.new(236, 0.8, 0.8), CFrame.new(0, 25.4, z), Enum.Material.CorrodedMetal, Color3.fromRGB(104, 110, 106), dressing)
    decor("ConduitPipeThin", Vector3.new(236, 0.4, 0.4), CFrame.new(0, 24.2, z), Enum.Material.CorrodedMetal, Color3.fromRGB(88, 96, 94), dressing)
    for x = -108, 108, 36 do
        decor("PipeBracket", Vector3.new(0.5, 2.2, 0.5), CFrame.new(x, 25.4, z), Enum.Material.Metal, TRIM, dressing)
    end
end

for _, x in ipairs({ -118, 118 }) do
    decor("PipeDrop", Vector3.new(0.9, 22, 0.9), CFrame.new(x, 14, 84), Enum.Material.CorrodedMetal, Color3.fromRGB(98, 106, 102), dressing)
    for y = 4, 24, 5 do
        decor("PipeFlange", Vector3.new(1.3, 0.35, 1.3), CFrame.new(x, y, 84), Enum.Material.Metal, TRIM, dressing)
    end
    local valve = decor("ValveWheel", Vector3.new(0.3, 2.2, 2.2), CFrame.new(x, 12, 84), Enum.Material.Metal, SAFETY, dressing)
    valve.CFrame = CFrame.new(x, 12, 84) * CFrame.Angles(0, 0, math.rad(90))
end

-- Ventilation ducts with grilles, and the dust that drifts out of them.
for _, x in ipairs({ -60, 0, 60 }) do
    local duct = decor("VentDuct", Vector3.new(6, 2.2, 40), CFrame.new(x, 26.2, -20), Enum.Material.Metal, STEEL_LIGHT, dressing)
    for z = -36, -4, 8 do
        decor("DuctGrille", Vector3.new(4.4, 0.25, 0.5), CFrame.new(x, 25.1, z), Enum.Material.Metal, TRIM, dressing)
    end
    duct.CastShadow = false

    if Config and Config.Vfx and Config.Vfx.DustEnabled then
        local emitter = Instance.new("ParticleEmitter")
        emitter.Name = "DuctDust"
        emitter.Rate = Config.Vfx.DustRate
        emitter.Lifetime = NumberRange.new(9, 15)
        emitter.Speed = NumberRange.new(Config.Vfx.DustSpeed * 0.5, Config.Vfx.DustSpeed * 1.5)
        emitter.SpreadAngle = Vector2.new(14, 14)
        emitter.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.16),
            NumberSequenceKeypoint.new(0.7, 0.3),
            NumberSequenceKeypoint.new(1, 0.05),
        })
        emitter.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.2, 0.88),
            NumberSequenceKeypoint.new(0.8, 0.94),
            NumberSequenceKeypoint.new(1, 1),
        })
        emitter.Color = ColorSequence.new(Color3.fromRGB(206, 216, 224))
        emitter.LightEmission = 0.15
        emitter.Acceleration = Vector3.new(0, -0.12, 0)
        emitter.Drag = 0.6
        emitter.Parent = duct
    end
end

-- Guidance lanes and warning markings -----------------------------------------

local markings = group("FloorMarkings", map)

for _, x in ipairs({ -88, -44, 0, 44, 88 }) do
    decor("LaneGuide", Vector3.new(0.28, 0.04, 150), CFrame.new(x, 0.42, 0), Enum.Material.Neon, Color3.fromRGB(150, 168, 170), markings)
end

for _, z in ipairs({ -78, 78 }) do
    decor("CrossLane", Vector3.new(240, 0.04, 0.28), CFrame.new(0, 0.42, z), Enum.Material.Neon, Color3.fromRGB(150, 168, 170), markings)
end

-- Hazard banding across each doorway threshold.
for _, z in ipairs({ 88, -88, 0 }) do
    stripe(markings, CFrame.new(if z == 0 then -88 else 0, 0.45, z) * CFrame.Angles(0, if z == 0 then math.rad(90) else 0, 0), 14, 1.2)
end

-- Directional arrows painted on the floor, guiding players to the exits.
for _, spot in ipairs({
    { cframe = CFrame.new(0, 0.43, 60) * CFrame.Angles(0, math.rad(180), 0) },
    { cframe = CFrame.new(0, 0.43, -60) },
    { cframe = CFrame.new(-60, 0.43, 0) * CFrame.Angles(0, math.rad(-90), 0) },
}) do
    decor("FloorArrow", Vector3.new(2.4, 0.03, 6), spot.cframe, Enum.Material.Neon, Color3.fromRGB(96, 132, 142), markings)
    decor("FloorArrowHead", Vector3.new(5, 0.03, 3.4), spot.cframe * CFrame.new(0, 0, -3.6) * CFrame.Angles(0, math.rad(45), 0), Enum.Material.Neon, Color3.fromRGB(96, 132, 142), markings)
end

-- Signage ---------------------------------------------------------------------

local signage = group("Signage", map)
signText("SECTOR A  •  TRAINING FLOOR", 46, 6, CFrame.new(0, 26.5, -90.3) * CFrame.Angles(0, math.rad(180), 0), signage, Color3.fromRGB(228, 234, 238), Color3.fromRGB(30, 38, 46))
signText("MAINTENANCE BAYS  01 – 05", 26, 2.6, CFrame.new(-52, 20, 90.3), signage, Color3.fromRGB(214, 220, 226), Color3.fromRGB(40, 48, 56))
signText("AUTHORIZED PERSONNEL ONLY", 24, 2.2, CFrame.new(48, 20, 90.3), signage, Color3.fromRGB(228, 176, 96), Color3.fromRGB(44, 34, 22))
signText("STORAGE", 14, 2.4, CFrame.new(-95.1, 20, 0) * CFrame.Angles(0, math.rad(-90), 0), signage, Color3.fromRGB(224, 230, 234), Color3.fromRGB(36, 44, 52))
signText("OBSERVATION", 18, 2.2, CFrame.new(128.3, 24, 0) * CFrame.Angles(0, math.rad(90), 0), signage, Color3.fromRGB(170, 208, 218), Color3.fromRGB(26, 34, 42))

-- Exit signs above each doorway.
for _, entry in ipairs({ { cframe = CFrame.new(0, 14.4, 90.4) }, { cframe = CFrame.new(0, 14.4, -90.4) * CFrame.Angles(0, math.rad(180), 0) } }) do
    local exitBoard = decor("ExitSign", Vector3.new(7, 1.8, 0.18), entry.cframe, Enum.Material.Neon, Color3.fromRGB(96, 214, 172), signage)
    exitBoard.Transparency = 0.15
    signText("EXIT  ▸", 7, 1.8, entry.cframe * CFrame.new(0, 0, -0.12), signage, Color3.fromRGB(16, 54, 44), Color3.fromRGB(96, 214, 172))
end

-- Lighting fixtures -----------------------------------------------------------

local fixtures = group("CeilingLights", map)
local lightCount = 0

for x = -100, 100, 40 do
    for _, z in ipairs({ -52, 0, 52 }) do
        local fixture = group("CeilingLight", fixtures)
        decor("Housing", Vector3.new(8, 0.5, 2.2), CFrame.new(x, 28.4, z), Enum.Material.Metal, TRIM, fixture)
        decor("Suspension", Vector3.new(0.12, 2.4, 0.12), CFrame.new(x - 3, 29.7, z), Enum.Material.Metal, TRIM, fixture)
        decor("SuspensionRight", Vector3.new(0.12, 2.4, 0.12), CFrame.new(x + 3, 29.7, z), Enum.Material.Metal, TRIM, fixture)

        local lens = decor("Diffuser", Vector3.new(7.2, 0.16, 1.6), CFrame.new(x, 28.1, z), Enum.Material.Neon, Color3.fromRGB(214, 228, 232), fixture)
        lens.CastShadow = false
        lens.Transparency = 0.05

        -- A bounded number of real lights keeps the scene performant while
        -- still reading as a lit industrial hall.
        if lightCount < 14 then
            lightCount += 1
            local light = Instance.new("SurfaceLight")
            light.Face = Enum.NormalId.Bottom
            light.Range = 40
            light.Brightness = 1.5
            light.Angle = 100
            light.Color = Color3.fromRGB(206, 222, 232)
            light.Shadows = false
            light.Parent = lens
        end
    end
end

-- Warm work lights over the storage room and the south vestibule threshold.
for _, position in ipairs({
    Vector3.new(-114, 12.5, -20),
    Vector3.new(-114, 12.5, 22),
    Vector3.new(-96, 12.5, 0),
}) do
    local housing = decor("WorkLight", Vector3.new(1, 0.4, 1), CFrame.new(position), Enum.Material.Metal, TRIM, fixtures)
    local bulb = decor("WorkLightBulb", Vector3.new(0.8, 0.2, 0.8), CFrame.new(position - Vector3.new(0, 0.25, 0)), Enum.Material.Neon, WARM, fixtures)
    local light = Instance.new("PointLight")
    light.Brightness = 1.6
    light.Range = 24
    light.Color = WARM
    light.Shadows = false
    light.Parent = bulb
    housing.CastShadow = false
end

-- Spawn plaza -----------------------------------------------------------------

local spawnArea = group("SpawnArea", map)
decor("SpawnPad", Vector3.new(16, 0.06, 16), CFrame.new(0, 0.45, 78), Enum.Material.DiamondPlate, Color3.fromRGB(64, 78, 84), spawnArea)
decor("SpawnPadInner", Vector3.new(13, 0.04, 13), CFrame.new(0, 0.49, 78), Enum.Material.Neon, Color3.fromRGB(70, 108, 118), spawnArea)
signText("DEPLOYMENT", 6, 1.2, CFrame.new(0, 0.52, 86) * CFrame.Angles(math.rad(90), 0, 0), spawnArea, Color3.fromRGB(196, 220, 226), Color3.fromRGB(44, 62, 68))

local spawn = Instance.new("SpawnLocation")
spawn.Name = "FacilitySpawn"
spawn.Size = Vector3.new(10, 1, 10)
spawn.CFrame = CFrame.new(0, 0.95, 78)
spawn.Anchored = true
spawn.Neutral = true
spawn.Duration = 0
spawn.Material = Enum.Material.Metal
spawn.Color = Color3.fromRGB(75, 120, 130)
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Parent = spawnArea

-- Lighting and atmosphere -----------------------------------------------------

Lighting.ClockTime = 13.5
Lighting.Brightness = 1.8
Lighting.Ambient = Color3.fromRGB(96, 104, 112)
Lighting.OutdoorAmbient = Color3.fromRGB(118, 126, 134)
Lighting.EnvironmentDiffuseScale = 0.35
Lighting.EnvironmentSpecularScale = 0.5
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.35

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Density = 0.16
atmosphere.Offset = 0.05
atmosphere.Color = Color3.fromRGB(190, 205, 215)
atmosphere.Decay = Color3.fromRGB(75, 88, 100)
atmosphere.Glare = 0.06
atmosphere.Haze = 0.55
atmosphere.Parent = Lighting

local colorCorrection = Lighting:FindFirstChild("FacilityColorCorrection") or Instance.new("ColorCorrectionEffect")
colorCorrection.Name = "FacilityColorCorrection"
colorCorrection.Brightness = -0.01
colorCorrection.Contrast = 0.1
colorCorrection.Saturation = -0.1
colorCorrection.TintColor = Color3.fromRGB(220, 230, 238)
colorCorrection.Parent = Lighting

local bloom = Lighting:FindFirstChild("FacilityBloom") or Instance.new("BloomEffect")
bloom.Name = "FacilityBloom"
bloom.Intensity = 0.15
bloom.Size = 16
bloom.Threshold = 1.5
bloom.Parent = Lighting

map:SetAttribute("FacilityVersion", 2)

print("[ModernTrainingFacility] Environment generated.")
