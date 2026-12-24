--!strict
--[[
	VillageController - The Hollow Village, first playable area.

	Mirrors BrowserPrototype/js/village.js. Same layout table, same walk speed and
	acceleration, same camera lead, same lantern drain and recharge, same
	proximity radii, same first memory. The two realities - The Forgotten and The
	Remembered - are the same place drawn twice, switched by the Memory Lantern.

	Collision is scripted against the solid boxes in VillageLayout rather than
	being left to Workspace physics. A 2D side-scroller drawn on a ScreenGui has
	no third axis for Roblox's solver to work with, and scripted boxes give both
	engines byte-for-byte the same movement rules, which is what the brief asks
	for. The decision and its trade-offs are written up in
	docs/ROBLOX_PORT_NOTES.md.
]]

local Config = require(game:GetService("ReplicatedStorage").LastLight.Config)
local AssetIds = require(game:GetService("ReplicatedStorage").LastLight.AssetIds)
local Layout = require(game:GetService("ReplicatedStorage").LastLight.VillageLayout)
local AssetSizes = require(game:GetService("ReplicatedStorage").LastLight.AssetSizes)
local Stage = require(script.Parent.Stage)
local SpriteAnimator = require(script.Parent.SpriteAnimator)

local V = Config.Village
local P = Config.Palette

local VillageController = {}
VillageController.__index = VillageController

local function approach(current: number, target: number, rate: number, dt: number): number
	return current + (target - current) * math.min(1, rate * dt * 60)
end

function VillageController.new(input, audio)
	local self = setmetatable({}, VillageController)
	self.input = input
	self.audio = audio
	self.t = 0
	self.stage = Stage.new("TLL_Village")
	self.camX = 0
	self.reality = "forgotten"
	self.energy = V.lanternEnergyMax
	self.transition = 0
	self.transitionTarget = nil
	self.nearItem = nil
	self.dialog = nil
	self.toast = "THE HOLLOW VILLAGE"
	self.toastTime = 3.2
	self.reducedMotion = false
	self.player = {
		x = V.startX,
		facing = 1,
		vx = 0,
		moving = false,
		animClock = 0,
	}
	self:build()
	return self
end

