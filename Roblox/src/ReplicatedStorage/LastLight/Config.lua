--!strict
--[[
	THE LAST LIGHT - shared configuration.

	Every number in this file has a twin in the browser prototype:
	  480x270 internal resolution  -> BrowserPrototype/js/engine.js
	  menu timeline                -> BrowserPrototype/js/menu.js  (TL)
	  village numbers              -> BrowserPrototype/js/village.js

	The two engines must stay in step: if a value changes here it changes in the
	prototype too. Keep them identical rather than "close enough", otherwise the
	prototype stops being a valid test of the Roblox build.
]]

local Config = {}

-- The game is authored at 480x270 and scaled up by an integer factor, exactly
-- like the browser canvas. Roblox UI is measured in pixels, so our "virtual
-- pixel" is whatever the current scale says it is; nothing is ever drawn at a
-- fractional virtual pixel.
Config.VW = 480
Config.VH = 270
Config.PIXEL_SNAP = true

-- Palette. Dusk silhouette look: every sourced pack was folded into this ramp by
-- Tools/build_assets.py so several artists' work reads as one world.
Config.Palette = {
	ink = Color3.fromRGB(10, 8, 18),
	forgottenTint = Color3.fromRGB(26, 20, 52),
	rememberedTint = Color3.fromRGB(74, 52, 74),
	parchment = Color3.fromRGB(244, 234, 214),
	parchmentDim = Color3.fromRGB(156, 143, 125),
	amber = Color3.fromRGB(255, 193, 107),
	amberDeep = Color3.fromRGB(220, 140, 70),
	lampGlow = Color3.fromRGB(255, 184, 92),
	panel = Color3.fromRGB(9, 7, 16),
	panelEdge = Color3.fromRGB(59, 51, 80),
	haze = Color3.fromRGB(120, 72, 96),
}

-- Opening lighthouse menu layout (virtual pixels).
Config.Menu = {
	ridgeY = 214,
	lighthouseX = 366,
	lighthouseBaseY = 212,
	lighthouseFrameW = 26,
	lighthouseFrameH = 74,
	childFeetY = 221,
	-- The pair enters from off the left edge and is still running when they fade
	-- out, so both of them have to be inside the frame at the fade. MenuController
	-- derives their run speed from these two points and the timeline, so a retimed
	-- opening cannot send the second child off the right edge again.
	childStartX = -34,
	childEndX = 290,
	-- where the crow crosses, in virtual pixels from the top of the frame
	crowBaseY = 30,
	-- the lamp filament inside the lighthouse sprite: beams and glow leave from here
	lighthouseLampX = 13,
	lighthouseLampY = 13,
}

-- Scene timing, in seconds from the first frame. Mirrors TL in menu.js.
Config.Timeline = {
	calmEnd = 6.0,       -- steady light, children running
	flickerEnd = 8.2,    -- beam stutters and dies
	darkEnd = 10.9,      -- world has gone dark
	-- They never stop and they never walk off the edge: they keep running and thin
	-- out of the world mid-stride, so the disappearance happens to them.
	childFadeFrom = 8.35,
	childFadeTo = 9.25,
	-- the children are heard before they are understood, and the laughing thins
	-- out with them
	giggleFrom = 1.0,
	-- the crow crosses once the light is gone: it glides, beats its wings once and
	-- throws itself forward with a squawk
	crowFrom = 9.0,
	crowFlap = 9.55,
	-- the lamp turns about a vertical axis, so the beam sweeps, goes round the back
	-- of the tower and is gone, then comes back. Phased so a pass rakes over the
	-- children just as they fade, seconds before the light dies.
	beamTurn = 3.7,
	beamPhase = 0.02,
	-- The dark arrives all at once, the way a room does when the switch goes, then
	-- keeps seeping until the scene is properly night.
	darkPlungeEnd = 8.9,
	darkPlungeTo = 0.78,
	titleAt = 10.3,
	menuAt = 11.3,
	interactiveAt = 11.8,
}

-- Hollow Village gameplay numbers. Mirrors the top of village.js.
Config.Village = {
	groundY = 214,
	worldWidth = 1480,
	walkSpeed = 58,
	acceleration = 0.22,   -- approach rate for horizontal velocity
	cameraLead = 0.45,     -- player sits 45% across the screen
	cameraLerp = 0.12,
	interactRadius = 26,
	lampRadius = 24,
	lanternDrainPerSecond = 7.5,
	lanternRechargeHold = 45,  -- per second while holding interact at a lamp
	lanternRechargeTap = 40,   -- per press
	lanternEnergyMax = 100,
	startX = 96,
	bodyHalfWidth = 8,
}

-- Input actions are bound through ContextActionService so the same handlers
-- answer keyboard, gamepad and touch.
Config.Actions = {
	left = "TLL_Left",
	right = "TLL_Right",
	interact = "TLL_Interact",
	lantern = "TLL_Lantern",
	confirm = "TLL_Confirm",
	back = "TLL_Back",
}

return Config
