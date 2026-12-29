--!strict
-- Tasks of Mira, one after another (Config/Story).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Story = require(ReplicatedStorage.Shared.Config.Story)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local Router = require(script.Parent.Router)

local StoryService = {}

local function owned(data: any): number
	local count = 0
	for _ in data.cars do
		count += 1
	end
	return count
end

-- Something that a task may count has happened.
function StoryService.progress(player: Player, kind: string, amount: number?)
	local data = DataService.get(player)
	local task = data and Story[data.story]
	if not data or not task or task.kind ~= kind then
		return
	end
	data.progress += amount or 1
	while task and data.progress >= task.count do
		data.story += 1
		data.progress = 0
		EconomyService.add(player, task.coins)
		Router.push(player, "story", { id = task.id, coins = task.coins })
		task = Story[data.story]
		-- A second car may have been bought long ago.
		if task and task.kind == "car" and owned(data) > 1 then
			data.progress = task.count
		end
	end
	DataService.mark(player, "story", "progress")
end

return StoryService
