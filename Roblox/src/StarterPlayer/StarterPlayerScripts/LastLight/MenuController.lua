--!strict
--[[
	MenuController - the opening lighthouse scene.

	This is the Roblox side of BrowserPrototype/js/menu.js. The same eleven beats
	run on the same clock (Config.Timeline), with the same artwork, the same
	child walk cycle and the same composition:

	  1  landscape, empty and calm
	  2  the lighthouse stands beyond the ridge
	  3  its light sweeps across the scene
	  4  two children run through the grass
	  5  the scene holds
	  6  the beam stutters
	  7  the light goes out
	  8  the world darkens
	  9  the children are gone
	  10 the title arrives
	  11 the menu becomes available

	One deliberate rendering difference: the browser darkens the scene with a
	multiply pass, which Roblox UI cannot do. Here the same darkness is a plain
	overlay tuned to land on the same value, so the menu reads the same brightness
	in both engines. See docs/ROBLOX_PORT_NOTES.md.

	The menu is part of the world - no panel, no card, no buttons floating over a
	background. Selection is a pool of lantern light on the scene itself.
]]

local Config = require(game:GetService("ReplicatedStorage").LastLight.Config)
local AssetIds = require(game:GetService("ReplicatedStorage").LastLight.AssetIds)
local Stage = require(script.Parent.Stage)
local SpriteAnimator = require(script.Parent.SpriteAnimator)

local P = Config.Palette
local TL = Config.Timeline
local M = Config.Menu

local MENU_ITEMS = {
	{ id = "begin", label = "BEGIN JOURNEY" },
	{ id = "continue", label = "CONTINUE", disabled = true, note = "NO SAVE" },
	{ id = "settings", label = "SETTINGS" },
	{ id = "credits", label = "CREDITS" },
}

-- Ring the run speed off the stopping point rather than hard-coding it: the pair
-- then lands where the shot is composed however the timeline is retimed. The ease-out
-- covers half the slow-down window, so the distance is speed * (from + half window).
local CHILD_RUN_SPEED = (M.childStopX - M.childStartX) / (TL.childSlowFrom + (TL.childStopAt - TL.childSlowFrom) * 0.5)

local MenuController = {}
MenuController.__index = MenuController

