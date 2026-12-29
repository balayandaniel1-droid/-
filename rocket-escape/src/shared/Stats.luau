--!strict
-- The one place that turns a profile into numbers: how high the rocket flies, how lucky the player is,
-- what the pets earn. The server works with them, the client only shows them.
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)
local Rockets = require(Config.Rockets)
local Upgrades = require(Config.Upgrades)
local Pets = require(Config.Pets)
local Tech = require(Config.Tech)
local Rebirth = require(Config.Rebirth)
local Base = require(Config.Base)
local Enchants = require(Config.Enchants)

export type Flight = {
	speed: number, -- m/s
	fuel: number, -- seconds
	power: number, -- share of the thrust that works
	height: number, -- metres of a usual flight: speed x fuel x power
}

local Stats = {}

-- Everything the research gives to one stat.
local function tech(profile: any, kind: string): number
	local total = 0
	for id in profile.tech do
		local node = Tech.ById[id]
		if node then
			total += node.effect[kind] or 0
		end
	end
	return total
end

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

function Stats.level(profile: any, id: string): number
	return profile.upgrades[id] or 0
end

function Stats.upgradeFactor(profile: any, id: string): number
	return Stats.level(profile, id) * Upgrades.ById[id].perLevel
end

function Stats.flight(profile: any, rocketId: string?): Flight
	local rocket = Rockets.ById[rocketId or profile.rocket] or Rockets.List[1]
	local speed = rocket.speed * (1 + Stats.upgradeFactor(profile, "speed"))
	local fuel = rocket.fuel * (1 + Stats.upgradeFactor(profile, "fuel"))
	local power = rocket.power * (1 + Stats.upgradeFactor(profile, "power"))
	return { speed = speed, fuel = fuel, power = power, height = speed * fuel * power * (1 + tech(profile, "height")) }
end

-- 0.35 = +35 % for rare pets, see Eggs.chances.
function Stats.luck(profile: any, rocketId: string?): number
	local rocket = Rockets.ById[rocketId or profile.rocket] or Rockets.List[1]
	return rocket.luck + Stats.upgradeFactor(profile, "luck") + tech(profile, "luck")
end

-- Chance that a flight brings two eggs.
function Stats.twin(profile: any): number
	return Stats.upgradeFactor(profile, "twin") + tech(profile, "twin")
end

function Stats.boostChance(profile: any): number
	return GameConfig.BOOSTS[1] + tech(profile, "boost")
end

-- Gems for every flight.
function Stats.flightGems(profile: any): number
	return tech(profile, "gems")
end

-- Multiplier of what all pets earn, without events.
function Stats.incomeFactor(profile: any): number
	return (1 + Stats.upgradeFactor(profile, "income"))
		* (1 + tech(profile, "income"))
		* (1 + count(profile.found) * Pets.FOUND_BONUS)
		* (1 + profile.rebirths * Rebirth.COIN_BONUS)
end

-- The strongest pet that is not a guardian, without upgrades.
local function best(profile: any): number
	local most = 0
	for uid, id in profile.pets do
		local pet = Pets.ById[id]
		if pet and not pet.guardian then
			most = math.max(most, pet.income * Enchants.factor(profile.enchants[uid]))
		end
	end
	return most
end

local function raw(profile: any, uid: string): number
	local pet = Pets.ById[profile.pets[uid] or ""]
	if not pet then
		return 0
	elseif pet.guardian then
		return math.max(pet.income, best(profile) * Pets.GUARDIAN)
	end
	return pet.income * Enchants.factor(profile.enchants[uid])
end

-- Coins per second of one pet of the player.
function Stats.petIncome(profile: any, uid: string): number
	return raw(profile, uid) * Stats.incomeFactor(profile)
end

function Stats.sellPrice(profile: any, uid: string): number
	return math.floor(Stats.petIncome(profile, uid) * Pets.SELL_SECONDS)
end

-- Places for pets in the yard.
function Stats.places(profile: any): number
	return math.min(GameConfig.PLACES, Base.Levels[profile.base.level].stands + tech(profile, "stand") + profile.base.extra)
end

-- For how many seconds the pets earn while the owner is away.
function Stats.awayTime(profile: any): number
	return (GameConfig.AWAY_HOURS + tech(profile, "away")) * 3600
end

return Stats