-- ---------------------------------------------------------------- build
function VillageController:build()
	local stage = self.stage
	local id = AssetIds.images

	if id["env:sky"] ~= "" then
		self.sky = stage:image(id["env:sky"], 0, 0, Config.VW, Config.VH, 1)
		self.sky.ScaleType = Enum.ScaleType.Tile
		self.sky.TileSize = UDim2.fromOffset(stage:s(Config.VW), stage:s(Config.VH))
	end
	-- the street scrolls, so the skyline repeats. cityTile is the mirrored,
	-- seam-free strip baked by Tools/build_assets.py - the raw city layer does
	-- not tile cleanly.
	if id["env:cityTile"] ~= "" then
		self.city = stage:image(id["env:cityTile"], 0, 0, 768, 270, 2)
		self.city.ScaleType = Enum.ScaleType.Tile
		self.city.TileSize = UDim2.fromOffset(stage:s(768), stage:s(270))
	end

	self.world = Instance.new("Frame")
	self.world.Name = "World"
	self.world.BackgroundTransparency = 1
	self.world.BorderSizePixel = 0
	self.world.Size = UDim2.fromOffset(stage:s(Config.VW), stage:s(Config.VH))
	self.world.Parent = stage.root

	self.ground = stage:block(Color3.fromRGB(26, 18, 34), 0, V.groundY, Config.VW, Config.VH - V.groundY, 3)

	-- grass line and every placed object, sorted back to front by baseline.
	-- Every image is drawn at its true pixel size and stood on its baseline, so
	-- the street is the same shape in both engines. A hard-coded box would
	-- squash the art and quietly break the "same artwork" rule.
	self.props = {}
	local function place(object: any, z: number, kind: string)
		local image = id["env:" .. object.art]
		local size = AssetSizes[object.art]
		if image == "" or size == nil then
			return
		end
		local w, h = size[1], size[2]
		local label = stage:image(image, object.x, object.y - h, w, h, z)
		table.insert(self.props, { data = object, label = label, kind = kind, height = h })
	end
	for _, house in ipairs(Layout.houses) do
		place(house, 4, "house")
	end
	for _, prop in ipairs(Layout.props) do
		place(prop, 5, "prop")
	end

	-- the chalk drawing on the wall: its own art in both realities, because the
	-- Forgotten version has a figure scratched out and the Remembered one does
	-- not. The dialogue points at that difference, so the art has to show it.
	self.drawingWarm = stage:image(id["env:drawing-remembered"], Layout.drawing.x, Layout.drawing.y, Layout.drawing.width, Layout.drawing.height, 6)
	self.drawingCold = stage:image(id["env:drawing-forgotten"], Layout.drawing.x, Layout.drawing.y, Layout.drawing.width, Layout.drawing.height, 6)
	if id["env:drawing-remembered"] == "" then
		self.drawingWarm.Visible = false
	end
	if id["env:drawing-forgotten"] == "" then
		self.drawingCold.Visible = false
	end

	-- the player: two sheets, exactly like the browser - a walk cycle while
	-- moving and a breathing idle when standing still
	local walkSheet = AssetIds.sheets.playerWalk
	local idleSheet = AssetIds.sheets.playerIdle
	self.playerLabel = stage:image(
		id[walkSheet.image],
		0,
		V.groundY - walkSheet.frameHeight + 2,
		walkSheet.frameWidth,
		walkSheet.frameHeight,
		8
	)
	self.playerAnim = SpriteAnimator.new(self.playerLabel, walkSheet)
	self.idleLabel = stage:image(
		id[idleSheet.image],
		0,
		V.groundY - idleSheet.frameHeight + 2,
		idleSheet.frameWidth,
		idleSheet.frameHeight,
		8
	)
	self.idleLabel.Visible = false
	self.idleAnim = SpriteAnimator.new(self.idleLabel, idleSheet)

	-- the lantern's light: stepped blocks, warm, drawn over the world
	self.lampLight = {}
	for i = 1, 6 do
		local g = stage:block(P.lampGlow, 0, 0, 1, 1, 9, 1)
		table.insert(self.lampLight, g)
	end

	-- reality grade + vignette
	self.grade = stage:block(P.forgottenTint, 0, 0, Config.VW, Config.VH, 12, 0.4)

	-- HUD
	self.hudLabel = stage:text("THE FORGOTTEN", 0, 10, 8, P.parchmentDim, 20)
	self.energyBack = stage:block(P.ink, 10, 250, 90, 6, 20, 0.55)
	self.energyFill = stage:block(P.parchment, 11, 251, 88, 4, 21, 0)
	self.energyLabel = stage:text("LANTERN", 10, 238, 8, P.amber, 20)
	self.energyLabel.TextXAlignment = Enum.TextXAlignment.Left
	self.prompt = stage:text("", 0, 220, 8, P.amber, 22)
	self.toastLabel = stage:text("", 0, 100, 16, P.amber, 23)
	self.dialogPanel = stage:block(P.panel, 36, 150, 408, 108, 24, 0.08)
	self.dialogEdge = stage:block(P.panelEdge, 36, 150, 408, 1, 25, 0)
	self.dialogTitle = stage:text("", 48, 158, 8, P.amber, 25)
	self.dialogTitle.TextXAlignment = Enum.TextXAlignment.Left
	self.dialogBody = stage:text("", 48, 176, 8, P.parchment, 25)
	self.dialogBody.TextXAlignment = Enum.TextXAlignment.Left
	self.dialogBody.TextYAlignment = Enum.TextYAlignment.Top
	self.dialogBody.Size = UDim2.fromOffset(stage:s(384), stage:s(60))
	self.dialogPanel.Visible = false
	self.dialogEdge.Visible = false
	self.dialogTitle.Visible = false
	self.dialogBody.Visible = false
end

-- ---------------------------------------------------------------- helpers
function VillageController:visibleInReality(reality: string?): boolean
	return reality == "both" or reality == nil or reality == self.reality
end

function VillageController:solidBoxes(): { { x: number, w: number } }
	local out = {}
	for _, prop in ipairs(Layout.props) do
		if prop.solid then
			-- widths come from the uploaded art; until an upload exists the box
			-- uses a conservative 24px so collision still behaves
			table.insert(out, { x = prop.x + 4, w = 20 })
		end
	end
	return out
end

function VillageController:showToast(text: string)
	self.toast = text
	self.toastTime = 2.6
end