local function smoothstep(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function approach(current: number, target: number, rate: number, dt: number): number
	return current + (target - current) * math.min(1, rate * dt * 60)
end

function MenuController.new(input, audio, onBeginJourney: () -> ())
	local self = setmetatable({}, MenuController)
	self.input = input
	self.audio = audio
	self.onBeginJourney = onBeginJourney
	self.t = 0
	self.state = "menu" -- menu | settings | credits
	self.selected = 1
	self.childX = M.childStartX
	self.reducedMotion = false
	self.settings = { music = true, shake = true }
	self.settingIndex = 1
	self.creditsScroll = 0
	self.noteTime = 0
	self.stage = Stage.new("TLL_Menu")
	self:buildScene()
	return self
end

-- ---------------------------------------------------------------- scene build
function MenuController:buildScene()
	local stage = self.stage
	local id = AssetIds.images

	-- sky: a wide tile scrolled by shifting the ImageLabel, which is how the
	-- browser tiles the same PNG horizontally
	if id["env:sky"] ~= "" then
		self.sky = stage:image(id["env:sky"], 0, 0, Config.VW, Config.VH, 1)
		self.sky.SliceCenter = Rect.new(0, 0, Config.VW, Config.VH)
		self.sky.ScaleType = Enum.ScaleType.Tile
		self.sky.TileSize = UDim2.fromOffset(stage:s(Config.VW), stage:s(Config.VH))
	end
	if id["env:cityFar"] ~= "" then
		-- a single baked layer, hazed at the top and dissolved on its right edge,
		-- so it never tiles a visible repeat across the sky
		self.city = stage:image(id["env:cityFar"], 0, 0, 340, 270, 2)
	end

	-- the lighthouse, standing on the ridge
	self.lighthouse = stage:image(
		id["lighthouse"],
		M.lighthouseX,
		M.lighthouseBaseY - M.lighthouseFrameH,
		M.lighthouseFrameW,
		M.lighthouseFrameH,
		4
	)

	-- beam: three stacked frames, narrow and brighter toward the middle, the
	-- same layering the browser uses so the cone reads as light and not a bar
	self.beam = {}
	for i = 1, 3 do
		local b = stage:block(P.lampGlow, 0, 0, 1, 1, 3, 0.9)
		b.BackgroundTransparency = 0.86 - i * 0.02
		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.55, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = b
		table.insert(self.beam, b)
	end

	-- lamp glow: discrete blocks stepping down in brightness, not a smooth
	-- radial blur, because this is drawn light in a pixel scene
	self.glow = {}
	for i = 1, 4 do
		local g = stage:block(P.lampGlow, 0, 0, 1, 1, 5, 0.8)
		table.insert(self.glow, g)
	end

	-- forward: mist bands, ridge, grass, children, front grass
	for i = 5, 1, -1 do
		local band = stage:block(P.haze, 0, M.ridgeY - i * 6, Config.VW, 6, 6, 1 - 0.035 * (6 - i))
		band.Name = "Mist" .. i
	end
	stage:block(Color3.fromRGB(23, 15, 32), 0, M.ridgeY, Config.VW, Config.VH - M.ridgeY, 7)

	self.grassBack = nil
	if id["env:grass"] ~= "" then
		self.grassBack = stage:image(id["env:grass"], 0, M.ridgeY - 22, Config.VW, 24, 8)
		self.grassBack.ScaleType = Enum.ScaleType.Tile
		self.grassBack.TileSize = UDim2.fromOffset(stage:s(80), stage:s(24))
	end

	-- two children, the same 6-frame walk cycle the browser plays
	local childSheet = AssetIds.sheets.childWalkDusk
	local litSheet = AssetIds.sheets.childWalkLit
	self.children = {}
	for i = 1, 2 do
		local label = stage:image(
			id[childSheet.image],
			0,
			M.ridgeY - childSheet.frameHeight + 7,
			childSheet.frameWidth,
			childSheet.frameHeight,
			9
		)
		local anim = SpriteAnimator.new(label, childSheet)
		-- The same frames graded as if standing in the beam, stacked on the dusk
		-- sheet and crossfaded where the light actually lands. Same ZIndex, added
		-- afterwards, so it draws over its own dusk frame and under the front grass.
		local lit = stage:image(
			id[litSheet.image],
			0,
			M.ridgeY - childSheet.frameHeight + 7,
			litSheet.frameWidth,
			litSheet.frameHeight,
			9
		)
		lit.ImageTransparency = 1
		-- no animator of its own: it copies the dusk label's frame, so the two can
		-- never drift a frame apart mid-stride
		lit.ImageRectSize = Vector2.new(litSheet.frameWidth, litSheet.frameHeight)
		table.insert(self.children, { label = label, anim = anim, lit = lit, offset = (i - 1) * 34 })
	end

	self.grassFront = nil
	if id["env:grass"] ~= "" then
		self.grassFront = stage:image(id["env:grass"], 0, M.ridgeY - 4, Config.VW, 24, 10)
		self.grassFront.ScaleType = Enum.ScaleType.Tile
		self.grassFront.TileSize = UDim2.fromOffset(stage:s(80), stage:s(24))
	end

	-- darkness, ember, then interface
	self.darkness = stage:block(P.forgottenTint, 0, 0, Config.VW, Config.VH, 30, 1)
	self.ember = stage:block(Color3.fromRGB(255, 184, 110), 0, 0, 2, 2, 31, 1)

	self.titleTop = stage:text("THE LAST", 0, 52, 32, P.parchment, 40)
	self.titleBottom = stage:text("LIGHT", 0, 88, 32, P.amber, 40)
	self.tagline = stage:text("SOME THINGS DISAPPEAR. OTHERS ARE FORGOTTEN.", 0, 128, 8, P.parchmentDim, 40)

	self.rows = {}
	for i, item in ipairs(MENU_ITEMS) do
		local label = stage:text(item.label, 0, 158 + (i - 1) * 19, 16, item.disabled and P.panelEdge or P.parchment, 41)
		label.TextTransparency = 1
		local light = stage:block(P.amberDeep, 0, 0, 1, 1, 40, 1)
		table.insert(self.rows, { item = item, label = label, light = light })
	end

	self.hint = stage:text("ARROWS MOVE   ENTER SELECT", 0, Config.VH - 24, 8, P.parchmentDim, 41)
	self.hint.TextTransparency = 1

	-- Says why a disabled row did nothing instead of leaving the player guessing.
	-- Shares the hint's footer line, so only one of the two shows at a time.
	self.note = stage:text("YOUR STORY WILL APPEAR HERE", 0, Config.VH - 24, 8, P.parchmentDim, 41)
	self.note.TextTransparency = 1

	-- Sub screens sit in the same world: a dark pane of the scene, not a web
	-- modal. Same two settings rows and the same credit lines as the browser
	-- build, so the two versions cannot drift apart.
	self:buildPanel()

	self:setInterfaceVisible(false)
end

-- Lines are fixed height so the credit list can scroll inside a clipped frame,
-- which is how the browser clips the same list with ctx.clip().
local CREDIT_LINE_H = 10
local CREDIT_VIEW_H = 130

local CREDIT_LINES = {
	"THE LAST LIGHT",
	"A pixel-art mystery adventure",
	"",
	"ARTWORK",
	"Gothicvania Town - ansimuz (CC0)",
	"  pixelgameart.org / patreon.com/ansimuz",
	"Country Side Platform - ansimuz (CC0)",
	"Forest Boy - patvanmackelberg (CC0)",
	"OpenGameArt.org",
	"",
	"MUSIC",
	"Pascal Belisle (thetoadz)",
	"  rpg_village02 - attribution required",
	"",
	"TYPE",
	"Silkscreen - Jason Kottke (SIL OFL 1.1)",
	"",
	"BUILT WITH",
	"Luau + Roblox for the shipping build",
	"This browser build is the test harness",
	"",
	"No AI-generated artwork is used.",
	"Every sprite is artist-made and licensed.",
}

local function isHeading(line: string): boolean
	return #line > 2 and string.upper(line) == line and string.find(line, "%(", 1) == nil
end

function MenuController:buildPanel()
	local stage = self.stage

	local function line(parent: Frame, str: string, x: number, y: number, w: number, color: Color3, align: Enum.TextXAlignment): TextLabel
		local t = stage:label(str, 0, 0, w, 8, color, 53, align)
		t.Parent = parent
		t.Position = UDim2.fromOffset(stage:s(x), stage:s(y))
		return t
	end

	self.panel = stage:block(P.panel, 52, 32, 376, 202, 50, 0.06)
	self.panelEdge = stage:block(P.panelEdge, 52, 32, 376, 1, 51, 0)
	self.panelTitle = stage:text("", 0, 40, 16, P.amber, 52)
	self.panelSub = stage:text("", 0, 60, 8, P.parchmentDim, 52)

	local clip = Instance.new("Frame")
	clip.Name = "PanelClip"
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Position = UDim2.fromOffset(stage:s(54), stage:s(76))
	clip.Size = UDim2.fromOffset(stage:s(372), stage:s(CREDIT_VIEW_H))
	clip.ZIndex = 52
	clip.Parent = stage.root
	self.panelClip = clip

	self.settingRows = {}
	for i = 1, 2 do
		local y = 4 + (i - 1) * 22
		local glow = stage:block(P.amberDeep, 0, 0, 344, 16, 53, 1)
		glow.Parent = clip
		glow.Position = UDim2.fromOffset(stage:s(6), stage:s(y - 4))
		local label = line(clip, "", 14, y, 180, P.parchment, Enum.TextXAlignment.Left)
		local value = line(clip, "", 198, y, 160, P.amber, Enum.TextXAlignment.Right)
		table.insert(self.settingRows, { label = label, value = value, glow = glow })
	end
	self.settingNote = line(clip, "GAMEPLAY AND AUDIO OPTIONS ARRIVE WITH THEIR SYSTEMS.", 14, 76, 344, P.parchmentDim, Enum.TextXAlignment.Left)

	self.creditLabels = {}
	for i = 1, #CREDIT_LINES do
		table.insert(self.creditLabels, line(clip, CREDIT_LINES[i], 14, (i - 1) * CREDIT_LINE_H, 344, P.parchmentDim, Enum.TextXAlignment.Left))
	end

	self.panelHint = stage:text("ESC TO RETURN", 0, 214, 8, P.parchmentDim, 52)
	self:setPanelVisible(false)
end

-- Settings rows and credit lines are laid out once and filled in on open, so
-- toggling a setting does not rebuild the scene.
function MenuController:openPanel()
	local stage = self.stage
	local settingsOpen = self.state == "settings"
	self.panelTitle.Text = settingsOpen and "SETTINGS" or "CREDITS"
	self.panelSub.Text = settingsOpen and "A FEW WAYS TO SHAPE THE EXPERIENCE" or ""

	local rows = {
		{ label = "REDUCED MOTION", value = self.reducedMotion and "ON" or "OFF" },
		{ label = "MUSIC", value = self.settings.music and "ON" or "OFF" },
	}
	for i, row in ipairs(self.settingRows) do
		row.label.Text = rows[i].label
		row.value.Text = "[ " .. rows[i].value .. " ]"
		row.label.Visible = settingsOpen
		row.value.Visible = settingsOpen
		row.glow.Visible = settingsOpen and i == self.settingIndex
		row.glow.BackgroundTransparency = 0.72
	end
	self.settingNote.Visible = settingsOpen

	local maxScroll = math.max(0, #CREDIT_LINES * CREDIT_LINE_H - CREDIT_VIEW_H)
	self.creditsScroll = math.clamp(self.creditsScroll, 0, maxScroll)
	for i, label in ipairs(self.creditLabels) do
		label.Visible = not settingsOpen
		label.Position = UDim2.fromOffset(stage:s(14), stage:s((i - 1) * CREDIT_LINE_H - self.creditsScroll))
		label.TextColor3 = isHeading(CREDIT_LINES[i]) and P.amber or P.parchmentDim
	end

	self:setPanelVisible(true)
end

function MenuController:setPanelVisible(visible: boolean)
	self.panel.Visible = visible
	self.panelEdge.Visible = visible
	self.panelTitle.Visible = visible
	self.panelSub.Visible = visible
	self.panelHint.Visible = visible
end

function MenuController:toggleSetting(row: number)
	if row == 1 then
		self.reducedMotion = not self.reducedMotion
	elseif row == 2 then
		self.settings.music = not self.settings.music
		if self.settings.music then
			self.audio:play("music")
		else
			self.audio:stop("music")
		end
	end
end

function MenuController:setInterfaceVisible(visible: boolean)
	local alpha = visible and 0 or 1
	for _, label in ipairs({ self.titleTop, self.titleBottom, self.tagline, self.hint }) do
		label.TextTransparency = alpha
	end
	for _, row in ipairs(self.rows) do
		row.label.TextTransparency = alpha
		row.light.BackgroundTransparency = 1
	end
end

-- ---------------------------------------------------------------- timeline
function MenuController:lightLevel(): number
	local t = self.t
	if t < TL.calmEnd then
		return 1
	end
	if t < TL.flickerEnd then
		local p = (t - TL.calmEnd) / (TL.flickerEnd - TL.calmEnd)
		-- irregular stutter built from three fixed frequencies, so it reads as a
		-- failing lamp rather than random noise
		local f = math.sin(t * 41.0) * 0.5 + math.sin(t * 17.3 + 1.1) * 0.35 + math.sin(t * 6.1) * 0.15
		return math.clamp(1 - p * 0.55 + f * (0.25 + p * 0.55), 0.05, 1)
	end
	return 0
end

function MenuController:darknessLevel(): number
	local t = self.t
	if t < TL.flickerEnd then
		return 0
	end
	-- Two stages, because they say different things: the first is the light being
	-- taken away (fast and steep), the second is the world settling into night.
	if t < TL.darkPlungeEnd then
		return TL.darkPlungeTo * smoothstep((t - TL.flickerEnd) / (TL.darkPlungeEnd - TL.flickerEnd))
	end
	local k = math.clamp((t - TL.darkPlungeEnd) / (TL.darkEnd - TL.darkPlungeEnd), 0, 1)
	return TL.darkPlungeTo + (1 - TL.darkPlungeTo) * smoothstep(k)
end

-- 0..1: how squarely the beam is falling on a point. Soft at the edge of the cone,
-- fading toward the end of its reach, and gone when the lamp is dead. Same test as
-- the prototype's beamHit, measured against the bright core rather than the nearly
-- invisible outer cone.
function MenuController:beamHit(
	lampX: number,
	lampY: number,
	dirX: number,
	dirY: number,
	len: number,
	spread: number,
	px: number,
	py: number
): number
	local vx = px - lampX
	local vy = py - lampY
	local d = math.sqrt(vx * vx + vy * vy)
	if d < 4 or d > len then
		return 0
	end
	local cos = (vx * dirX + vy * dirY) / d
	if cos <= 0 then
		return 0
	end
	local ang = math.acos(math.min(1, cos))
	local half = math.atan(spread * 0.6)
	local across = math.clamp(1 - (ang - half * 0.3) / (half * 0.7), 0, 1)
	local reach = math.clamp(1 - (d - len * 0.45) / (len * 0.55), 0, 1)
	return smoothstep(across) * reach * self:lightLevel()
end

function MenuController:childSpeed(): number
	local t = self.t
	if t < TL.childSlowFrom then
		return CHILD_RUN_SPEED
	end
	local k = math.clamp((t - TL.childSlowFrom) / (TL.childStopAt - TL.childSlowFrom), 0, 1)
	return CHILD_RUN_SPEED * (1 - smoothstep(k))
end

-- ---------------------------------------------------------------- update
function MenuController:update(dt: number)
	self.t += dt
	local stage = self.stage
	local t = self.t
	local light = self:lightLevel()
	local dark = self:darknessLevel()

	-- sky drift
	if self.sky then
		local drift = self.reducedMotion and 0 or t * 2
		self.sky.Position = UDim2.fromOffset(-stage:s(drift % Config.VW), 0)
	end

	-- The tower stands at the right edge with the whole scene to its left, so the
	-- light rakes down and up across that side only. Identical maths to the
	-- prototype's beamGeometry: the angle is the real angle on screen (no vertical
	-- squash), or the light lands somewhere other than where it is aimed.
	local lampX = M.lighthouseX + M.lighthouseLampX
	local lampY = M.lighthouseBaseY - M.lighthouseFrameH + M.lighthouseLampY
	local sweep = math.sin(t * 1.3) * 0.38 + 0.42 -- 0.04 to 0.80 radians down
	local spread = 0.125 + 0.04 * math.abs(sweep)
	local len = 272
	local dirX = -math.cos(sweep)
	local dirY = math.sin(sweep)
	local tipX = lampX + dirX * len
	local tipY = lampY + dirY * len

	for i, b in ipairs(self.beam) do
		if light <= 0.02 then
			b.Visible = false
		else
			b.Visible = true
			local w = (spread * len) * (i == 1 and 1.0 or (i == 2 and 0.62 or 0.28))
			b.Size = UDim2.fromOffset(stage:s(len), math.max(2, stage:s(w * 2)))
			b.Rotation = math.deg(math.atan2(dirY, dirX))
			-- rotate about the lamp, not the middle of the bar
			local cx = (lampX + tipX) * 0.5
			local cy = (lampY + tipY) * 0.5
			b.Position = UDim2.fromOffset(stage:s(cx) - stage:s(len) / 2, stage:s(cy) - math.max(2, stage:s(w * 2)) / 2)
			b.BackgroundTransparency = 0.9 - (light * 0.16) - i * 0.01
		end
	end

	-- lamp glow, stepped
	for i, g in ipairs(self.glow) do
		local radius = (20 + light * 6) * (1 - (i - 1) * 0.22)
		local size = math.max(2, radius * 2)
		g.Size = UDim2.fromOffset(stage:s(size), stage:s(size))
		g.Position = UDim2.fromOffset(stage:s(lampX) - stage:s(size) / 2, stage:s(lampY) - stage:s(size) / 2)
		g.Visible = light > 0.02
		g.BackgroundTransparency = 0.9 - light * 0.12 - i * 0.02
	end

	-- Children: they run in, slow as the light fails, stand still, and then they are
	-- simply not there. No walking off the edge and no long dissolve, because the
	-- disappearance is the beat the whole opening is built on.
	local speed = self:childSpeed()
	if speed > 0.5 then
		self.childX += speed * dt
	end
	local vanished = t >= TL.childVanishAt
	for i, child in ipairs(self.children) do
		local x = self.childX + child.offset
		local y = M.ridgeY - AssetIds.sheets.childWalkDusk.frameHeight + 7 + (i == 2 and 2 or 0)
		child.label.Visible = not vanished
		child.lit.Visible = not vanished
		if vanished then
			child.lit.ImageTransparency = 1
		else
			child.label.Position = UDim2.fromOffset(stage:s(x), stage:s(y))
			child.lit.Position = child.label.Position
			child.anim:update(dt, math.max(0, speed / CHILD_RUN_SPEED))
			-- the lit copy always shows the frame the dusk copy is on
			child.lit.ImageRectOffset = child.label.ImageRectOffset
			-- 0..1: how squarely the beam is falling on this child's torso
			local hit = self:beamHit(lampX, lampY, dirX, dirY, len, spread, x + 11, y + 8)
			child.lit.ImageTransparency = 1 - hit
		end
	end

	-- darkness overlay
	self.darkness.BackgroundTransparency = 1 - (0.72 * dark + 0.2 * dark)

	-- the dead lamp keeps one warm coal, so the eye stays on the tower
	if dark > 0.45 then
		local ember = 0.10 + 0.05 * math.sin(t * 2.3)
		self.ember.Visible = true
		self.ember.Position = UDim2.fromOffset(stage:s(lampX) - stage:s(2) / 2, stage:s(lampY) - stage:s(2) / 2)
		self.ember.BackgroundTransparency = 1 - ember
	else
		self.ember.Visible = false
	end

	-- interface beats
	if t > TL.titleAt then
		local age = t - TL.titleAt
		local a = math.clamp(age / 1.1, 0, 1)
		self.titleTop.TextTransparency = 1 - a
		self.titleBottom.TextTransparency = 1 - a
		self.tagline.TextTransparency = 1 - a * 0.9
	end
	if t > TL.menuAt then
		local a = math.clamp((t - TL.menuAt) / 0.8, 0, 1)
		self.hint.TextTransparency = 1 - a * 0.55
		for i, row in ipairs(self.rows) do
			row.label.TextTransparency = 1 - a
			local selected = i == self.selected
			row.light.Visible = selected
			if selected then
				-- a wide pool of light under the row, not a highlight bar
				row.light.Size = UDim2.fromOffset(stage:s(160), stage:s(18))
				row.light.Position = UDim2.fromOffset(stage:s(Config.VW / 2 - 80), stage:s(158 + (i - 1) * 19 - 2))
				row.light.BackgroundTransparency = 0.88 - a * 0.06
			end
			row.label.TextColor3 = if row.item.disabled
				then P.panelEdge
				else (selected and P.amber or P.parchment)
		end
	end

	-- The note and the input hint share one footer line, so the hint stands down
	-- while the note is up. The browser build does the same.
	if self.noteTime > 0 then
		self.noteTime = math.max(0, self.noteTime - dt)
		self.note.TextTransparency = 1 - math.clamp(self.noteTime, 0, 1)
		self.hint.TextTransparency = 1
	else
		self.note.TextTransparency = 1
	end

	if t > TL.interactiveAt then
		self:readMenuInput(dt)
	end
end

function MenuController:readMenuInput(dt: number)
	local input = self.input

	if self.state == "credits" then
		if input:wasPressed("back") then
			self:closePanel()
			return
		end
		local maxScroll = math.max(0, #CREDIT_LINES * CREDIT_LINE_H - CREDIT_VIEW_H)
		local speed = 70
		if input:isDown("down") then
			self.creditsScroll = math.min(maxScroll, self.creditsScroll + speed * dt)
		elseif input:isDown("up") then
			self.creditsScroll = math.max(0, self.creditsScroll - speed * dt)
		end
		self:openPanel()
		return
	end

	if self.state == "settings" then
		if input:wasPressed("back") then
			self:closePanel()
			return
		end
		if input:wasPressed("up") then
			self.settingIndex = self.settingIndex == 1 and 2 or 1
			self:openPanel()
		elseif input:wasPressed("down") then
			self.settingIndex = self.settingIndex == 1 and 2 or 1
			self:openPanel()
		elseif input:wasPressed("confirm") then
			self:toggleSetting(self.settingIndex)
			self:openPanel()
		end
		return
	end

	if input:wasPressed("up") then
		self.selected = self.selected - 1
	elseif input:wasPressed("down") then
		self.selected = self.selected + 1
	end
	if self.selected < 1 then
		self.selected = #MENU_ITEMS
	elseif self.selected > #MENU_ITEMS then
		self.selected = 1
	end

	if input:wasPressed("confirm") then
		local item = MENU_ITEMS[self.selected]
		if item.disabled then
			if item.note then self.noteTime = 2.2 end
		elseif item.id == "begin" then
			self.onBeginJourney()
		elseif item.id == "settings" then
			self.state = "settings"
			self.settingIndex = 1
			self:openPanel()
		elseif item.id == "credits" then
			self.state = "credits"
			self.creditsScroll = 0
			self:openPanel()
		end
	end
end

function MenuController:closePanel()
	self.state = "menu"
	self:setPanelVisible(false)
end

function MenuController:destroy()
	self.stage.gui:Destroy()
end

return MenuController
