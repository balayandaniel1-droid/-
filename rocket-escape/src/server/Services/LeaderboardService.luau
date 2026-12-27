--!strict
-- Global tables in OrderedDataStore, shown on the boards of the spaceport and in the window.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rockets = require(ReplicatedStorage.Shared.Config.Rockets)
local Rarity = require(ReplicatedStorage.Shared.Config.Rarity)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)

local LeaderboardService = {}
local PERIOD, TOP = 120, 20
local EPIC = table.find(Rarity.Order, "Epic") :: number

local BOARDS: { [string]: (any) -> number } = {
	Distance = function(data)
		return data.stats.bestDistance
	end,
	Launches = function(data)
		return data.stats.launches
	end,
	Coins = function(data)
		return data.stats.coinsEarned
	end,
	Rebirths = function(data)
		return data.rebirths
	end,
	RareRockets = function(data)
		local n = 0
		for id in data.rockets do
			local rocket = Rockets.ById[id]
			if rocket and (table.find(Rarity.Order, rocket.rarity) or 0) >= EPIC then
				n += 1
			end
		end
		return n
	end,
}

local stores: { [string]: OrderedDataStore } = {}
local tables: { [string]: { any } } = {}
local names: { [number]: string } = {}
local sent: { [string]: number } = {}

local function nameOf(userId: number): string
	if not names[userId] then
		local player = Players:GetPlayerByUserId(userId)
		local ok, name = pcall(function()
			return if player then player.DisplayName else Players:GetNameFromUserIdAsync(userId)
		end)
		if not ok then
			return "?"
		end
		names[userId] = name
	end
	return names[userId]
end

local function submit(player: Player, data: any)
	if player.UserId <= 0 then
		return
	end
	for board, value in BOARDS do
		local store = stores[board]
		local score = math.floor(value(data))
		local cacheKey = board .. player.UserId
		if store and score > 0 and sent[cacheKey] ~= score then
			local ok, err = pcall(function()
				store:SetAsync(tostring(player.UserId), score)
			end)
			if ok then
				sent[cacheKey] = score
			else
				warn(`[Boards] {board}: {err}`)
			end
		end
	end
end

local function refresh()
	for board in BOARDS do
		local store = stores[board]
		local rows = {}
		local ok = store ~= nil
			and pcall(function()
				for _, entry in store:GetSortedAsync(false, TOP):GetCurrentPage() do
					local userId = tonumber(entry.key)
					if userId then
						table.insert(rows, { user = userId, name = nameOf(userId), value = entry.value })
					end
				end
			end)
		if not ok or #rows == 0 then
			-- No access or an empty table: rank the players of this server.
			table.clear(rows)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data then
					table.insert(rows, { user = player.UserId, name = player.DisplayName, value = math.floor(BOARDS[board](data)) })
				end
			end
			table.sort(rows, function(a: any, b: any): boolean
				return a.value > b.value
			end)
		end
		tables[board] = rows
	end
	Router.pushAll("boards", tables)
end

function LeaderboardService.start()
	for board in BOARDS do
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore("Board_" .. board .. "_v1")
		end)
		if ok then
			stores[board] = store
		end
	end
	DataService.onLeave(submit)
	Router.on("boards", {}, 2, function()
		return true, tables
	end)
	task.spawn(function()
		task.wait(5)
		while true do
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data then
					submit(player, data)
				end
			end
			refresh()
			task.wait(PERIOD)
		end
	end)
end

return LeaderboardService
