--!strict
--[[
	AudioController - music and the lantern switch.

	Sounds are Sound objects parented under SoundService. The music is
	rpg_village02_loop.mp3 by Pascal Belisle, which requires attribution - see
	Assets/licenses and the credits screen. Nothing plays until the asset ids in
	AssetIds are filled in, and a missing id fails silently rather than erroring:
	the game must be playable while the uploads are still pending.
]]

local SoundService = game:GetService("SoundService")
local AssetIds = require(game:GetService("ReplicatedStorage").LastLight.AssetIds)

local AudioController = {}
AudioController.__index = AudioController

function AudioController.new()
	local self = setmetatable({}, AudioController)
	self.sounds = {}
	self:load("music", AssetIds.sounds.music, true)
	self:load("lantern", AssetIds.sounds.lantern, false)
	self:load("giggle", AssetIds.sounds.giggle, true)
	self:load("crow", AssetIds.sounds.crow, false)
	return self
end

function AudioController:load(name: string, id: string, looped: boolean)
	if id == nil or id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = looped
	sound.Volume = name == "music" and 0.35 or 0.6
	sound.Parent = SoundService
	self.sounds[name] = sound
end

function AudioController:play(name: string)
	local sound = self.sounds[name]
	if sound then
		sound:Play()
	end
end

-- Volume is set per frame by whoever owns a fade, which is the same thing the
-- browser does to its Audio element, so a fade sounds the same in both builds.
function AudioController:setVolume(name: string, volume: number)
	local sound = self.sounds[name]
	if sound then
		sound.Volume = math.clamp(volume, 0, 1)
	end
end

function AudioController:stop(name: string)
	local sound = self.sounds[name]
	if sound then
		sound:Stop()
	end
end

return AudioController
