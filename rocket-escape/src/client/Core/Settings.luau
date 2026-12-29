--!strict
-- Settings of the player and the graphics quality that follows from them.
local RunService = game:GetService("RunService")
local Signal = require(script.Parent.Signal)
local State = require(script.Parent.State)

local Settings = {
	second = Signal.new(), -- fired every second with the number of frames in it
}

local SLOW, PATIENCE = 28, 5 -- frames per second that are too few, seconds of it before the graphics are lowered
local lowered = false -- "auto" has switched to low graphics
local bad = -5 -- slow seconds; the first ones after the start do not count

function Settings.get(name: string): any
	local data = State.data
	return data and data.settings[name]
end

function Settings.set(name: string, value: any)
	local data = State.data
	if not data or data.settings[name] == value then
		return
	end
	if name == "quality" then
		lowered, bad = false, 0
	end
	-- Applied at once; the server only stores it.
	data.settings[name] = value
	State.changed:fire({ settings = true })
	task.spawn(State.request, "setting", name, value)
end

-- true: fewer particles, no small decorations, no soft shadows.
-- "auto" begins with the full picture and gives it up only if the device cannot keep up.
function Settings.low(): boolean
	local quality = Settings.get("quality")
	return quality == "low" or (quality ~= "high" and lowered)
end

function Settings.effects(): boolean
	return Settings.get("effects") ~= false
end

-- Counts frames; called when everything is loaded.
function Settings.watch()
	local frames, since = 0, os.clock()
	RunService.PreRender:Connect(function()
		frames += 1
		local passed = os.clock() - since
		if passed < 1 then
			return
		end
		local fps = frames / passed
		frames, since = 0, os.clock()
		if passed > 2 then
			return -- the game was in the background
		end
		Settings.second:fire(fps)
		bad = if fps < SLOW then bad + 1 else math.max(bad - 1, 0)
		if bad >= PATIENCE and not Settings.low() then
			lowered = Settings.get("quality") ~= "high"
			if lowered then
				State.changed:fire({ settings = true })
			end
		end
	end)
end

return Settings
