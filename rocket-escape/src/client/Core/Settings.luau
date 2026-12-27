--!strict
-- Settings of the player and the graphics quality that follows from them.
local UserInputService = game:GetService("UserInputService")
local State = require(script.Parent.State)

local Settings = {}

function Settings.get(name: string): any
	local data = State.data
	return data and data.settings[name]
end

function Settings.set(name: string, value: any)
	local data = State.data
	if not data or data.settings[name] == value then
		return
	end
	-- Applied at once; the server only stores it.
	data.settings[name] = value
	State.changed:fire({ settings = true })
	task.spawn(State.request, "setting", name, value)
end

-- true: fewer particles, no small decorations, no soft shadows.
function Settings.low(): boolean
	local quality = Settings.get("quality")
	if quality == "low" then
		return true
	elseif quality == "high" then
		return false
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function Settings.effects(): boolean
	return Settings.get("effects") ~= false
end

return Settings
