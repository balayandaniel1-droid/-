--!strict
-- Steering for keyboard, gamepad and touch. Controls.read() returns a vector no longer than 1.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Controls = {}
local connections: { RBXScriptConnection } = {}
local stick = Vector2.zero
local touch: InputObject? = nil
local origin = Vector2.zero
local drag = Vector2.zero

local KEYS: { [Enum.KeyCode]: Vector2 } = {
	[Enum.KeyCode.W] = Vector2.new(0, 1),
	[Enum.KeyCode.Up] = Vector2.new(0, 1),
	[Enum.KeyCode.S] = Vector2.new(0, -1),
	[Enum.KeyCode.Down] = Vector2.new(0, -1),
	[Enum.KeyCode.A] = Vector2.new(-1, 0),
	[Enum.KeyCode.Left] = Vector2.new(-1, 0),
	[Enum.KeyCode.D] = Vector2.new(1, 0),
	[Enum.KeyCode.Right] = Vector2.new(1, 0),
}
local DEAD_ZONE = 0.15
local DRAG_PIXELS = 60

local function limit(v: Vector2): Vector2
	return if v.Magnitude > 1 then v.Unit else v
end

function Controls.read(): Vector2
	local sum = Vector2.zero
	if not UserInputService:GetFocusedTextBox() then
		for key, direction in KEYS do
			if UserInputService:IsKeyDown(key) then
				sum += direction
			end
		end
	end
	return limit(limit(sum) + stick + drag)
end

-- Where the finger went down and where it is now, for the on-screen joystick.
function Controls.touchPoint(): (Vector2?, Vector2)
	return if touch then origin else nil, drag
end

function Controls.enable()
	Controls.disable()
	GuiService.TouchControlsEnabled = false
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType == Enum.UserInputType.Touch and not processed and not touch then
				touch = input
				origin = Vector2.new(input.Position.X, input.Position.Y)
				drag = Vector2.zero
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputChanged:Connect(function(input)
			if input == touch then
				local delta = Vector2.new(input.Position.X, input.Position.Y) - origin
				drag = limit(Vector2.new(delta.X, -delta.Y) / DRAG_PIXELS)
			elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
				local value = Vector2.new(input.Position.X, input.Position.Y)
				stick = if value.Magnitude > DEAD_ZONE then value else Vector2.zero
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input)
			if input == touch then
				touch = nil
				drag = Vector2.zero
			end
		end)
	)
end

function Controls.disable()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	touch, stick, drag = nil, Vector2.zero, Vector2.zero
	GuiService.TouchControlsEnabled = true
end

return Controls
