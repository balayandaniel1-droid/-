--!strict
-- What the rocket passes on its way up: a ring with an egg where a level begins, clouds, planets, what floats in space.
-- Sights.list() only makes a plan sorted by the moment a thing gets visible, Scene puts the things into Workspace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Worlds = require(Shared.Config.Worlds)
local FlightModel = require(Shared.FlightModel)
local ModelInfo = require(Shared.ModelInfo)

export type Sight = {
	kind: "ring" | "planet" | "thing",
	model: string,
	from: number, -- height of the rocket when the thing comes into view
	s: number, -- studs above the start
	x: number, -- aside from the way: to the right of the first camera
	z: number, -- and away from it
	scale: number,
	turn: CFrame,
	spin: number, -- radians a second
	run: number, -- studs a second to the right
	color: Color3?,
	level: number?, -- planets: the rocket passes them at this level
	egg: Eggs.Egg?, -- rings
	reached: boolean, -- rings: false for the one the rocket does not reach
}

export type Plan = {
	list: { Sight },
	deck: number?, -- height of the thick clouds
	space: number?, -- height where open space begins
	world: (levels: number) -> string,
}

local Sights = {
	STEP = 170, -- studs between two levels for the planets: they are far away and move slowly
}
local VIEW = 420 -- how far things are seen
local FAR = 5.5 -- levels ahead at which a planet gets visible
local LEVELS = Eggs.LEVELS

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end

-- What floats around a world. size: scale of the planet, things: what is passed, dust: colour of its clouds
type Zone = { planet: string, size: number, things: { string }, dust: Color3?, gate: Color3 }
local ZONES: { [string]: Zone } = {
	Moon = { planet = "PlanetMoon", size = 4.4, things = { "Satellite", "Asteroid", "Asteroid" }, gate = c("BFD2FF") },
	Mars = { planet = "PlanetMars", size = 4.7, things = { "Asteroid", "Meteor", "Asteroid" }, dust = c("E58058"), gate = c("FF7A45") },
	Crystal = { planet = "PlanetCrystal", size = 4.6, things = { "SpaceCrystal", "SpaceCrystal", "Asteroid" }, dust = c("A06BFF"), gate = c("B46BFF") },
	Ice = { planet = "PlanetIce", size = 4.4, things = { "IceShard", "IceShard", "Satellite" }, dust = c("CDEFFF"), gate = c("6FDCFF") },
	Golden = { planet = "PlanetGolden", size = 4.2, things = { "GoldPillar", "GoldPillar", "Obelisk" }, dust = c("FFD88A"), gate = c("FFC53D") },
	Galaxy = { planet = "BlackHole", size = 3.6, things = { "SpaceCrystal", "Asteroid", "Ufo" }, dust = c("7A4BD8"), gate = c("FF9AE0") },
}
for _, world in Worlds.List do -- the far worlds have a colour and things of their own
	if world.things then
		ZONES[world.id] = { planet = world.planet, size = 4.5, things = world.things, dust = world.color, gate = world.color:Lerp(Color3.new(1, 1, 1), 0.25) }
	end
end
-- natural size of a thing beside the way
local SCALE: { [string]: number } = { Satellite = 0.9, Asteroid = 0.9, Meteor = 1.4, SpaceCrystal = 0.9, IceShard = 1, GoldPillar = 0.5, Obelisk = 0.3, Ufo = 0.9 }

local FLAT = CFrame.Angles(math.pi / 2, 0, 0) -- rings lie on their side, the rocket flies up through them

-- The world around a level, "Galaxy" behind the last one.
function Sights.world(levels: number): string
	local world = Worlds.List[math.floor(levels / LEVELS + 1e-6) + 1]
	return if world then world.id else "Galaxy"
end

function Sights.gate(world: string): Color3
	local zone = ZONES[world]
	return if zone then zone.gate else c("FFFFFF")
end

