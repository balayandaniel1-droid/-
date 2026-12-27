--!strict
-- What stands beside the road: clouds and balloons of the sky, then stations, asteroids, planets and gates.
-- Sights.list() only makes a plan sorted by s, Scene puts the things into Workspace when they come near.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Worlds = require(ReplicatedStorage.Shared.Config.Worlds)

export type Sight = {
	model: string,
	s: number,
	x: number,
	y: number,
	scale: number,
	turn: CFrame,
	spin: number, -- radians a second
	run: number, -- studs a second along the road
	color: Color3?,
	depth: number?, -- planets: 0.3 = seen as if they were three times farther and bigger
	space: boolean, -- stands in open space, otherwise in the sky of the world
	from: number, -- s of the rocket when the thing gets visible
}

local Sights = {
	FOG = 610, -- the rocket enters the clouds
	SPACE = 880, -- and leaves them in open space
	ZONE = 1500, -- from planet to planet
	VIEW = 1000, -- how far the sights are seen in space
	SKY = 650, -- and between the clouds
}
local LENGTH = 21000 -- longer than any flight

-- The planets of the road, what floats around it and the light there.
type Stop = { planet: string, size: number, things: { string }, light: Color3 }
local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
local STOPS: { Stop } = {
	{ planet = "PlanetMoon", size = 11, things = { "Satellite", "Asteroid", "Asteroid" }, light = c("FFFFFF") },
	{ planet = "PlanetMars", size = 12.5, things = { "Asteroid", "Asteroid", "Meteor" }, light = c("FFE6D4") },
	{ planet = "PlanetCrystal", size = 12, things = { "SpaceCrystal", "SpaceCrystal", "Asteroid" }, light = c("F0E0FF") },
	{ planet = "PlanetIce", size = 11, things = { "IceShard", "IceShard", "Satellite" }, light = c("E0F4FF") },
	{ planet = "PlanetGolden", size = 11, things = { "GoldPillar", "GoldPillar", "Obelisk" }, light = c("FFF2D6") },
	{ planet = "Sun", size = 17, things = { "Meteor", "Asteroid", "Ufo" }, light = c("FFEBC4") },
	{ planet = "BlackHole", size = 8, things = { "SpaceCrystal", "Asteroid", "Ufo" }, light = c("EBDCFF") },
}
-- natural size of a thing beside the road
local SCALE: { [string]: number } = { Satellite = 1.5, Asteroid = 1.5, Meteor = 2.4, SpaceCrystal = 1.6, IceShard = 1.7, GoldPillar = 0.9, Obelisk = 0.5, Ufo = 1.3 }

-- The clouds of a world and what else hangs in its sky.
local SKIES: { [string]: { cloud: Color3?, things: { string } } } = {
	Earth = { things = { "Balloon", "Balloon", "FloatingIsland" } },
	Mars = { cloud = c("F2B088"), things = { "RockSmall", "Meteor" } },
	Crystal = { cloud = c("C9A2FF"), things = { "SpaceCrystal", "SpaceCrystal" } },
	Ice = { things = { "IceShard", "Balloon" } },
	Golden = { cloud = c("FFE9B8"), things = { "FloatingIsland", "Balloon" } },
}

function Sights.hasAir(world: string): boolean
	return SKIES[world] ~= nil
end

-- The colour of the fog on the way to space.
function Sights.fog(world: string): Color3
	local sky = SKIES[world]
	return if not sky then c("C9C2FF") elseif sky.cloud then sky.cloud:Lerp(Color3.new(1, 1, 1), 0.35) else c("F4FAFF")
end

