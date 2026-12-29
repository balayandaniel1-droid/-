--!strict
-- The story scenes. Bolt the robot collects the sparks that will light the First Star (Shared/Config/Story).
-- Scenes that return a Show leave the stage open: the screen that called them shows its buttons in front of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Pets = require(Shared.Config.Pets)
local Rarity = require(Shared.Config.Rarity)
local Rockets = require(Shared.Config.Rockets)
local Story = require(Shared.Config.Story)
local Worlds = require(Shared.Config.Worlds)
local Client = script.Parent.Parent
local Enchanted = require(Client.Core.Enchanted)
local Locale = require(Client.Core.Locale)
local Models = require(Client.Core.Models)
local Settings = require(Client.Core.Settings)
local Sound = require(Client.Core.Sound)
local Exhaust = require(Client.Flight.Exhaust)
local PetFollow = require(Client.World.PetFollow)
local Theme = require(Client.UI.Theme)
local Cinema = require(script.Parent.Cinema)

type Show = Cinema.Show
type Actor = Cinema.Actor

local SPARKS = #Worlds.List - 1 -- every world but Earth keeps one
local GOLD = Color3.fromHex("FFD84A")
local DARK = Color3.fromHex("333B63")

local Scenes = {}

-- The light of a rarity; the colour of Secret is almost black.
local function light(rarity: string): Color3
	return if rarity == "Secret" then Color3.fromHex("A86BFF") else Rarity.Color[rarity] or Theme.Blue
end

-- The scale that makes a model this tall, but not wider than `wide`.
local function fit(name: string, tall: number, wide: number?): number
	local info = Models.info(name)
	local size = if info then info.size else Vector3.one
	return math.min(tall / size.Y, (wide or tall) / math.max(size.X, size.Z))
end

-- A line of Bolt; %d in it is the number of the sparks.
local function say(show: Show, line: Story.Line)
	if string.find(line.en, "%%d") then
		show:say(line, SPARKS)
	else
		show:say(line)
	end
end

local function paint(actor: Actor, color: Color3)
	Enchanted.paint(Enchanted.glowing(actor.model), color)
end

local HOP: PetFollow.Motion = {
	y = 0,
	move = function(t: number)
		return CFrame.new(0, math.abs(math.sin(t * 3.2)) * 0.5, 0) * CFrame.Angles(0, math.sin(t * 1.6) * 0.12, math.sin(t * 3.2) * 0.05)
	end,
}
local FLOAT: PetFollow.Motion = {
	y = 0,
	move = function(t: number)
		return CFrame.new(0, math.sin(t * 1.7) * 0.5, 0) * CFrame.Angles(0, t * 0.8, 0)
	end,
}

-- The hero of the scene stands in the upper half of the picture, the lower one is for names and buttons.
local function portrait(show: Show, actor: Actor, seconds: number)
	local tall = actor.size.Y
	local wide = math.max(tall, actor.size.X, actor.size.Z)
	local middle = actor.place.Position
	local aim = middle + Vector3.new(0, tall * 0.5 - wide * 0.42, 0)
	show:look(middle + Vector3.new(0, tall * 0.5 + 1.5, -wide * 1.95 - 4), aim, seconds, 55)
	show.swing = 0.4
end

---------------------------------------------------------------- something rare in an egg
local TALL = 12 -- studs, the size of a creature on the stage

