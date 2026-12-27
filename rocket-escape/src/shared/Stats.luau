--!strict
-- The one place that turns a profile into real flight characteristics.
-- The server uses it for the simulation, the client only to show numbers.
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)
local Rockets = require(Config.Rockets)
local Upgrades = require(Config.Upgrades)
local Pets = require(Config.Pets)
local Tech = require(Config.Tech)
local Rebirth = require(Config.Rebirth)

export type FlightStats = {
	speed: number, -- top speed, m/s
	power: number, -- acceleration as a share of top speed per second
	fuel: number, -- seconds of burn
	burn: number, -- fuel spent per second (1 = normal)
	start: number, -- starting speed as a share of top speed
	control: number, -- lateral speed, studs/s
	radius: number, -- pickup radius, studs
	shield: number,
	orb: number,
	boost: number,
	gems: number,
	coins: number, -- total coin multiplier without world and event bonuses
	research: number,
}

local Stats = {}

local function sum(profile: any, kind: string): number
	local total = 0
	for id in profile.tech do
		local node = Tech.ById[id]
		if node then
			total += node.effect[kind] or 0
		end
	end
	return total
end

local function petSum(profile: any, kind: string): number
	local total = 0
	for _, uid in profile.equipped do
		local pet = Pets.ById[profile.pets[uid] or ""]
		if pet then
			total += pet.bonus[kind] or 0
		end
	end
	return total
end

function Stats.level(profile: any, id: string): number
	return profile.upgrades[id] or 0
end

function Stats.upgradeFactor(profile: any, id: string): number
	return Stats.level(profile, id) * Upgrades.ById[id].perLevel
end

function Stats.coinMultiplier(profile: any): number
	return (1 + Stats.upgradeFactor(profile, "coins"))
		* (1 + petSum(profile, "coins") + sum(profile, "coins"))
		* (1 + profile.rebirths * Rebirth.COIN_BONUS)
end

function Stats.petSlots(profile: any): number
	local slots = GameConfig.BASE_PET_SLOTS + sum(profile, "petSlot")
	if profile.rebirths >= Rebirth.PET_SLOT_AT then
		slots += 1
	end
	return math.min(slots, GameConfig.MAX_PET_SLOTS)
end

function Stats.flight(profile: any, rocketId: string?): FlightStats
	local rocket = Rockets.ById[rocketId or profile.rocket] or Rockets.List[1]
	local launch = Stats.upgradeFactor(profile, "launch")
	local control = Stats.upgradeFactor(profile, "control")
	return {
		speed = rocket.speed * (1 + Stats.upgradeFactor(profile, "speed")) * (1 + petSum(profile, "speed") + sum(profile, "speed")),
		power = rocket.power * (1 + Stats.upgradeFactor(profile, "power")),
		fuel = rocket.fuel * (1 + Stats.upgradeFactor(profile, "fuel") + petSum(profile, "fuel")),
		burn = 1 / (1 + launch * 0.5),
		start = math.min(0.15 + launch, 0.8),
		control = rocket.control * (1 + control * 0.6),
		radius = 4.5 * (1 + petSum(profile, "magnet") + sum(profile, "magnet") + control * 0.3),
		shield = sum(profile, "shield"),
		orb = 1 + sum(profile, "orb"),
		boost = 1 + sum(profile, "boost"),
		gems = 1 + sum(profile, "gems"),
		coins = Stats.coinMultiplier(profile),
		research = 1 + petSum(profile, "research"),
	}
end

return Stats
