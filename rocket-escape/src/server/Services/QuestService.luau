--!strict
-- Story quests, daily quests, achievements, the daily reward and player settings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Quests = require(Shared.Config.Quests)
local Daily = require(Shared.Config.Daily)
local QuestProgress = require(Shared.QuestProgress)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local QuestService = {}

local function today(): number
	return os.time() // 86400
end

local function refreshDaily(player: Player, data: any)
	if data.quests.day == today() then
		return
	end
	data.quests.day = today()
	local pool = table.clone(Quests.Daily)
	local rng = Random.new(today() * 31 + player.UserId % 100000)
	local list = {}
	for _ = 1, Quests.DAILY_COUNT do
		local quest = table.remove(pool, rng:NextInteger(1, #pool)) :: any
		table.insert(list, { id = quest.id, from = QuestProgress.value(data, quest.stat), claimed = false })
	end
	data.quests.daily = list
	DataService.mark(player, "quests")
end

local function claim(player: Player, kind: string, id: string): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "badRequest"
	end
	refreshDaily(player, data)
	local quest = QuestProgress.find(kind, id)
	if not quest then
		return false, "badRequest"
	end
	local progress, claimed = QuestProgress.get(data, kind, quest)
	if progress == nil or claimed then
		return false, "owned"
	elseif progress < quest.goal then
		return false, "notDone"
	end
	-- Mark first, pay after: a repeated request cannot be paid twice.
	if kind == "Story" then
		data.quests.story += 1
	elseif kind == "Daily" then
		for _, entry in data.quests.daily do
			if entry.id == id then
				entry.claimed = true
			end
		end
	else
		data.quests.achievements[id] = true
	end
	DataService.mark(player, "quests")
	EconomyService.give(player, quest.reward)
	return true, quest.reward
end

local function claimDaily(player: Player): (boolean, any?)
	local data = DataService.get(player)
	local day = today()
	if not data or data.daily.day >= day then
		return false, "owned"
	end
	local streak = if data.daily.day == day - 1 then data.daily.streak % #Daily + 1 else 1
	data.daily = { day = day, streak = streak }
	DataService.mark(player, "daily")
	local entry = Daily[streak] :: any
	local reward = { gems = entry.gems, rp = entry.rp }
	if entry.minutes then
		reward.coins = EconomyService.earnings(player, entry.minutes * 60)
	end
	EconomyService.give(player, reward)
	return true, reward
end

local SETTINGS: { [string]: (any) -> boolean } = {
	music = function(v)
		return Router.valid(v, "number") and v >= 0 and v <= 1
	end,
	sounds = function(v)
		return Router.valid(v, "number") and v >= 0 and v <= 1
	end,
	bright = function(v)
		return Router.valid(v, "number") and v >= 0 and v <= 1
	end,
	effects = function(v)
		return type(v) == "boolean"
	end,
	shake = function(v)
		return type(v) == "boolean"
	end,
	quality = function(v)
		return v == "auto" or v == "low" or v == "high"
	end,
	lang = function(v)
		return v == "auto" or v == "en" or v == "ru"
	end,
}

local function setSetting(player: Player, name: string, value: any): (boolean, any?)
	local data = DataService.get(player)
	local check = SETTINGS[name]
	if not data or not check or not check(value) then
		return false, "badRequest"
	end
	data.settings[name] = value
	return true
end

function QuestService.start()
	DataService.onReady(function(player, data)
		refreshDaily(player, data)
	end)
	Router.on("claimQuest", { "string", "string" }, 0.2, claim)
	Router.on("claimDaily", {}, 0.5, claimDaily)
	Router.on("setting", { "string" }, 0, setSetting)
	Router.on("refreshQuests", {}, 5, function(player)
		local data = DataService.get(player)
		if data then
			refreshDaily(player, data)
		end
		return true
	end)
end

return QuestService
