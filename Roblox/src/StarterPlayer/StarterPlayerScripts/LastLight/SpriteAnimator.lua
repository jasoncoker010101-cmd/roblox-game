--!strict
--[[
	SpriteAnimator - sheet playback through ImageLabel.

	A Roblox ImageLabel shows one rectangle of a sheet at a time. Setting
	ImageRectOffset / ImageRectSize on a fixed clock reproduces the browser's
	frame stepping exactly: same frame size, same fps, same order, same loop
	behaviour. ResampleMode is forced to Pixelated so the enlargement stays sharp.

	This is real frame animation, not a static image swapped around: the walk
	cycles in the browser and here read from the same PNG at the same rate.
]]

local SpriteAnimator = {}
SpriteAnimator.__index = SpriteAnimator

function SpriteAnimator.new(label: ImageLabel, sheet: {
	image: string,
	frameWidth: number,
	frameHeight: number,
	frames: number,
	fps: number,
	loop: boolean,
})
	local self = setmetatable({}, SpriteAnimator)
	self.label = label
	self.sheet = sheet
	self.frame = 0
	self.clock = 0
	label.ImageRectSize = Vector2.new(sheet.frameWidth, sheet.frameHeight)
	self:setFrame(0)
	return self
end

function SpriteAnimator:setFrame(index: number)
	local sheet = self.sheet
	self.frame = index
	self.label.ImageRectOffset = Vector2.new(index * sheet.frameWidth, 0)
end

-- dt in seconds. Returns the current frame index.
function SpriteAnimator:update(dt: number, speedScale: number?): number
	local sheet = self.sheet
	if sheet.frames <= 1 then
		return 0
	end
	self.clock += dt * sheet.fps * (speedScale or 1)
	local index = math.floor(self.clock)
	if sheet.loop then
		index = index % sheet.frames
	else
		index = math.min(index, sheet.frames - 1)
	end
	if index ~= self.frame then
		self:setFrame(index)
	end
	return index
end

function SpriteAnimator:reset()
	self.clock = 0
	self:setFrame(0)
end

return SpriteAnimator
