--!strict
-- Quest progress, the same for the server check and for the progress bar.
local Quests = require(script.Parent.Config.Quests)
local Worlds = require(script.Parent.Config.Worlds)

type Quest = Quests.Quest
local QuestProgress = { KINDS = { "Story", "Contracts", "Daily", "Achievements" } }

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

local SPECIAL: { [string]: (any) -> number } = {
	rocketsOwned = function(data)
		return count(data.fleet)
	end,
	worldsOpen = function(data)
		return count(data.worlds)
	end,
	relics = function(data)
		return count(data.relics)
	end,
	rebirths = function(data)
		return data.rebirths
	end,
	yard = function(data)
		return #data.yard
	end,
	found = function(data)
		return count(data.found)
	end,
	firstStar = function(data)
		return if data.stats.bestDistance >= Worlds.TOP then 1 else 0
	end,
	dailyDone = function(data)
		local n = 0
		for _, entry in data.quests.daily do
			n += if entry.claimed then 1 else 0
		end
		return n
	end,
}

function QuestProgress.value(data: any, stat: string): number
	local special = SPECIAL[stat]
	return if special then special(data) else data.stats[stat] or 0
end

-- The quests that this player can work on now; of the story also the next ones, still closed.
function QuestProgress.list(data: any, kind: string): { Quest }
	local list: { Quest } = {}
	if kind == "Story" then
		local story = data.quests.story
		for i = story, math.min(story + 4, #Quests.Story) do
			table.insert(list, Quests.Story[i])
		end
	elseif kind == "Contracts" then
		for _, entry in data.quests.contracts do
			local quest = Quests.contract(entry)
			if quest then
				table.insert(list, quest)
			end
		end
	elseif kind == "Daily" then
		table.insert(list, Quests.Chest)
		for _, entry in data.quests.daily do
			for _, quest in Quests.Daily do
				if quest.id == entry.id then
					table.insert(list, quest)
				end
			end
		end
	elseif kind == "Achievements" then
		return Quests.Achievements
	end
	return list
end

function QuestProgress.find(data: any, kind: string, id: string): Quest?
	for _, quest in QuestProgress.list(data, kind) do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

-- Returns progress and whether the reward is taken; nil when the quest is not open yet.
function QuestProgress.get(data: any, kind: string, quest: Quest): (number?, boolean)
	local value = QuestProgress.value(data, quest.stat)
	if kind == "Story" then
		return if Quests.Story[data.quests.story] == quest then value else nil, false
	elseif kind == "Contracts" then
		for _, entry in data.quests.contracts do
			if entry.id == quest.id then
				return math.max(0, value - entry.from), false
			end
		end
		return nil, false
	elseif kind == "Daily" then
		if quest == Quests.Chest then
			return value, data.quests.chest
		end
		for _, entry in data.quests.daily do
			if entry.id == quest.id then
				return math.max(0, value - entry.from), entry.claimed
			end
		end
		return nil, false
	end
	return value, data.quests.achievements[quest.id] == true
end

-- The quests whose rewards are waiting; their number is the red badge on the button.
function QuestProgress.ready(data: any): { Quest }
	local ready = {}
	for _, kind in QuestProgress.KINDS do
		for _, quest in QuestProgress.list(data, kind) do
			local progress, claimed = QuestProgress.get(data, kind, quest)
			if progress and not claimed and progress >= quest.goal then
				table.insert(ready, quest)
			end
		end
	end
	return ready
end

return QuestProgress
