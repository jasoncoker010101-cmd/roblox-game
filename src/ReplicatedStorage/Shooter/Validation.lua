-- Pure input validation helpers used by server-authoritative gameplay.
-- Values arrive from the network, so every number is checked for NaN/infinity
-- and for a sane magnitude before it is used in a raycast.

local Validation = {}

local DEFAULT_LIMIT = 100000

function Validation.isFiniteNumber(value)
    return type(value) == "number"
        and value == value
        and value ~= math.huge
        and value ~= -math.huge
end

function Validation.isFiniteVectorComponents(x, y, z, limit)
    local cap = if Validation.isFiniteNumber(limit) then math.abs(limit) else DEFAULT_LIMIT
    return Validation.isFiniteNumber(x)
        and Validation.isFiniteNumber(y)
        and Validation.isFiniteNumber(z)
        and math.abs(x) <= cap
        and math.abs(y) <= cap
        and math.abs(z) <= cap
end

function Validation.length(x, y, z)
    if not Validation.isFiniteVectorComponents(x, y, z) then
        return nil
    end
    return math.sqrt(x * x + y * y + z * z)
end

-- Fire directions must be (near) unit length; anything else is a malformed
-- client request rather than a rounding difference.
function Validation.isNearUnitVector(x, y, z, tolerance)
    local length = Validation.length(x, y, z)
    if not length then
        return false
    end
    local slack = if Validation.isFiniteNumber(tolerance) then math.abs(tolerance) else 0.1
    return math.abs(length - 1) <= slack
end

return Validation