function Scenes.drop(egg: Eggs.Egg, pet: Pets.Pet, enchant: string?): Show?
	local color = light(pet.rarity)
	local show = Cinema.open(color)
	if not show then
		return nil
	end
	show:ready({ "Stage", egg.model, pet.model })
	-- The egg comes down and begins to crack: every tap makes the next crack come sooner.
	local size = fit(egg.model, 7.5)
	local shell = show:actor(egg.model, show:at(0, 1.4, 0), size)
	local heart = shell.place.Position + Vector3.new(0, shell.size.Y * 0.5, 0)
	local wobble = 0
	shell.motion = {
		y = 0,
		move = function(t: number)
			return CFrame.Angles(math.sin(t * 41) * wobble * 0.5, math.sin(t * 2) * 0.25, math.sin(t * 34) * wobble)
		end,
	}
	show:look(show:at(9, 3, -30), show:at(0, 7, 0), 0)
	show:look(show:at(0, 5, -23), show:at(0, 5, 0), 0.9)
	show:fall(shell, 26, 0.55)
	show:sound("world")
	show:wait(0.55)
	show:land(shell, color)
	local glow = show:lamp(heart, color, 1, 26)
	local beams: { Part } = {}
	for crack = 1, 3 do
		show:wait(if crack == 1 then 0.75 else 0.6)
		wobble = crack * 0.055
		glow.Brightness = 1 + crack * 2.5
		show:sound("hit", 1.1 + crack * 0.2)
		show:sound("beep", 0.8 + crack * 0.25)
		show:shake(0.5 + crack * 0.3)
		show:sparks(heart, color, 10, 20)
		show:look(show:at(3 - crack * 2, 5 - crack * 0.6, -22 + crack * 2.4), heart, 0.4, 55 - crack * 3)
		for i = 1, if Settings.low() then 2 else 4 do
			local aim = CFrame.Angles(0, crack * 1.9 + i * 1.7, 0) * CFrame.Angles(0, 0, 0.25 + (i * 5 + crack * 3) % 7 * 0.14)
			table.insert(beams, show:beam(heart, aim, color:Lerp(Theme.White, 0.35), 24, 0.5 + crack * 0.12, 0.35))
		end
	end
	show:wait(0.55)

	-- It bursts: first only a shadow in front of the light.
	local first = shell.model:FindFirstChildWhichIsA("PartOperation")
	show:flash(Theme.White, 0.5)
	show:sound("boost")
	show:shake(2.2)
	show:shatter(heart, if first then first.Color else color, shell.size.Y * 0.5)
	show:shock(show:at(0, 0.3, 0), color, 42, 0.8)
	shell.model:Destroy()
	glow.Brightness = 6
	for _, beam in beams do
		beam:Destroy()
	end
	local scale = fit(pet.model, TALL, TALL * 1.15)
	local rays = show:sun(show:at(0, TALL * 0.5, 9), color, 78, 0.45)
	if not show.skipped then
		local shadow = show:actor(pet.model, show:at(0, 0.1, 0), scale, { color = Color3.fromHex("0B0D1C") })
		show:look(show:at(5, 1.5, -21), show:at(0, TALL * 0.55, 0), 0, 60)
		show:look(show:at(-4, 2.5, -24), show:at(0, TALL * 0.55, 0), 1.6, 60)
		show:title(Locale.upper(Locale.t("rarity" .. pet.rarity)) .. "!", color:Lerp(Theme.White, 0.25))
		show:wait(1.15)
		shadow.model:Destroy()
	end

	-- Here it is.
	show:title("", color)
	show:flash(color:Lerp(Theme.White, 0.5), 0.6)
	show:sound("rare")
	for i, ray in rays do
		ray.Transparency = if i % 2 == 0 then 0.9 else 0.8
	end
	local hero = show:actor(pet.model, show:at(0, 0.1, 0), scale, { motion = PetFollow.motion(pet.id) })
	if enchant then
		show:enchant(hero, enchant)
	end
	show:fall(hero, 5, 0.25)
	portrait(show, hero, 0.7)
	show:wait(0.25)
	show:land(hero, color)
	show:sparks(show:at(0, TALL * 0.5, 0), color, 40, 40)
	return show
end

---------------------------------------------------------------- a new world
local PROPS: { [string]: { string } } = {
	Moon = { "MoonDome", "MoonRock", "MoonFlag" },
	Mars = { "MarsDrill", "MarsCrystal", "RockBig" },
	Crystal = { "CrystalArch", "CrystalCluster", "CrystalCluster" },
	Ice = { "IceArch", "IceSpikes", "SnowPine" },
	Golden = { "Astrolabe", "GoldPillar", "GoldTree" },
}

