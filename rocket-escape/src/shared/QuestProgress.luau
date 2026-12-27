--!strict
-- Quest progress, the same for the server check and for the progress bar.
local Quests = require(script.Parent.Config.Quests)

local QuestProgress = {}

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

local SPECIAL: { [string]: (any) -> number } = {
	rocketsOwned = function(data)
		return count(data.rockets)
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
	stands = function(data)
		return count(data.stands)
	end,
	found = function(data)
		return count(data.found)
	end,
}

function QuestProgress.value(data: any, stat: string): number
	local special = SPECIAL[stat]
	return if special then special(data) else data.stats[stat] or 0
end

function QuestProgress.find(kind: string, id: string): Quests.Quest?
	local list = if kind == "Story" then Quests.Story elseif kind == "Daily" then Quests.Daily elseif kind == "Achievements" then Quests.Achievements else nil
	for _, quest in list or {} do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

-- Returns progress and whether the reward is taken; nil when the quest is not active.
function QuestProgress.get(data: any, kind: string, quest: Quests.Quest): (number?, boolean)
	local value = QuestProgress.value(data, quest.stat)
	if kind == "Story" then
		local index = table.find(Quests.Story, quest)
		if index ~= data.quests.story then
			return nil, index ~= nil and index < data.quests.story
		end
		return value, false
	elseif kind == "Daily" then
		for _, entry in data.quests.daily do
			if entry.id == quest.id then
				return math.max(0, value - entry.from), entry.claimed
			end
		end
		return nil, false
	end
	return value, data.quests.achievements[quest.id] == true
end

-- How many rewards are waiting: the red badge on the button.
function QuestProgress.ready(data: any): number
	local n = 0
	for _, kind in { "Story", "Daily", "Achievements" } do
		for _, quest in (Quests :: any)[kind] do
			local progress, claimed = QuestProgress.get(data, kind, quest)
			if progress and not claimed and progress >= quest.goal then
				n += 1
			end
		end
	end
	return n
end

return QuestProgress
