--!strict
--[[
	InputController - one action set for keyboard, gamepad and touch.

	The browser prototype maps arrows/WASD to movement, F or Space to interact
	and E to the lantern. ContextActionService gives the same four actions on
	every device, so no mechanic is keyboard-only. Touch buttons are created
	as ScreenGui buttons and report through the same action names, which keeps
	the village code identical to the browser's input handling.
]]

local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local Config = require(game:GetService("ReplicatedStorage").LastLight.Config)

local InputController = {}
InputController.__index = InputController

function InputController.new()
	local self = setmetatable({}, InputController)
	self.down = {}
	self.pressed = {}
	self.listeners = {}
	return self
end

function InputController:isDown(action: string): boolean
	return self.down[action] == true
end

-- True for exactly one frame after the action went down.
function InputController:wasPressed(action: string): boolean
	if self.pressed[action] then
		self.pressed[action] = nil
		return true
	end
	return false
end

-- Call once per frame, after the game has read input, to drop stale presses.
function InputController:endFrame()
	self.pressed = {}
end

function InputController:_press(action: string, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		if not self.down[action] then
			self.pressed[action] = true
		end
		self.down[action] = true
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		self.down[action] = false
	end
end

function InputController:bind()
	local A = Config.Actions
	local bindings = {
		{ action = A.left, keys = { Enum.KeyCode.Left, Enum.KeyCode.A }, gamepad = Enum.KeyCode.DPadLeft },
		{ action = A.right, keys = { Enum.KeyCode.Right, Enum.KeyCode.D }, gamepad = Enum.KeyCode.DPadRight },
		{ action = A.interact, keys = { Enum.KeyCode.F, Enum.KeyCode.Space }, gamepad = Enum.KeyCode.ButtonA },
		{ action = A.lantern, keys = { Enum.KeyCode.E, Enum.KeyCode.LeftShift }, gamepad = Enum.KeyCode.ButtonX },
		{ action = A.confirm, keys = { Enum.KeyCode.Return, Enum.KeyCode.KeypadEnter }, gamepad = Enum.KeyCode.ButtonA },
		{ action = A.back, keys = { Enum.KeyCode.Escape, Enum.KeyCode.Backspace }, gamepad = Enum.KeyCode.ButtonB },
	}

	for _, binding in ipairs(bindings) do
		ContextActionService:BindAction(binding.action, function(_, state)
			self:_press(binding.action, state)
			return Enum.ContextActionResult.Pass
		end, true, table.unpack(binding.keys))
	end

	-- Menu navigation also needs up/down, which the village never uses.
	ContextActionService:BindAction("TLL_Up", function(_, state)
		self:_press("up", state)
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Up, Enum.KeyCode.W, Enum.KeyCode.DPadUp)
	ContextActionService:BindAction("TLL_Down", function(_, state)
		self:_press("down", state)
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Down, Enum.KeyCode.S, Enum.KeyCode.DPadDown)

	self:buildTouchButtons()
end

-- On-screen controls for phones and tablets. They are plain buttons over the
-- stage, drawn at the same virtual-pixel scale as everything else.
function InputController:buildTouchButtons()
	if not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
		return
	end
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local layer = Instance.new("ScreenGui")
	layer.Name = "TLL_Touch"
	layer.IgnoreGuiInset = true
	layer.ResetOnSpawn = false
	layer.DisplayOrder = 20
	layer.Parent = playerGui

	local function button(name: string, action: string, xScale: number, label: string)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = label
		b.Font = Enum.Font.Code
		b.TextSize = 18
		b.TextColor3 = Config.Palette.parchment
		b.BackgroundColor3 = Config.Palette.panel
		b.BackgroundTransparency = 0.35
		b.BorderSizePixel = 0
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromScale(0.09, 0.13)
		b.Position = UDim2.fromScale(xScale, 0.86)
		b.Parent = layer
		b.MouseButton1Down:Connect(function()
			self:_press(action, Enum.UserInputState.Begin)
		end)
		b.MouseButton1Up:Connect(function()
			self:_press(action, Enum.UserInputState.End)
		end)
		b.TouchTap:Connect(function()
			self:_press(action, Enum.UserInputState.Begin)
			task.delay(0.06, function()
				self:_press(action, Enum.UserInputState.End)
			end)
		end)
		return b
	end

	local A = Config.Actions
	button("Left", A.left, 0.08, "<")
	button("Right", A.right, 0.2, ">")
	button("Interact", A.interact, 0.8, "F")
	button("Lantern", A.lantern, 0.92, "E")
end

return InputController
