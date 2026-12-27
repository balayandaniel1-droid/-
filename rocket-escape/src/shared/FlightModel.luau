--!strict
-- Deterministic flight simulation with a fixed step. The client runs it to fly smoothly,
-- the server runs the same code to compute the result, so the client never reports a distance.
local GameConfig = require(script.Parent.Config.GameConfig)

export type State = {
	stats: any,
	step: number,
	v: number, -- m/s
	fuel: number, -- seconds left
	m: number, -- metres flown
	s: number, -- studs flown along the course
	boost: number,
	shield: number,
	coins: number,
	gems: number,
	research: number,
	count: { [string]: number },
	done: boolean,
}

local FlightModel = {}
local DT = GameConfig.FLIGHT_STEP
FlightModel.DT = DT

local MAX_STEPS = math.floor(GameConfig.FLIGHT_MAX_TIME / DT)
local BOOST_TIME, BOOST_SPEED = 2.2, 1.65

function FlightModel.new(stats: any, quality: number?): State
	-- quality: 0 normal start, 1 perfect start
	return {
		stats = stats,
		step = 0,
		v = stats.speed * math.min(stats.start + 0.2 * (quality or 0), 1),
		fuel = stats.fuel,
		m = 0,
		s = 0,
		boost = if quality == 1 then 1 else 0,
		shield = stats.shield,
		coins = 0,
		gems = 0,
		research = 0,
		count = {},
		done = false,
	}
end

-- Course speed in studs per second: what the player sees, always comfortable to steer.
function FlightModel.courseSpeed(state: State): number
	return 60 + 90 * math.min(state.v / state.stats.speed, 1.75)
end

function FlightModel.advance(state: State)
	if state.done then
		return
	end
	local stats = state.stats
	if state.fuel > 0 then
		state.fuel = math.max(0, state.fuel - stats.burn * DT)
		local target = stats.speed * (if state.boost > 0 then BOOST_SPEED else 1)
		if state.v < target then
			state.v = math.min(target, state.v + stats.power * stats.speed * (1.15 - state.v / target) * (if state.boost > 0 then 2 else 1) * DT)
		else
			state.v += (target - state.v) * 1.5 * DT
		end
	else
		state.v -= state.v * 0.95 * DT
		if state.v < stats.speed * 0.14 then
			state.done = true
		end
	end
	state.boost = math.max(0, state.boost - DT)
	state.m += state.v * DT
	state.s += FlightModel.courseSpeed(state) * DT
	state.step += 1
	if state.step >= MAX_STEPS then
		state.done = true
	end
end

function FlightModel.runTo(state: State, step: number)
	while state.step < step and not state.done do
		FlightModel.advance(state)
	end
end

-- Applies an item of the course. Returns false when a shield absorbed the hit.
function FlightModel.apply(state: State, kind: string): boolean
	local stats = state.stats
	state.count[kind] = (state.count[kind] or 0) + 1
	if kind == "coin" then
		state.coins += 1
	elseif kind == "cloud" then
		state.coins += 15
	elseif kind == "ring" then
		state.boost = math.max(state.boost, 0.5)
	elseif kind == "orb" then
		state.fuel = math.min(stats.fuel, state.fuel + stats.fuel * 0.07 * stats.orb)
	elseif kind == "booster" then
		state.boost = math.max(state.boost, BOOST_TIME * stats.boost)
	elseif kind == "gem" then
		state.gems += 1
	elseif kind == "artifact" then
		state.research += 8
	elseif kind == "rock" then
		if state.shield > 0 then
			state.shield -= 1
			return false
		end
		state.v *= 0.45
		state.fuel = math.max(0, state.fuel - stats.fuel * 0.05)
		state.boost = 0
	end
	return true
end

function FlightModel.ringBonus(state: State): number
	return math.min((state.count.ring or 0) * GameConfig.RING_BONUS, GameConfig.RING_BONUS_MAX)
end

-- multiplier: world, event and group bonuses multiplied together.
function FlightModel.reward(state: State, multiplier: number): { coins: number, gems: number, rp: number }
	local stats = state.stats
	local base = state.m * GameConfig.COINS_PER_METER + state.coins * stats.speed * GameConfig.COIN_VALUE
	local depth = math.max(0, math.floor(math.log10(math.max(state.m, 1) / 300)))
	return {
		coins = math.floor(base * stats.coins * (1 + FlightModel.ringBonus(state)) * multiplier),
		gems = math.floor(state.gems * stats.gems + 0.5),
		rp = math.floor((state.research + depth) * stats.research + 0.5),
	}
end

return FlightModel
