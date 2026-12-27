--!strict
-- A flight goes straight up by itself. The server draws a plan (how high, which boosts, which egg),
-- the client plays it: both get the same timing from here.
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)
local Eggs = require(Config.Eggs)
local Worlds = require(Config.Worlds)

export type Plan = {
	height: number, -- metres
	boosts: { number }, -- moments of the boosts as shares of the time
	egg: string, -- egg of the highest level
	eggs: number,
	seed: number, -- for the scenery
}

-- Where the rocket is at a moment of the flight.
export type Point = {
	s: number, -- studs of the way the player sees
	levels: number, -- 2.5 = half way through the third level
	speed: number, -- studs per second
	boost: number, -- 0 .. 1
	burning: boolean,
}

export type Curve = { time: number, length: number, levels: number, points: { Point }, boosts: { number } }

local FlightModel = {}
FlightModel.LIFTOFF = 2.8 -- seconds of the lift-off scene on the pad
FlightModel.LANDING = 2.6 -- seconds of the landing scene

local SAMPLES = 30 -- points of a curve per second
local BOOST_TIME = 1.5
local LEVELS = #Eggs.List

-- Position among the levels: the way inside a level is counted in shares, so far worlds are not longer than near ones.
function FlightModel.levels(height: number): number
	local egg = Eggs.at(height)
	local top = Eggs.top(egg)
	if height >= Worlds.TOP then
		return LEVELS + math.log(height / Worlds.TOP) / math.log(1.44)
	elseif egg.index == 1 then
		return height / top
	end
	return egg.index - 1 + math.log(height / egg.from) / math.log(top / egg.from)
end

function FlightModel.height(levels: number): number
	if levels >= LEVELS then
		return Worlds.TOP * 1.44 ^ (levels - LEVELS)
	end
	local egg = Eggs.List[math.max(1, math.floor(levels) + 1)]
	local top, share = Eggs.top(egg), math.max(0, levels) % 1
	return if egg.index == 1 then top * share else egg.from * (top / egg.from) ^ share
end

-- Seconds from the end of the lift-off scene to the top.
function FlightModel.time(height: number): number
	local levels = FlightModel.levels(height)
	return 6.5 + 8 * levels / (levels + 20)
end

-- A long flight rushes through the worlds the player knows well and takes its time for the last ones.
-- levels: of the whole flight; share: of the way, 0 .. 1. Returns the levels passed until then.
local KNOWN, LAST = 0.3, 18
function FlightModel.passed(levels: number, share: number): number
	local early = levels - LAST
	if early <= LAST * KNOWN / (1 - KNOWN) then
		return levels * share
	end
	return if share < KNOWN then early * share / KNOWN else early + LAST * (share - KNOWN) / (1 - KNOWN)
end

-- The opposite: at which share of the way a level begins; more than 1 when the flight ends before it.
function FlightModel.share(levels: number, level: number): number
	local early = levels - LAST
	if early <= LAST * KNOWN / (1 - KNOWN) then
		return level / levels
	end
	return if level < early then KNOWN * level / early else KNOWN + (1 - KNOWN) * (level - early) / LAST
end

-- height: usual height of the rocket; steady: the first flight has no surprises.
function FlightModel.draw(height: number, boostChance: number, rng: Random, steady: boolean?): (number, { number })
	if steady then
		return height, {}
	end
	local boosts = {}
	if rng:NextNumber() < boostChance then
		table.insert(boosts, rng:NextNumber(0.28, 0.42))
		if rng:NextNumber() < GameConfig.BOOSTS[2] then
			table.insert(boosts, rng:NextNumber(0.58, 0.68))
		end
	end
	local spread = rng:NextNumber(-GameConfig.HEIGHT_SPREAD, GameConfig.HEIGHT_SPREAD)
	return height * (1 + spread) * (1 + GameConfig.BOOST_HEIGHT) ^ #boosts, boosts
end

-- The whole flight as a table of points: starts fast, cruises, jumps with every boost, slows down when the fuel is gone.
function FlightModel.curve(plan: Plan): Curve
	local time, levels = FlightModel.time(plan.height), FlightModel.levels(plan.height)
	local cruise = 135 + 110 * levels / (levels + 20)
	local points: { Point } = {}
	local s, n = 0, math.ceil(time * SAMPLES)
	for i = 0, n do
		local t = time * i / n
		local boost = 0
		for _, moment in plan.boosts do
			local x = (t - moment * time) / BOOST_TIME
			if x > 0 and x < 1 then
				boost = math.max(boost, math.min(1, x * 6, (1 - x) * 3))
			end
		end
		local rise = math.min(1, 0.3 + t / 1.6)
		local left = math.max(0, time - t) / 1.5 -- the engine stops 1.5 seconds before the top
		local speed = cruise * rise * (1 + 0.8 * boost) * (if left < 1 then 0.08 + 0.92 * left ^ 1.3 else 1)
		if i > 0 then
			s += (points[i].speed + speed) / 2 * time / n
		end
		table.insert(points, { s = s, levels = 0, speed = speed, boost = boost, burning = left >= 1 })
	end
	for _, point in points do
		point.levels = FlightModel.passed(levels, point.s / s)
	end
	return { time = time, length = s, levels = levels, points = points, boosts = plan.boosts }
end

function FlightModel.at(curve: Curve, t: number): Point
	local n = #curve.points - 1
	local x = math.clamp(t / curve.time, 0, 1) * n
	local i = math.min(math.floor(x), n - 1)
	local a, b, k = curve.points[i + 1], curve.points[i + 2], x - i
	return {
		s = a.s + (b.s - a.s) * k,
		levels = a.levels + (b.levels - a.levels) * k,
		speed = a.speed + (b.speed - a.speed) * k,
		boost = a.boost + (b.boost - a.boost) * k,
		burning = a.burning,
	}
end

return FlightModel