-- ---------------------------------------------------------------- update
function VillageController:update(dt: number)
	local input = self.input
	self.t += dt
	if self.toastTime > 0 then
		self.toastTime -= dt
	end

	-- a dialog takes the whole input until it is dismissed
	if self.dialog then
		if input:wasPressed("interact") or input:wasPressed("back") or input:wasPressed("confirm") then
			self.dialog = nil
			self.dialogPanel.Visible = false
			self.dialogEdge.Visible = false
			self.dialogTitle.Visible = false
			self.dialogBody.Visible = false
		end
		return
	end

	local p = self.player
	local dir = 0
	if input:isDown("left") then
		dir -= 1
	end
	if input:isDown("right") then
		dir += 1
	end
	p.vx = approach(p.vx, dir * V.walkSpeed, V.acceleration, dt)
	if math.abs(p.vx) < 0.6 then
		p.vx = 0
	end
	p.x += p.vx * dt
	if dir ~= 0 then
		p.facing = dir > 0 and 1 or -1
	end
	p.moving = math.abs(p.vx) > 4

	-- world bounds, then solid props, pushed out the side the player came from
	p.x = math.clamp(p.x, 18, V.worldWidth - 18)
	for _, box in ipairs(self:solidBoxes()) do
		if p.x > box.x - V.bodyHalfWidth and p.x < box.x + box.w + V.bodyHalfWidth then
			if p.vx > 0 then
				p.x = box.x - V.bodyHalfWidth
			elseif p.vx < 0 then
				p.x = box.x + box.w + V.bodyHalfWidth
			end
			p.vx = 0
		end
	end

	-- camera leads the player by 45% of the screen width
	local targetCam = math.clamp(p.x - Config.VW * V.cameraLead, 0, V.worldWidth - Config.VW)
	self.camX = approach(self.camX, targetCam, V.cameraLerp, dt)

	-- lantern switch, with the same fade-through-black between realities
	if self.transition > 0 then
		self.transition = math.max(0, self.transition - dt * 2.4)
		if self.transition == 0 and self.transitionTarget then
			self.reality = self.transitionTarget
			self.transitionTarget = nil
		end
	end
	if input:wasPressed("lantern") then
		self:toggleLantern()
	end
	if self.reality == "remembered" and self.transition == 0 then
		self.energy = math.max(0, self.energy - V.lanternDrainPerSecond * dt)
		if self.energy == 0 then
			self.reality = "forgotten"
			self.transition = 1
			self:showToast("THE LANTERN FADES")
		end
	end

	-- proximity, same radii as the browser
	self.nearItem = nil
	if math.abs(p.x - (Layout.drawing.x + Layout.drawing.width / 2)) < V.interactRadius then
		self.nearItem = "drawing"
	end
	for _, prop in ipairs(Layout.props) do
		if prop.recharge and math.abs(p.x - (prop.x + 16)) < V.lampRadius then
			self.nearItem = "lamp"
		end
	end

	local interactPressed = input:wasPressed("interact")
	if self.nearItem == "drawing" and interactPressed then
		self:openDrawing()
	end
	if self.nearItem == "lamp" then
		if input:isDown("interact") and self.energy < V.lanternEnergyMax then
			self.energy = math.min(V.lanternEnergyMax, self.energy + V.lanternRechargeHold * dt)
		end
		if interactPressed and self.energy < V.lanternEnergyMax then
			self.energy = math.min(V.lanternEnergyMax, self.energy + V.lanternRechargeTap)
			self:showToast("THE LANTERN DRINKS THE LIGHT")
		end
	end

	self:render(dt)
end

function VillageController:toggleLantern()
	if self.transition > 0 and self.transitionTarget then
		return
	end
	if self.reality == "forgotten" then
		if self.energy <= 4 then
			self:showToast("THE LANTERN IS DARK. FIND A LIGHT.")
			return
		end
		self.transitionTarget = "remembered"
	else
		self.transitionTarget = "forgotten"
	end
	self.transition = 1
	self.audio:play("lantern")
end

function VillageController:openDrawing()
	local text = Layout.text.forgotten
	if self.reality == "remembered" then
		text = Layout.text.remembered
	end
	self.dialog = text
	self.dialogPanel.Visible = true
	self.dialogEdge.Visible = true
	self.dialogTitle.Visible = true
	self.dialogBody.Visible = true
	self.dialogTitle.Text = text.title
	self.dialogBody.Text = table.concat(text.lines, "\n")
end

