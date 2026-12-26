-- Pure two-bone IK used to keep first-person arms geometrically connected.
-- Plain numbers in, plain numbers out, so the solver is unit testable and the
-- viewmodel can wrap it with Roblox datatypes.

local TwoBone = {}

local EPSILON = 1e-4

local function normalize(x, y, z)
    local length = math.sqrt(x * x + y * y + z * z)
    if length < EPSILON then
        return nil
    end
    return x / length, y / length, z / length
end

-- Returns the elbow position that satisfies both bone lengths and bends toward
-- the pole direction, or nil when the target is degenerate.
function TwoBone.solve(sx, sy, sz, tx, ty, tz, upperLength, lowerLength, px, py, pz)
    upperLength = tonumber(upperLength) or 0
    lowerLength = tonumber(lowerLength) or 0
    if upperLength <= 0 or lowerLength <= 0 then
        return nil
    end

    local dx, dy, dz = tx - sx, ty - sy, tz - sz
    local nx, ny, nz = normalize(dx, dy, dz)
    if not nx then
        return nil
    end

    local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    local maxReach = (upperLength + lowerLength) - EPSILON
    local minReach = math.abs(upperLength - lowerLength) + EPSILON
    local reachable = math.clamp(distance, minReach, maxReach)

    -- Distance from the shoulder to the projection of the elbow on the chain axis.
    local along = (reachable * reachable + upperLength * upperLength - lowerLength * lowerLength)
        / (2 * reachable)
    local heightSquared = math.max(0, upperLength * upperLength - along * along)
    local height = math.sqrt(heightSquared)

    -- Remove the component of the pole vector that lies along the chain so the
    -- elbow bends in a stable plane.
    local poleX, poleY, poleZ = tonumber(px) or 0, tonumber(py) or 0, tonumber(pz) or 0
    local poleDot = poleX * nx + poleY * ny + poleZ * nz
    local ox, oy, oz = poleX - nx * poleDot, poleY - ny * poleDot, poleZ - nz * poleDot
    local onx, ony, onz = normalize(ox, oy, oz)
    if not onx then
        -- Fall back to any stable perpendicular direction.
        local helperX, helperY, helperZ = 0, 1, 0
        if math.abs(ny) > 0.9 then
            helperX, helperY, helperZ = 1, 0, 0
        end
        onx = ny * helperZ - nz * helperY
        ony = nz * helperX - nx * helperZ
        onz = nx * helperY - ny * helperX
        onx, ony, onz = normalize(onx, ony, onz)
        if not onx then
            onx, ony, onz = 0, 0, 1
        end
    end

    local ex = sx + nx * along + onx * height
    local ey = sy + ny * along + ony * height
    local ez = sz + nz * along + onz * height
    return ex, ey, ez
end

return TwoBone
