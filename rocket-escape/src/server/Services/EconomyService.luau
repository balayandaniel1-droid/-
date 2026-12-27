--!strict
-- The only place that changes balances.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Income = require(ReplicatedStorage.Shared.Income)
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

-- Side rewards (events, daily gifts) are what the pets of the player earn in this time.
function EconomyService.earnings(player: Player, seconds: number): number
	local data = DataService.get(player)
	return if data then math.max(10, math.floor(Income.perSecond(data) * seconds)) else 0
end

function EconomyService.bump(player: Player, stat: string, amount: number?)
	local data = DataService.get(player)
	if data then
		data.stats[stat] += amount or 1
		DataService.mark(player, "stats")
	end
end

return EconomyService
