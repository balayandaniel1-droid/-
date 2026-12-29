--!strict
-- Technical reports of the clients (errors, frames per second, screen size) for the developer.
-- DataStore GaleReports_v1, one entry for a visit; the key is a time, nothing tells who played.
local DataStoreService = game:GetService("DataStoreService")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local anonymous = require(ReplicatedStorage.Shared.Anonymous)
local Router = require(script.Parent.Router)

local STORE = "GaleReports_v1"
local MOST = 40 -- entries that one server may write

local ReportService = {}
local reports: { [Player]: any } = {}
local problems: { string } = {} -- errors of this server
local written = 0

local function number(value: any): number
	return if type(value) == "number" and value == value and math.abs(value) < 1e7 then math.round(value) else 0
end

local function numbers(value: any, count: number): { number }
	local list = {}
	for i = 1, count do
		list[i] = number(if type(value) == "table" then value[i] else nil)
	end
	return list
end

local function lines(value: any, count: number, length: number): { string }
	local list = {}
	for i = 1, count do
		local text = if type(value) == "table" then value[i] else nil
		-- Cut in the middle of a letter the text could not be stored.
		if type(text) ~= "string" or not utf8.len(text) then
			break
		end
		list[i] = if #text <= length then text else string.sub(text, 1, (utf8.offset(text, 0, length) or 1) - 1)
	end
	return list
end

-- Only known fields of known sizes come from a client.
local function clean(data: any): any
	local fps = if type(data.fps) == "table" then data.fps else {}
	return {
		screen = numbers(data.screen, 5),
		touch = data.touch == true,
		low = data.low == true,
		memory = number(data.memory),
		seconds = number(data.seconds),
		walk = numbers(fps.walk, 3), -- average, least, seconds
		drive = numbers(fps.drive, 3),
		steps = lines(data.steps, 40, 40),
		errors = lines(data.errors, 12, 200),
	}
end

local function write(player: Player)
	local report = reports[player]
	reports[player] = nil
	if not report or written >= MOST then
		return
	end
	written += 1
	report.server = table.clone(problems)
	local ok, err = pcall(function()
		DataStoreService:GetDataStore(STORE):SetAsync(`{os.date("!%Y%m%d-%H%M%S")}-{math.random(100, 999)}`, report)
	end)
	if not ok then
		warn(`[Report] {err}`)
	end
end

function ReportService.start()
	Router.on("report", { "table" }, 5, function(player, data)
		reports[player] = clean(data)
		return true
	end)
	LogService.MessageOut:Connect(function(text, kind)
		if kind == Enum.MessageType.MessageError and #problems < 12 and utf8.len(text) then
			table.insert(problems, lines({ anonymous(text) }, 1, 200)[1])
		end
	end)
	Players.PlayerRemoving:Connect(write)
	game:BindToClose(function()
		for player in table.clone(reports) do
			write(player)
		end
	end)
end

return ReportService