local function props(id: string): { string }
	local list = PROPS[id]
	if not list then
		list = { id .. "Wonder" }
		for _, name in Worlds.ById[id].things or {} do
			if string.sub(name, 1, #id) == id then
				table.insert(list, name)
			end
		end
	end
	return list
end

-- count: the number of the spark that the guardian gives. Returns with the guardian on the stage.
function Scenes.world(id: string, guardian: Pets.Pet, count: number): Show?
	local world = Worlds.ById[id]
	local lines = Story.Worlds[id]
	local show = if world and lines then Cinema.open(world.color) else nil
	if not show then
		return nil
	end
	local list = props(id)
	show:bars()
	show:ready({ world.planet, "Stage", "Bolt", list[1], guardian.model })

	-- The planet comes nearer.
	local globe = show:actor(world.planet, show:at(0, 60, 320), fit(world.planet, 40, 46), { motion = FLOAT })
	local middle = globe.place.Position
	show:look(middle + Vector3.new(46, 10, -96), middle, 0)
	show:look(middle + Vector3.new(4, 4, -62), middle + Vector3.new(0, 6, 0), 2.6)
	show:sound("world")
	show:wait(0.5)
	show:title(Locale.upper(Locale.pick(world.name)), Theme.White, Locale.pick(world.desc))
	show:sound("rare")
	show:wait(2.1)
	show:title("", Theme.White)
	show:look(middle - Vector3.new(0, 0, 12), middle, 0.35, 75)
	show:sound("boost")
	show:wait(0.3)

	-- The place itself, Bolt looks around.
	show:flash(Theme.White, 0.5)
	show:actor(list[1], show:at(0, 0, 9), fit(list[1], 21, 26))
	if list[2] then
		show:actor(list[2], show:at(-13.5, 0, 3), fit(list[2], 10, 11), { turn = 0.5 })
	end
	if list[3] then
		show:actor(list[3], show:at(13.5, 0, 3), fit(list[3], 9, 11), { turn = -0.7 })
	end
	local bolt = show:actor("Bolt", show:at(8, 0.1, -9), 1.15, { turn = 0.35, motion = HOP })
	show:look(show:at(-26, 20, -30), show:at(0, 8, 4), 0)
	show:look(show:at(9, 5.5, -30), show:at(2, 7, 0), 4.5)
	say(show, lines[1])

	-- The guardian comes down and gives its spark.
	local hero = show:actor(guardian.model, show:at(-3, 0.1, -5), fit(guardian.model, 10.5, 11.5), { turn = -0.1, motion = PetFollow.motion(guardian.id) })
	show:look(show:at(3, 4, -28), show:at(0, 6.5, -3), 0.6)
	show:fall(hero, 40, 0.5)
	show:sound("world")
	show:wait(0.5)
	show:land(hero, world.color)
	bolt.motion = { y = 0.4, move = HOP.move }
	local spark = show:actor("Spark", show:at(-3, hero.size.Y + 2, -7), 0.7, { paint = GOLD, motion = FLOAT })
	show:lamp(spark.place.Position, GOLD, 3, 18)
	say(show, lines[2])
	local from, to = spark.place, CFrame.new(show:at(0.5, 7, -17))
	show:look(show:at(0, 7, -29), show:at(0, 7, 0), 0.8)
	show:during(0.8, function(k)
		spark.place = from:Lerp(to, k * k * (3 - 2 * k))
	end)
	show:sound("ring")
	show:title(Locale.t("sparkOf", count, SPARKS), GOLD)
	show:sparks(to.Position, GOLD, 30, 22)
	show:wait(1.7)

	show:title("", GOLD)
	show:flash(GOLD, 0.4)
	show:unbar()
	spark.model:Destroy()
	bolt.model:Destroy()
	show:sun(show:at(-3, 7, 20), world.color, 90, 0.78)
	portrait(show, hero, 0.5)
	return show
end

---------------------------------------------------------------- the first visit
function Scenes.intro()
	local show = Cinema.open(Color3.fromHex("6E8BFF"))
	if not show then
		return
	end
	Sound.music("flightMusic")
	show:bars()
	show:ready({ "Stage", "Spark", "Bolt" }, 4)
	-- Stars that go out one after the other.
	local stars: { Actor } = {}
	for i = 1, 13 do
		local x = -30 + (i * 23 % 13) * 5
		stars[i] = show:actor("Spark", show:at(x, 9 + i * 7 % 12, 8 + i * 5 % 11), 0.75 + i % 3 * 0.2, { paint = GOLD, motion = FLOAT })
	end
	show:look(show:at(16, 9, -34), show:at(0, 14, 6), 0)
	show:look(show:at(-6, 5, -30), show:at(0, 13, 6), 6)
	for i = 4, #stars do
		task.delay((i - 3) * 0.28, function()
			if not show.closed then
				paint(stars[i], DARK)
				show:sound("beep", 1.3 - i * 0.05)
				show:during(1.6, function(k)
					stars[i].lift = -k * k * 46
				end)
			end
		end)
	end
	say(show, Story.Intro[1])
	show:wait(0.4)

	-- The last ones fly away to other worlds.
	local homes = { { "PlanetMoon", -64, 18, 120 }, { "PlanetMars", 0, 34, 150 }, { "PlanetCrystal", 66, 16, 130 } }
	show:look(show:at(0, 7, -42), show:at(0, 18, 40), 1.2, 62)
	for i, home in homes do
		local name = home[1] :: string
		local at = show:at(home[2] :: number, home[3] :: number, home[4] :: number)
		show:actor(name, at, fit(name, 30, 34), { motion = FLOAT })
		local star = stars[i]
		local from = star.place
		show:during(1.8 + i * 0.5, function(k)
			star.place = from:Lerp(CFrame.new(at - Vector3.new(0, 0, 14)), k * k) * CFrame.new(0, math.sin(k * math.pi) * 14, 0)
			if k >= 1 then
				star.model:Destroy()
				show:sparks(at, GOLD, 24, 30)
				show:sound("ring", 0.9 + i * 0.12)
			end
		end)
	end
	say(show, Story.Intro[2])

	-- Bolt and the first rocket.
	local rocketId = Rockets.List[1].id
	local rocket = show:actor(rocketId, show:at(-5, 0.2, 1), fit(rocketId, 15))
	local bolt = show:actor("Bolt", show:at(4, 0.1, -6), 1.5, { turn = 0.2, motion = HOP })
	show:look(show:at(9, 5, -21), show:at(2, 5, -2), 0)
	show:look(show:at(2, 5, -23), show:at(0, 6, 0), 5)
	show:fall(bolt, 24, 0.45)
	show:wait(0.45)
	show:land(bolt, show.color)
	say(show, Story.Intro[3])

	show:look(show:at(4, 3, -27), show:at(-1, 8, 0), 1)
	local core = rocket.model.PrimaryPart
	local exhaust = if core then Exhaust.attach(core, rocketId, rocket.model:GetScale()) else nil
	local power = 0.25
	table.insert(show.acts, function()
		if exhaust and not show.closed then
			exhaust:set(power)
		end
		return show.closed
	end)
	show:sound("ignition")
	say(show, Story.Intro[4])
	power = 1.5
	show:shake(1.6)
	show:sparks(show:at(-5, 0.5, 1), Color3.fromHex("DCE4F4"), 30, 34, "smoke")
	bolt.motion = {
		y = 0,
		move = function(t: number)
			return CFrame.new(0, math.abs(math.sin(t * 7)) * 1.6, 0)
		end,
	}
	show:during(1.7, function(k)
		rocket.lift = k * k * 90
	end)
	show:look(show:at(3, 2, -27), show:at(-3, 46, 4), 1.5, 65)
	show:sound("boost")
	show:wait(1.6)
	Sound.music("music")
	show:close()
end

---------------------------------------------------------------- a new rocket
function Scenes.rocket(id: string)
	local rocket = Rockets.ById[id]
	local color = light(rocket.rarity)
	local show = Cinema.open(color)
	if not show then
		return
	end
	show:ready({ "Stage", id, "Flame", "FlameTongues" })
	local tall = 15
	local hero = show:actor(id, show:at(0, 0.2, 0), fit(id, tall))
	local core = hero.model.PrimaryPart
	local exhaust = if core then Exhaust.attach(core, id, hero.model:GetScale()) else nil
	show:sun(show:at(0, tall * 0.5, 16), color, 84, 0.72)
	show:look(show:at(10, 2, -21), show:at(0, 30, 0), 0, 66)
	show:look(show:at(9, 2.5, -21), show:at(0, 8, 0), 1.1, 60)
	show:sound("ignition")
	hero.lift = 80
	show:during(1.15, function(k)
		hero.lift = 80 * (1 - k) ^ 2
		if exhaust and not show.closed then
			exhaust:set(if k >= 1 then 0 else 1.6 - k)
		end
	end)
	show:wait(1.15)
	show:land(hero, color)
	show:flash(color:Lerp(Theme.White, 0.5), 0.4)
	show:sound("rare")
	show:sparks(show:at(0, tall * 0.5, 0), color, 36, 40)
	show:title(rocket.name, Theme.White, Locale.t("rarity" .. rocket.rarity))
	show:look(show:at(-9, 6, -26), show:at(0, 9, 0), 2.4, 55)
	show:wait(2.4)
	show:close()
end

---------------------------------------------------------------- rebirth
-- Returns after the rocket has gone into the black hole.
function Scenes.rebirth(rocketId: string): Show?
	local show = Cinema.open(Theme.Violet)
	if not show then
		return nil
	end
	show:ready({ "Stage", "BlackHole", rocketId, "Flame", "FlameTongues" })
	local hole = show:actor("BlackHole", show:at(0, 52, 130), 1.5)
	hole.motion = {
		y = 0,
		move = function(t: number)
			return CFrame.Angles(0.5, t * 0.9, 0)
		end,
	}
	local ship = show:actor(rocketId, show:at(0, 0.2, 0), fit(rocketId, 13))
	local core = ship.model.PrimaryPart
	local exhaust = if core then Exhaust.attach(core, rocketId, ship.model:GetScale()) else nil
	show:look(show:at(12, 3, -24), show:at(0, 8, 0), 0)
	show:look(show:at(5, 4, -30), show:at(0, 22, 40), 1.4, 62)
	show:sound("ignition")
	show:shake(1.2)
	show:sparks(show:at(0, 0.5, 0), Color3.fromHex("DCE4F4"), 30, 34, "smoke")
	local start, goal = ship.place.Position, hole.place.Position
	show:during(2.6, function(k)
		-- up first, then in a spiral into the middle of the hole
		local way = k * k
		local wide = math.sin(k * math.pi) * 26 * (1 - k * 0.6)
		local at = start:Lerp(goal, way) + Vector3.new(math.sin(k * 11) * wide, math.sin(k * math.pi) * 26, 0)
		local ahead = start:Lerp(goal, math.min(way + 0.06, 1.05)) + Vector3.new(math.sin(k * 11 + 0.5) * wide, math.sin(k * math.pi) * 26 + 6 * (1 - k), 0)
		ship.place = CFrame.lookAt(at, ahead + Vector3.new(0, 0.01, 0)) * CFrame.Angles(-math.pi / 2 * math.min(k * 5, 1), 0, 0)
		if exhaust and not show.closed then
			exhaust:set(if k >= 1 then 0 else 1.6)
		end
	end)
	show:wait(1.3)
	show:look(show:at(0, 26, 40), goal, 1.2, 58)
	show:sound("rebirth")
	show:wait(1.3)
	ship.model:Destroy()
	show:flash(Theme.White, 0.8)
	show:sound("rare")
	show:shake(2)
	show:sparks(goal, Theme.Violet, 60, 70)
	show:look(show:at(0, 40, 48), goal - Vector3.new(0, 14, 0), 3, 58)
	return show
end

---------------------------------------------------------------- the end of the story
function Scenes.final()
	local show = Cinema.open(GOLD)
	if not show then
		return
	end
	Sound.music("flightMusic")
	show:bars()
	show:ready({ "Stage", "Spark", "Bolt" })
	local star = show:actor("Spark", show:at(0, 22, 16), 4.2, { paint = DARK, motion = FLOAT })
	local lamp = show:lamp(star.place.Position, GOLD, 0, 60)
	local bolt = show:actor("Bolt", show:at(7, 0.1, -8), 1.4, { turn = 0.3, motion = HOP })
	show:look(show:at(-20, 6, -36), show:at(0, 16, 6), 0, 60)
	show:look(show:at(8, 4, -36), show:at(0, 15, 6), 7, 60)
	-- All sparks fly into the dark star.
	local count = if Settings.low() then 10 else SPARKS
	for i = 1, count do
		local angle = i * 2.4
		local from = show:at(math.cos(angle) * 60, 20 + math.sin(angle) * 34, 6 + i % 5 * 9)
		task.delay(i * 4.2 / count, function()
			if show.closed then
				return
			end
			local spark = show:actor("Spark", from, 0.7, { paint = GOLD, motion = FLOAT })
			local goal = star.place
			show:during(0.9, function(k)
				spark.place = CFrame.new(from):Lerp(goal, k * k)
				if k >= 1 then
					spark.model:Destroy()
					paint(star, DARK:Lerp(GOLD, i / count * 0.8))
					lamp.Brightness = i / count * 3
					show:shake(0.3)
					show:sound("beep", 0.8 + i / count)
				end
			end)
		end)
	end
	say(show, Story.Final[1])
	say(show, Story.Final[2])
	show:wait(0.8)

	-- It lights up, new stars fly to all sides.
	show:flash(Theme.White, 1.2)
	show:sound("rebirth")
	show:sound("rare")
	show:shake(3)
	paint(star, Color3.fromHex("FFF0A8"))
	lamp.Brightness = 8
	show:sun(star.place.Position + Vector3.new(0, 0, 8), GOLD, 100, 0.86)
	show:shock(show:at(0, 0.3, 0), GOLD, 42, 1)
	show:look(show:at(0, 4, -40), show:at(0, 17, 6), 1, 62)
	for i = 1, if Settings.low() then 10 else 24 do
		local angle, high = i * 2.4, i % 6 * 0.24
		local way = Vector3.new(math.cos(angle) * math.cos(high), math.sin(high) + 0.15, math.abs(math.sin(angle)) * 0.8 + 0.2)
		local spark = show:actor("Spark", star.place.Position, 0.8 + i % 3 * 0.4, { paint = GOLD, motion = FLOAT })
		local from = star.place
		show:during(2.4, function(k)
			spark.place = from * CFrame.new(way * 130 * (1 - (1 - k) ^ 2))
		end)
	end
	bolt.motion = {
		y = 0,
		move = function(t: number)
			return CFrame.new(0, math.abs(math.sin(t * 7)) * 2, 0) * CFrame.Angles(0, t * 4, 0)
		end,
	}
	show:title(Locale.t("starsBack"), GOLD)
	show:wait(1.6)
	say(show, Story.Final[3])
	say(show, Story.Final[4])
	Sound.music("music")
	show:close()
end

return Scenes