-- ---------------------------------------------------------------- render
function VillageController:render(dt: number)
	local stage = self.stage
	local p = self.player
	local cam = self.camX
	local remembered = self.reality == "remembered"

	-- parallax: sky barely moves, the town a little, the street one to one
	if self.sky then
		self.sky.Position = UDim2.fromOffset(-stage:s(cam * 0.12 % Config.VW), 0)
	end
	if self.city then
		self.city.Position = UDim2.fromOffset(stage:s(-(cam * 0.34) % 768), 0)
	end
	for _, entry in ipairs(self.props) do
		local data = entry.data
		local onScreen = data.x - cam > -160 and data.x - cam < Config.VW + 160
		local shown = self:visibleInReality(data.reality)
		entry.label.Visible = onScreen and shown
		if shown then
			entry.label.Position = UDim2.fromOffset(stage:s(data.x - cam), stage:s(data.y - entry.height))
		end
	end

	-- the chalk drawing follows the rest of the world and swaps with reality
	local drawingShown = Layout.drawing.x - cam > -80 and Layout.drawing.x - cam < Config.VW + 80
	if self.drawingWarm then
		self.drawingWarm.Position = UDim2.fromOffset(stage:s(Layout.drawing.x - cam), stage:s(Layout.drawing.y))
		self.drawingWarm.Visible = drawingShown and remembered and id["env:drawing-remembered"] ~= ""
	end
	if self.drawingCold then
		self.drawingCold.Position = UDim2.fromOffset(stage:s(Layout.drawing.x - cam), stage:s(Layout.drawing.y))
		self.drawingCold.Visible = drawingShown and not remembered and id["env:drawing-forgotten"] ~= ""
	end

	-- the player
	local sheet = AssetIds.sheets.playerWalk
	local px = p.x - cam
	if p.moving then
		p.animClock += dt
		self.playerAnim:update(dt)
	else
		p.animClock = 0
		self.idleAnim:update(dt)
	end
	self.playerLabel.Visible = p.moving
	self.playerLabel.Position = UDim2.fromOffset(
		stage:s(px - sheet.frameWidth / 2),
		stage:s(V.groundY - sheet.frameHeight + 2)
	)
	local idleSheet = AssetIds.sheets.playerIdle
	self.idleLabel.Visible = not p.moving
	self.idleLabel.Position = UDim2.fromOffset(
		stage:s(px - idleSheet.frameWidth / 2),
		stage:s(V.groundY - idleSheet.frameHeight + 2)
	)
	-- facing: the sheets are drawn facing right, and Roblox cannot mirror an
	-- ImageLabel, so the left-facing art is a baked mirror sheet. Same frames,
	-- same timing, same pixels.
	local facingLeft = p.facing < 0
	self.playerLabel.Image = AssetIds.images[facingLeft and "playerWalkLeft" or "playerWalk"]
	self.idleLabel.Image = AssetIds.images[facingLeft and "playerIdleLeft" or "playerIdle"]

	-- lantern light: six bands stepping down in brightness around the player
	local lightX = px
	local lightY = V.groundY - 30
	for i, g in ipairs(self.lampLight) do
		if remembered then
			local radius = (62 * (1 - (i - 1) * 0.15))
			local size = math.max(2, radius * 2)
			g.Size = UDim2.fromOffset(stage:s(size), stage:s(size))
			g.Position = UDim2.fromOffset(stage:s(lightX) - stage:s(size) / 2, stage:s(lightY) - stage:s(size) / 2)
			g.BackgroundTransparency = 1 - (0.055 - i * 0.004)
			g.Visible = true
		else
			g.Visible = false
		end
	end

	-- reality grade: The Forgotten is cold and dark, The Remembered is warm
	self.grade.BackgroundColor3 = remembered and P.rememberedTint or P.forgottenTint
	self.grade.BackgroundTransparency = remembered and 0.58 or 0.28
	if self.transition > 0 then
		-- a single expanding band of light on each switch
		self.grade.BackgroundTransparency = 1 - (self.transition * 0.9)
	end

	-- HUD
	self.hudLabel.Text = remembered and "THE REMEMBERED" or "THE FORGOTTEN"
	self.hudLabel.TextColor3 = remembered and P.amber or P.parchmentDim
	self.energyFill.Size = UDim2.fromOffset(stage:s(88 * (self.energy / V.lanternEnergyMax)), stage:s(4))
	self.energyFill.BackgroundColor3 = remembered and P.amber or P.parchment

	if self.nearItem == "drawing" and not self.dialog then
		self.prompt.Text = "F  EXAMINE"
		self.prompt.TextTransparency = 0
	elseif self.nearItem == "lamp" and not self.dialog then
		self.prompt.Text = "F  FILL THE LANTERN"
		self.prompt.TextTransparency = 0
	else
		self.prompt.TextTransparency = 1
	end

	if self.toastTime > 0 and self.toast then
		self.toastLabel.Text = self.toast
		self.toastLabel.TextTransparency = math.clamp(self.toastTime / 0.6, 0, 1)
	else
		self.toastLabel.Text = ""
	end
end

function VillageController:destroy()
	self.stage.gui:Destroy()
end

return VillageController
