--!strict
-- Pays rewards of quests, gifts, days and flights: { coins, gems, rp, minutes, eggs, boost }, see Config/Quests.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Income = require(Shared.Income)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local PetService = require(script.Parent.PetService)

local RewardService = {}

-- Returns what the player has got, for the messages on the screen.
function RewardService.pay(player: Player, reward: { [string]: any }): { [string]: any }
	local data = DataService.get(player)
	if not data then
		return {}
	end
	local got: { [string]: any } = { coins = reward.coins, gems = reward.gems, rp = reward.rp }
	if reward.minutes then
		got.coins = (reward.coins or 0) + EconomyService.earnings(player, reward.minutes * 60)
	end
	EconomyService.give(player, got)
	if reward.eggs then
		got.egg, got.eggs = Eggs.at(data.stats.bestDistance).id, reward.eggs
		PetService.addEggs(player, got.egg, reward.eggs)
	end
	if reward.boost then
		got.boost = reward.boost
		data.boost = math.max(Income.now(), data.boost) + reward.boost
		DataService.mark(player, "boost")
	end
	return got
end

return RewardService
