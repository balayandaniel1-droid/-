--!strict
-- Technical report for the developer: errors, frames per second, size of the screen, how far the visit went.
-- Nothing in it tells who plays: names of players are cut out of the errors.
local GuiService = game:GetService("GuiService")
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StatsService = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local anonymous = require(ReplicatedStorage.Shared.Anonymous)
local Settings = require(script.Parent.Settings)

local INTERVAL, MOST_STEPS, MOST_ERRORS = 20, 40, 12

local Report = {}
local began = os.clock()
local phase = "base"
local steps: { string } = {}
local errors: { string } = {}
local known: { [string]: boolean } = {}
local frames: { [string]: { sum: number, count: number, least: number } } = {}
local fresh = false

-- A step of the visit with its time: "12 countdown".
function Report.step(name: string)
	if #steps < MOST_STEPS then
		table.insert(steps, `{math.round(os.clock() - began)} {name}`)
		fresh = true
	end
end

-- phase: "base" or "flight", frames are counted for each.
function Report.phase(name: string)
	phase = name
end

local function problem(text: string)
	local line = string.sub(anonymous(text), 1, 180)
	if not known[line] and #errors < MOST_ERRORS then
		known[line] = true
		table.insert(errors, line)
		fresh = true
	end
end

local function send()
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.zero
	local free = GuiService.TopbarInset -- the part of the top row without the buttons of Roblox
	local fps = {}
	for name, entry in frames do
		fps[name] = { math.round(entry.sum / entry.count), math.round(entry.least), entry.count }
	end
	fresh = false
	-- The player is not told about a refused report.
	pcall(function()
		Net.Request:InvokeServer("report", {
			screen = { math.round(size.X), math.round(size.Y), math.round(free.Min.X), math.round(free.Max.X), math.round(free.Max.Y) },
			touch = UserInputService.TouchEnabled,
			low = Settings.low(),
			memory = math.round(StatsService:GetTotalMemoryUsageMb()),
			seconds = math.round(os.clock() - began),
			fps = fps,
			steps = steps,
			errors = errors,
		})
	end)
end

function Report.start()
	LogService.MessageOut:Connect(function(text, kind)
		if kind == Enum.MessageType.MessageError or (kind == Enum.MessageType.MessageWarning and string.find(text, "[Client]", 1, true)) then
			problem(text)
		end
	end)
	Settings.second:connect(function(fps)
		local entry = frames[phase]
		if not entry then
			entry = { sum = 0, count = 0, least = math.huge }
			frames[phase] = entry
		end
		entry.sum += fps
		entry.count += 1
		entry.least = math.min(entry.least, fps)
		fresh = fresh or entry.count % 15 == 0
	end)
	task.spawn(function()
		while true do
			task.wait(INTERVAL)
			if fresh then
				send()
			end
		end
	end)
end

return Report
