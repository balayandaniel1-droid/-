--!strict
-- The only place that changes the coins and the counters of a player.
local DataService = require(script.Parent.DataService)

local EconomyService = {}
local MAX = 1e12

function EconomyService.add(player: Player, amount: number)
	local data = DataService.get(player)
	amount = math.floor(amount)
	if data and amount > 0 then
		data.coins = math.min(MAX, data.coins + amount)
		data.stats.earned += amount
		DataService.mark(player, "coins", "stats")
	end
end

function EconomyService.spend(player: Player, amount: number): boolean
	local data = DataService.get(player)
	if not data or amount < 0 or data.coins < amount then
		return false
	end
	data.coins -= amount
	DataService.mark(player, "coins")
	return true
end

function EconomyService.bump(player: Player, stat: string, amount: number?)
	local data = DataService.get(player)
	if data then
		data.stats[stat] += amount or 1
		DataService.mark(player, "stats")
	end
end

return EconomyService