-- The road goes past the next planets first.
local function stops(world: string): { Stop }
	local home = 0
	for i, stop in STOPS do
		if Worlds.ById[world] and stop.planet == Worlds.ById[world].planet then
			home = i
		end
	end
	local list = {}
	for i = 1, #STOPS do
		local stop = STOPS[(home + i - 1) % #STOPS + 1]
		if i < #STOPS or home == 0 then
			table.insert(list, stop)
		end
	end
	return list
end

-- The light of the zone the rocket is in, nil before space.
function Sights.light(world: string, s: number): Color3?
	local list = stops(world)
	return if s < Sights.SPACE then nil else list[math.floor((s - Sights.SPACE) / Sights.ZONE) % #list + 1].light
end

function Sights.list(world: string, seed: number, low: boolean): { Sight }
	local rng = Random.new(seed)
	local list: { Sight } = {}
	local function put(model: string, s: number, x: number, y: number, scale: number, turn: CFrame, extra: { [string]: any }?)
		local more: { [string]: any } = extra or {}
		table.insert(list, {
			model = model,
			s = s,
			x = x,
			y = y,
			scale = scale,
			turn = turn,
			spin = more.spin or 0,
			run = more.run or 0,
			color = more.color,
			depth = more.depth,
			space = more.space ~= false,
			from = s - (if more.space == false then Sights.SKY else Sights.VIEW / (more.depth or 1)),
		})
	end
	local function aside(near: number, far: number): (number, number)
		local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(near, far)
		return math.cos(angle) * distance, math.sin(angle) * distance
	end
	local function level(): CFrame -- upright, any side to the front
		return CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	end
	local function any(): CFrame
		return CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
	end

	local sky = SKIES[world]
	if sky then
		-- Few clouds at first, a whole field of them before space.
		local s = 190
		while s < Sights.SPACE + 40 do
			local thick = math.clamp((s - 420) / 300, 0, 1)
			local x, y = aside(48 - thick * 16, 170 - thick * 80)
			put("CloudPuff", s, x, y, rng:NextNumber(1.3, 2.6) + thick, level(), { color = sky.cloud, space = false })
			s += (if low then 60 else 38) * (1 - thick * 0.6)
		end
		for i, thing in sky.things do
			local side = if i % 2 == 1 then 1 else -1
			put(
				thing,
				250 + i * 110,
				side * rng:NextNumber(46, 62),
				rng:NextNumber(-16, 14),
				1.4 * (if thing == "FloatingIsland" then 0.8 else 1),
				level(),
				{ spin = 0.1, space = false }
			)
		end
		if world == "Earth" then
			put("PinkCruiser", 330, 74, 26, 0.8, CFrame.identity, { run = 46, space = false })
		end
	else
		for i = 1, if low then 10 else 20 do -- no air: rocks from the very start
			local x, y = aside(44, 120)
			put(if i % 5 == 0 then "Satellite" else "Asteroid", 110 + i * (if low then 74 else 37), x, y, rng:NextNumber(0.7, 2.2), any(), { spin = 0.3, space = false })
		end
	end

	-- Space begins with the home planet below and a station beside the road.
	local home = Worlds.ById[world]
	if home then
		put(home.planet, Sights.SPACE + 620, -70, -400, 32, CFrame.Angles(1.25, 0.8, 0), { spin = 0.03 })
	end
	put("SpaceStation", Sights.SPACE + 560, 118, 34, 1.7, CFrame.Angles(0.5, 0, 0.35), { spin = 0.25 })

	local road = stops(world)
	for zone = 0, math.floor((LENGTH - Sights.SPACE) / Sights.ZONE) do
		local stop = road[zone % #road + 1]
		local from = Sights.SPACE + zone * Sights.ZONE
		put("SpaceGate", from + (if zone == 0 then 170 else 60), 0, 0, 1, CFrame.identity, { spin = 0, color = stop.light })
		local side = if zone % 2 == 0 then -1 else 1
		put(
			stop.planet,
			from + Sights.ZONE,
			side * rng:NextNumber(520, 600),
			rng:NextNumber(-60, 200),
			stop.size,
			CFrame.Angles(0.3, rng:NextNumber(0, 6), side * 0.25),
			{ spin = 0.05, depth = 0.3 }
		)
		local s = from + 60
		while s < from + Sights.ZONE do
			local thing = stop.things[rng:NextInteger(1, #stop.things)]
			local near = rng:NextNumber() < 0.45
			local x, y = aside(if near then 38 else 70, if near then 62 else 190)
			local scale = SCALE[thing] * (if near then rng:NextNumber(0.35, 0.7) else rng:NextNumber(0.9, 2.2))
			put(thing, s, x, y, scale, any(), { spin = rng:NextNumber(-0.5, 0.5) })
			s += (if low then 90 else 46) * rng:NextNumber(0.6, 1.4)
		end
	end
	table.sort(list, function(a: Sight, b: Sight): boolean
		return a.from < b.from
	end)
	return list
end

return Sights
