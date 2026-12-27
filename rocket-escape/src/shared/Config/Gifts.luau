--!strict
-- Gifts for time in the game, new ones every day.
-- time: seconds of play today; minutes: coins the pets earn in this time; eggs: of the best level the player has reached;
-- boost: seconds of double income
export type Gift = { time: number, minutes: number?, gems: number?, rp: number?, eggs: number?, boost: number? }

local List: { Gift } = {
	{ time = 60, minutes = 4 },
	{ time = 180, gems = 5 },
	{ time = 360, eggs = 1 },
	{ time = 600, boost = 180 },
	{ time = 900, gems = 12 },
	{ time = 1200, minutes = 20 },
	{ time = 1800, eggs = 2 },
	{ time = 2700, rp = 40, gems = 20 },
	{ time = 3600, boost = 600, gems = 30 },
	{ time = 5400, eggs = 3, gems = 60 },
}

local Gifts = { List = List }

-- Seconds in the game today. gifts.time: earlier visits, gifts.since: server time when this visit began.
function Gifts.time(profile: any, now: number): number
	return profile.gifts.time + math.max(0, now - profile.gifts.since)
end

function Gifts.taken(profile: any, index: number): boolean
	return profile.gifts.taken[tostring(index)] == true
end

-- How many gifts wait, and the first one that is still to come (nil: no more today).
function Gifts.state(profile: any, now: number): (number, number?)
	local ready, next = 0, nil :: number?
	local time = Gifts.time(profile, now)
	for i, gift in List do
		if not Gifts.taken(profile, i) then
			if time >= gift.time then
				ready += 1
			elseif not next then
				next = i
			end
		end
	end
	return ready, next
end

return Gifts
