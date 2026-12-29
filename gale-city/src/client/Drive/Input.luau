--!strict
-- What the driver wants: keys, gamepad or the buttons on the screen (UI/DriveHud writes into Input.touch).
local UserInputService = game:GetService("UserInputService")
local Drive = require(game:GetService("ReplicatedStorage").Shared.Drive)

local Input = {
	touch = { left = false, right = false, gas = false, brake = false, drift = false },
}

local function down(...: Enum.KeyCode): boolean
	for _, key in { ... } do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	return false
end

function Input.read(): Drive.Input
	local K, t = Enum.KeyCode, Input.touch
	local steer, gas, brake, drift = 0, 0, 0, false
	if t.left or down(K.A, K.Left) then
		steer -= 1
	end
	if t.right or down(K.D, K.Right) then
		steer += 1
	end
	if t.gas or down(K.W, K.Up) then
		gas = 1
	end
	if t.brake or down(K.S, K.Down) then
		brake = 1
	end
	drift = t.drift or down(K.Space, K.LeftShift)
	if UserInputService.GamepadEnabled then
		for _, state in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if state.KeyCode == K.Thumbstick1 and math.abs(state.Position.X) > 0.15 then
				steer = math.clamp(steer + state.Position.X, -1, 1)
			elseif state.KeyCode == K.ButtonR2 then
				gas = math.max(gas, state.Position.Z)
			elseif state.KeyCode == K.ButtonL2 then
				brake = math.max(brake, state.Position.Z)
			end
		end
		drift = drift or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, K.ButtonA)
	end
	return { gas = gas, brake = brake, steer = steer, drift = drift }
end

function Input.release()
	local t = Input.touch
	t.left, t.right, t.gas, t.brake, t.drift = false, false, false, false, false
end

return Input
