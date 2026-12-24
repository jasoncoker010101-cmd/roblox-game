--!strict
--[[
	ClientBootstrap - entry point for THE LAST LIGHT on Roblox.

	Order of operations, matching the browser's main.js:
	  1  build the shared input and audio layers
	  2  run the opening lighthouse menu for its full eleven-beat intro
	  3  hand control to the Hollow Village when the player chooses Begin Journey
	  4  step whichever scene is active from a single Heartbeat loop

	One loop, one clock. The browser uses requestAnimationFrame the same way, so
	both engines advance the scene by the same rules.
]]

local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").LastLight.Config)
local InputController = require(script.Parent.InputController)
local AudioController = require(script.Parent.AudioController)
local MenuController = require(script.Parent.MenuController)
local VillageController = require(script.Parent.VillageController)

local input = InputController.new()
input:bind()

local audio = AudioController.new()

local active: any = nil
local last = os.clock()

local function startVillage()
	local village = VillageController.new(input, audio)
	if active and active.destroy then
		active:destroy()
	end
	active = village
	audio:play("music")
end

-- The menu owns the screen first: a player never sees an empty frame, and the
-- intro cannot be skipped by accident because input only unlocks at
-- Config.Timeline.interactiveAt.
active = MenuController.new(input, audio, startVillage)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local dt = math.min(now - last, 1 / 20) -- clamp so a stall cannot skip beats
	last = now
	if active and active.update then
		active:update(dt)
	end
	input:endFrame()
end)
