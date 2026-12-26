-- Pure hit-zone resolution shared by the server hit validation path.
-- Hit zones are abstract gameplay tags used for feedback, not anatomical
-- simulation.

local HitZones = {}

local CORE_NAMES = {
    HumanoidRootPart = true,
    UpperTorso = true,
    LowerTorso = true,
    Torso = true,
}

local UPPER_ARM_NAMES = {
    RightHand = true,
    LeftHand = true,
}

-- Chooses a hit zone for a character part. An explicit "HitZone" attribute
-- always wins; otherwise the part name is classified.
function HitZones.resolve(partName, attributeValue)
    if type(attributeValue) == "string" and attributeValue ~= "" then
        return attributeValue
    end

    if type(partName) ~= "string" then
        return "Default"
    end

    if partName == "Head" then
        return "Head"
    end

    if CORE_NAMES[partName] then
        return "Core"
    end

    if UPPER_ARM_NAMES[partName] then
        return partName:find("Left") and "LeftArm" or "RightArm"
    end

    if partName:find("Arm") or partName:find("Hand") then
        return partName:find("Left") and "LeftArm" or "RightArm"
    end

    if partName:find("Leg") or partName:find("Foot") then
        return partName:find("Left") and "LeftLeg" or "RightLeg"
    end

    return "Default"
end

return HitZones
