--!strict
-- The only place that changes balances.
local DataService = require(script.Parent.DataService)

export type Currency = "coins" | "gems" | "rp"
local EconomyService = {}
local MAX = 1e15

function EconomyService.add(player: Player, currency: string, amount: number)
	local data = DataService.get(player)
	amount = math.floor(amount)
	if not data or amount <= 0 or amount ~= amount or type(data[currency]) ~= "number" then
		return
	end
	data[currency] = math.min(MAX, data[currency] + amount)
	DataService.mark(player, currency)
	if currency == "coins" then
		data.stats.coinsEarned += amount
		DataService.mark(player, "stats")
	end
end

function EconomyService.spend(player: Player, currency: string, amount: number): boolean
	local data = DataService.get(player)
	if not data or amount < 0 or type(data[currency]) ~= "number" or data[currency] < amount then
		return false
	end
	data[currency] -= amount
	DataService.mark(player, currency)
	return true
end

-- reward = { coins = 10, gems = 1, rp = 5 }
function EconomyService.give(player: Player, reward: { [string]: number })
	for currency, amount in reward do
		EconomyService.add(player, currency, amount)
	end
end

-- Side rewards (events, dailies) scale with what the player earns in one flight.
function EconomyService.flightShare(player: Player, share: number): number
	local data = DataService.get(player)
	return if data then math.max(10, math.floor(data.stats.flightCoins * share)) else 0
end

function EconomyService.bump(player: Player, stat: string, amount: number?)
	local data = DataService.get(player)
	if data then
		data.stats[stat] += amount or 1
		DataService.mark(player, "stats")
	end
end

return EconomyService
