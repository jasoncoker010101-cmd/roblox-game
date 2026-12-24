--!strict
--[[
	Stage - the 480x270 virtual screen.

	The browser prototype draws into a 480x270 canvas that the browser scales up
	with image smoothing off. Roblox has no such canvas, so this module does the
	same job for the ScreenGui: it picks an INTEGER scale factor from the current
	viewport, sizes one root Frame to 480x270 virtual pixels times that factor,
	and hands out snapped coordinates. Integer scale is the whole point - a
	fractional one would resample the pixel art and soften it, which is the one
	thing this game cannot look like.

	Everything the game draws lives inside this root frame, so a single
	ClipsDescendants hides the world outside the 480x270 window exactly like the
	browser canvas does.
]]

local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage").LastLight.Config)

local Stage = {}
Stage.__index = Stage

local function viewportSize(): Vector2
	local camera = workspace.CurrentCamera
	if camera then
		return camera.ViewportSize
	end
	return Vector2.new(1280, 720)
end

function Stage.new(name: string)
	local self = setmetatable({}, Stage)
	self.scale = 1
	self.gui = Instance.new("ScreenGui")
	self.gui.Name = name
	self.gui.IgnoreGuiInset = true
	self.gui.ResetOnSpawn = false
	self.gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	self.gui.DisplayOrder = 10

	self.root = Instance.new("Frame")
	self.root.Name = "Stage"
	self.root.BackgroundTransparency = 1
	self.root.BorderSizePixel = 0
	self.root.ClipsDescendants = true
	self.root.AnchorPoint = Vector2.new(0.5, 0.5)
	self.root.Position = UDim2.fromScale(0.5, 0.5)
	self.root.Parent = self.gui

	local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	self.gui.Parent = parent

	self:refresh()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			self:refresh()
		end)
	end
	return self
end

-- Recompute the integer scale and centre the stage. Called on every viewport
-- change so the game stays crisp from phone to desktop.
function Stage:refresh()
	local vp = viewportSize()
	local fit = math.min(vp.X / Config.VW, vp.Y / Config.VH)
	self.scale = math.max(1, math.floor(fit))
	self.root.Size = UDim2.fromOffset(Config.VW * self.scale, Config.VH * self.scale)
end

-- virtual pixels -> screen pixels
function Stage:s(n: number): number
	return math.floor(n * self.scale + 0.5)
end

-- a virtual-pixel rectangle as a UDim2 offset, snapped so nothing lands on a
-- half pixel
function Stage:rect(x: number, y: number, w: number, h: number): UDim2
	return UDim2.fromOffset(self:s(x), self:s(y)) + UDim2.fromOffset(0, 0) * 0
end

function Stage:size(w: number, h: number): UDim2
	return UDim2.fromOffset(self:s(w), self:s(h))
end

-- A still image at a virtual-pixel position.
function Stage:image(imageId: string, x: number, y: number, w: number, h: number, z: number): ImageLabel
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Image = imageId
	img.Position = UDim2.fromOffset(self:s(x), self:s(y))
	img.Size = UDim2.fromOffset(self:s(w), self:s(h))
	img.ZIndex = z or 1
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.Parent = self.root
	return img
end

-- A solid block of colour. Used for the sky fill, the ridge, mist bands and the
-- stepped lighting, never to stand in for artwork.
function Stage:block(color: Color3, x: number, y: number, w: number, h: number, z: number, transparency: number?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency or 0
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(self:s(x), self:s(y))
	f.Size = UDim2.fromOffset(self:s(w), self:s(h))
	f.ZIndex = z or 1
	f.Parent = self.root
	return f
end

-- Pixel typography. Silkscreen (SIL OFL 1.1) is the browser font; on Roblox a
-- custom font has to be uploaded as a font family, so until that upload exists
-- this falls back to the closest built-in monospace at a size that is a whole
-- multiple of the virtual pixel grid.
local FONT_STACK = Enum.Font.Code

function Stage:text(str: string, x: number, y: number, sizeVirtual: number, color: Color3, z: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	t.Font = FONT_STACK
	t.Text = str
	t.TextColor3 = color
	t.TextScaled = false
	t.TextSize = self:s(sizeVirtual)
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Position = UDim2.fromOffset(self:s(x), self:s(y))
	t.Size = UDim2.fromOffset(self:s(Config.VW), self:s(sizeVirtual + 2))
	t.ZIndex = z or 20
	t.Parent = self.root
	return t
end

-- Same type, but with an explicit width and alignment, for the two-column
-- settings rows and the credit list. Height is one line plus the 1px shadow row
-- the pixel font needs, so rows land on the pixel grid.
function Stage:label(str: string, x: number, y: number, w: number, sizeVirtual: number, color: Color3, z: number, align: Enum.TextXAlignment?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	t.Font = FONT_STACK
	t.Text = str
	t.TextColor3 = color
	t.TextScaled = false
	t.TextSize = self:s(sizeVirtual)
	t.TextXAlignment = align or Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Position = UDim2.fromOffset(self:s(x), self:s(y))
	t.Size = UDim2.fromOffset(self:s(w), self:s(sizeVirtual + 2))
	t.ZIndex = z or 20
	t.Parent = self.root
	return t
end

return Stage
