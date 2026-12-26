-- Frame-rate independent damped spring, used for camera and recoil smoothing.
-- Pure math so it can be unit tested outside Roblox (see tests/run.luau).

local Spring = {}
Spring.__index = Spring

local SUBSTEP = 1 / 120
local MAX_STEP = 0.1

function Spring.new(value)
    return setmetatable({
        value = value or 0,
        velocity = 0,
        target = value or 0,
    }, Spring)
end

-- Advances the spring toward `target`. `stiffness` and `damping` follow the
-- usual mass-spring form; damping near 2 * sqrt(stiffness) is roughly critical.
function Spring.step(self, target, deltaTime, stiffness, damping)
    if type(target) ~= "number" or target ~= target then
        return self.value
    end

    self.target = target

    local remaining = math.clamp(tonumber(deltaTime) or 0, 0, MAX_STEP)
    local k = tonumber(stiffness) or 120
    local c = tonumber(damping) or 20

    while remaining > 0 do
        local step = math.min(SUBSTEP, remaining)
        remaining -= step

        local force = (target - self.value) * k - self.velocity * c
        self.velocity += force * step
        self.value += self.velocity * step
    end

    if self.value ~= self.value then
        -- Never let a bad input poison the camera transform.
        self.value = target
        self.velocity = 0
    end

    return self.value
end

function Spring.snap(self, value)
    self.value = value
    self.target = value
    self.velocity = 0
    return self.value
end

return Spring
