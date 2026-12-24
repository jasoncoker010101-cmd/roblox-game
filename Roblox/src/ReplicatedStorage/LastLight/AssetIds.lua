--!strict
--[[
	THE LAST LIGHT - Roblox asset ids.

	Roblox image ids cannot be created from outside Studio/Studio's API; every PNG
	in Assets/sprites must be uploaded to the group or account that owns the
	experience, then its id pasted into this table. The frame sizes below come
	from Assets/manifest.json and must match the PNG that was uploaded - a wrong
	frame size is the usual cause of a "sliced" sprite.

	Until an id is filled in, the sprite loader returns nil and the caller draws
	nothing. That is deliberate: a missing upload must look like a missing piece,
	never like a broken placeholder that could be mistaken for finished art.
]]

local AssetIds = {}

-- Filled in after upload. Example: rbxassetid://1234567890
AssetIds.images = {
	["env:sky"] = "",
	["env:city"] = "",
	["env:cityFar"] = "",
	["env:cityTile"] = "",
	["env:drawing-remembered"] = "",
	["env:drawing-forgotten"] = "",
	["env:ground"] = "",
	["env:grass"] = "",
	["env:tree"] = "",
	["env:house-a"] = "",
	["env:house-b"] = "",
	["env:house-c"] = "",
	["env:barrel"] = "",
	["env:crate"] = "",
	["env:well"] = "",
	["env:wagon"] = "",
	["env:sign"] = "",
	["env:street-lamp"] = "",
	-- the aged colourway of the same pictures: the world once the light has left it
	["env:skyForgotten"] = "",
	["env:cityFarForgotten"] = "",
	["env:grassForgotten"] = "",
	-- the baked pool of light both engines drop where the beam lands on the ground
	["env:glow"] = "",
	["lighthouse"] = "",
	["playerIdle"] = "",
	["playerWalk"] = "",
	["playerIdleLeft"] = "",
	["playerWalkLeft"] = "",
	["childWalk"] = "",
	["childWalkDusk"] = "",
	["childWalkLit"] = "",
	["crowFly"] = "",
}

-- Frame data, copied from Assets/manifest.json.
AssetIds.sheets = {
	playerIdle = { image = "playerIdle", frameWidth = 39, frameHeight = 52, frames = 4, fps = 6, loop = true },
	playerWalk = { image = "playerWalk", frameWidth = 39, frameHeight = 52, frames = 6, fps = 11, loop = true },
	playerIdleLeft = { image = "playerIdleLeft", frameWidth = 39, frameHeight = 52, frames = 4, fps = 6, loop = true },
	playerWalkLeft = { image = "playerWalkLeft", frameWidth = 39, frameHeight = 52, frames = 6, fps = 11, loop = true },
	childWalk = { image = "childWalk", frameWidth = 22, frameHeight = 26, frames = 6, fps = 10, loop = true },
	childWalkDusk = { image = "childWalkDusk", frameWidth = 22, frameHeight = 26, frames = 6, fps = 10, loop = true },
	-- the same frames graded as if standing in the beam; crossfaded over the dusk sheet
	childWalkLit = { image = "childWalkLit", frameWidth = 22, frameHeight = 26, frames = 6, fps = 10, loop = true },
	lighthouse = { image = "lighthouse", frameWidth = 26, frameHeight = 74, frames = 1, fps = 1, loop = false },
	-- 0 glide, 1 wing up, 2 wing down (beak closed); 3-5 the same beat with the
	-- beak open for the squawk
	crowFly = { image = "crowFly", frameWidth = 40, frameHeight = 24, frames = 6, fps = 12, loop = false },
}

-- Sound assets. rpg_village02_loop.mp3 is by Pascal Belisle and needs
-- attribution in the experience description - see Assets/licenses.
AssetIds.sounds = {
	music = "",
	lantern = "",
	-- children laughing, looped and faded out with them (tuhinpaul, CC0)
	giggle = "",
	-- the crow's squawk as it beats its wings (zeroisnotnull, CC0)
	crow = "",
}

return AssetIds