function Sights.list(curve: FlightModel.Curve, seed: number, low: boolean): Plan
	local rng = Random.new(seed)
	local list: { Sight } = {}
	local top = curve.length
	-- Height in studs at which a level begins, and studs for one level there.
	local function way(level: number): number
		return top * FlightModel.share(curve.levels, level)
	end
	local perLevel = way(1)
	local function put(kind: any, model: string, s: number, x: number, z: number, scale: number, turn: CFrame, extra: { [string]: any }?)
		local sight: { [string]: any } = extra or {}
		sight.kind, sight.model, sight.s, sight.x, sight.z, sight.scale, sight.turn = kind, model, s, x, z, scale, turn
		sight.from = sight.from or s - VIEW
		sight.spin, sight.run, sight.reached = sight.spin or 0, sight.run or 0, sight.reached == true
		table.insert(list, sight :: any)
	end
	-- Somewhere around the way, but not where the camera flies (it looks along +z).
	local function aside(near: number, far: number): (number, number)
		local distance = rng:NextNumber(near, far)
		local angle = rng:NextNumber(-1, 1) * (if distance < 60 then 2.2 else math.pi)
		return math.sin(angle) * distance, math.cos(angle) * distance
	end
	local function upright(): CFrame
		return CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	end
	local function any(): CFrame
		return CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
	end

	local deck = if curve.levels >= 1 then math.clamp(perLevel, 270, top - 270) else nil
	local space = if curve.levels >= LEVELS then math.max(way(LEVELS), (deck :: number) + 160) else nil

	-- Rings: every level begins with one, its egg floats in the middle.
	local reached = math.min(math.floor(curve.levels) + 1, #Eggs.List)
	for i = 1, math.min(reached + 1, #Eggs.List) do
		local egg = Eggs.List[i]
		local border = i > 1 and egg.level == 1 -- a new world: a big gate
		if not border and i > LEVELS and i < reached - LEVELS * 3 then
			continue -- far below the goal only the gates are left
		end
		local s = if i > reached
			then top + 16 -- the next one is so near
			elseif i == 1 then math.min(110, perLevel * 0.45)
			else math.min(way(i - 1), top - 6)
		put("ring", if border then "SpaceGate" else "SpaceRing", s, 0, 0, if border then 0.62 else 1.35, FLAT, {
			egg = egg,
			reached = i <= reached,
			color = if border then Sights.gate(egg.world) else nil,
			spin = if border then 0.5 else 0.9,
		})
	end

	-- The sky of the Earth: a few clouds, more and more of them up to the thick layer.
	local sky = deck or top + 80
	local s = 60
	while s < (if deck then deck + 30 else top + 90) do
		local thick = if deck then math.clamp((s - deck + 170) / 150, 0, 1) else 0
		local x, z = aside(40 - thick * 18, 170 - thick * 90)
		put("thing", "CloudPuff", s, x, z, rng:NextNumber(1.1, 2.4) + thick, upright())
		s += (if low then 46 else 26) * (1 - thick * 0.65)
	end
	for i, name in { "Balloon", "FloatingIsland", "Balloon" } do
		local side = if i % 2 == 1 then 1 else -1
		put("thing", name, sky * (0.2 + i * 0.2), side * rng:NextNumber(44, 58), rng:NextNumber(20, 50), if name == "Balloon" then 1.1 else 0.9, upright(), { spin = 0.12 })
	end
	put("thing", "PinkCruiser", sky * 0.5, -230, 74, 0.7, CFrame.Angles(0, math.pi / 2, 0), { run = 74 })

	-- Between the clouds and space: thin clouds, then the first satellites and the station.
	if deck then
		local ends = space or top + 60
		local height = ends - deck
		for i = 1, if low then 4 else 9 do
			local x, z = aside(50, 170)
			put("thing", "CloudPuff", deck + 40 + height * 0.35 * i / 9, x, z, rng:NextNumber(0.7, 1.5), upright())
		end
		if curve.levels > 2.6 then
			for i = 1, 3 do
				local x, z = aside(34, 80)
				put("thing", "Satellite", deck + height * (0.35 + i * 0.17), x, z, rng:NextNumber(0.6, 1.1), any(), { spin = 0.3 })
			end
			put("thing", "SpaceStation", deck + height * 0.86, 92, 60, 1.05, CFrame.Angles(0.5, 0, 0.35), { spin = 0.25 })
		end
	end

	-- Space: every world with its planet, on the left and on the right in turn.
	local last = math.floor(curve.levels / LEVELS)
	for i = 1, math.min(last + 1, #Worlds.List) do
		local world = Worlds.List[i + 1]
		local zone = ZONES[if world then world.id else "Galaxy"]
		local level = LEVELS * i + 1.6
		if i == last then
			level = math.max(level, curve.levels + 0.7) -- the world that was reached stands beside the rocket at the end
		end
		local side = (if i % 2 == 0 then -1 else 1) * math.rad(50)
		put("planet", zone.planet, 0, math.sin(side) * 330, math.cos(side) * 330, zone.size, CFrame.Angles(0.35, rng:NextNumber(0, 6), 0.2), {
			level = level,
			spin = 0.06,
			from = math.max(way(math.max(level - FAR, 0)), if deck then deck + 20 else top * 2),
		})
		local from, to = math.max(way(LEVELS * i), space or math.huge), math.min(way(LEVELS * (i + 1)), top + 90)
		s = from + 20
		while s < to do
			local thing = zone.things[rng:NextInteger(1, #zone.things)]
			local near = rng:NextNumber() < 0.4
			local x, z = aside(if near then 24 else 48, if near then 44 else 160)
			put(
				"thing",
				thing,
				s,
				x,
				z,
				(SCALE[thing] or 9 / ModelInfo[thing].size.Y) * (if near then rng:NextNumber(0.4, 0.8) else rng:NextNumber(0.9, 2.4)),
				any(),
				{ spin = rng:NextNumber(-0.6, 0.6) }
			)
			s += (if low then 34 else 17) * rng:NextNumber(0.6, 1.4)
		end
		if zone.dust then
			s = from + 40
			while s < to do
				local x, z = aside(90, 200)
				put("thing", "CloudPuff", s, x, z, rng:NextNumber(2.4, 4.6), any(), { color = zone.dust, spin = 0.05 })
				s += (if low then 120 else 60) * rng:NextNumber(0.6, 1.4)
			end
		end
	end
	table.sort(list, function(a: Sight, b: Sight): boolean
		return a.from < b.from
	end)
	return { list = list, deck = deck, space = space, world = Sights.world }
end

return Sights
