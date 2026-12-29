--!strict
-- What the pets in the yard of a base earn. profile.yard = list of uids.
-- The server pays every second (PetService), nobody has to collect anything.
local Workspace = game:GetService("Workspace")
local GameConfig = require(script.Parent.Config.GameConfig)
local Stats = require(script.Parent.Stats)

local Income = {}

function Income.now(): number
	return Workspace:GetServerTimeNow()
end

-- "Double income" is an event for the whole server.
function Income.event(): number
	return if Workspace:GetAttribute("EventId") == "DoubleCoins" then 2 else 1
end

-- Seconds left of the player's own boost (a gift).
function Income.boost(profile: any): number
	return math.max(0, profile.boost - Income.now())
end

-- Coins per second of one pet; with the event and the boost.
function Income.rate(profile: any, uid: string): number
	return Stats.petIncome(profile, uid) * Income.event() * (if Income.boost(profile) > 0 then GameConfig.BOOST_INCOME else 1)
end

-- All pets of the yard without the event and the boost.
function Income.usual(profile: any): number
	local total = 0
	for _, uid in profile.yard do
		total += Stats.petIncome(profile, uid)
	end
	return total
end

function Income.perSecond(profile: any): number
	return Income.usual(profile) * Income.event() * (if Income.boost(profile) > 0 then GameConfig.BOOST_INCOME else 1)
end

-- Side rewards (events, gifts) are what the pets earn in this time.
function Income.earnings(profile: any, seconds: number): number
	return math.max(10, math.floor(Income.usual(profile) * seconds))
end

function Income.inYard(profile: any, uid: string): boolean
	return table.find(profile.yard, uid) ~= nil
end

-- Free places in the yard.
function Income.room(profile: any): number
	return Stats.places(profile) - #profile.yard
end

-- The pet of the yard that earns least.
function Income.weakest(profile: any): (string?, number)
	local weakest: string? = nil
	local least = math.huge
	for _, uid in profile.yard do
		local income = Stats.petIncome(profile, uid)
		if income < least then
			weakest, least = uid, income
		end
	end
	return weakest, least
end

return Income
