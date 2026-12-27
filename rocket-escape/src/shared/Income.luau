--!strict
-- Pets on the stands of a base and the coins they have earned.
-- profile.stands["3"] = { pet = uid, saved = coins, since = server time from which the coins are still to be counted }
-- Nothing ticks: the coins are counted when somebody looks. The server writes them down (PetService.settle)
-- before anything changes the income.
local Workspace = game:GetService("Workspace")
local Stats = require(script.Parent.Stats)

export type Stand = { pet: string, saved: number, since: number }

local Income = {}

function Income.now(): number
	return Workspace:GetServerTimeNow()
end

-- "Double income" is an event for the whole server.
function Income.event(): number
	return if Workspace:GetAttribute("EventId") == "DoubleCoins" then 2 else 1
end

-- Coins per second of one stand.
function Income.rate(profile: any, stand: Stand, event: number?): number
	return Stats.petIncome(profile, stand.pet) * (event or Income.event())
end

-- Coins that wait on a stand.
function Income.saved(profile: any, stand: Stand, now: number, event: number?): number
	local rate = Income.rate(profile, stand, event)
	local full = rate * Stats.awayTime(profile)
	return math.max(stand.saved, math.min(full, stand.saved + rate * math.max(0, now - stand.since)))
end

-- All stands together: coins per second.
function Income.perSecond(profile: any): number
	local total = 0
	for _, stand in profile.stands do
		total += Income.rate(profile, stand)
	end
	return total
end

-- Side rewards (events, daily gifts) are what the pets earn in this time.
function Income.earnings(profile: any, seconds: number): number
	return math.max(10, math.floor(Income.perSecond(profile) * seconds))
end

-- All stands together: coins that wait.
function Income.waiting(profile: any): number
	local total, now = 0, Income.now()
	for _, stand in profile.stands do
		total += math.floor(Income.saved(profile, stand, now))
	end
	return total
end

-- The stand of a pet; nil when it is in the bag.
function Income.slotOf(profile: any, uid: string): string?
	for slot, stand in profile.stands do
		if stand.pet == uid then
			return slot
		end
	end
	return nil
end

function Income.freeSlot(profile: any): string?
	for i = 1, Stats.stands(profile) do
		if not profile.stands[tostring(i)] then
			return tostring(i)
		end
	end
	return nil
end

-- The stand whose pet earns least.
function Income.weakest(profile: any): (string?, number)
	local slot: string? = nil
	local least = math.huge
	for i = 1, Stats.stands(profile) do
		local stand = profile.stands[tostring(i)]
		if stand then
			local income = Stats.petIncome(profile, stand.pet)
			if income < least then
				slot, least = tostring(i), income
			end
		end
	end
	return slot, least
end

return Income
