-- lune run map/build : creates assets/Map.rbxm (Workspace.Map) and a dump for the Blender preview.
--
-- Every place has the same parts:
--   Ground   what the players stand on, always there
--   Scenery  models; the client hides those of the worlds it is not in (client/World/Scenery)
--   Deco     small things without collision, also hidden on low graphics
--   named points: Arrival, Pads, Relics, Trial ... (used by the server)
-- Angles are counted from +Z; a CFrame made by polar() looks at the centre of its world.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local Kit = require("./kit")
local Loader = require("../tests/loader")
local ctx = Loader.context()
local Shared = Loader.tree("src/shared", "Shared")
local Worlds = ctx.require(Shared.Config.Worlds)
local Pets = ctx.require(Shared.Config.Pets)
local ModelInfo = ctx.require(Shared.ModelInfo)
local part, disc, floor, prop, point, prompt, polar = Kit.part, Kit.disc, Kit.floor, Kit.prop, Kit.point, Kit.prompt, Kit.polar

local V = Vector3.new
local map = Instance.new("Folder")
map.Name = "Map"
local marks = {} -- index of the first dump entry of every world

local function turn(deg)
	return CFrame.Angles(0, math.rad(deg), 0)
end

-- Rotation of a thing at (x, z) that faces (tx, tz).
local function facing(x, z, tx, tz)
	return math.deg(math.atan2(x - tx, z - tz))
end

local function terminal(place, scenery, name, model, cframe, window, en, ru)
	prop(scenery, model, cframe, 1)
	local spot = point(place, name, cframe * CFrame.new(0, 5, -3), V(6, 6, 1))
	prompt(spot, "Open", en, ru, window, 13)
end

-- What the game puts there later (rockets, stands with pets): only for the preview.
local function example(model, cframe)
	table.insert(Kit.dump, { k = "prop", example = true, model = model, scale = 1, cf = { cframe:GetComponents() } })
end

-- The rocket stands on the point, its window looks along -Z of the pad.
local PAD_TOP = 2.4
local rockets = 0
local PARKED = { "StarterRocket", "MiniExplorer", "BlueComet", "ThunderX", "SpaceRunner", "FalconPro", "Nebula", "Titan" }
local function launchPad(holder, scenery, name, cframe)
	example(PARKED[rockets % #PARKED + 1], cframe * CFrame.new(0, PAD_TOP, 0))
	rockets += 1
	prop(scenery, "LaunchPad", cframe, 1)
	local spot = point(holder, name, cframe * CFrame.new(0, PAD_TOP, 0), V(4, 1, 4), nil, "LaunchPad")
	prompt(spot, "Launch", "Launch", "Запуск", "", 34)
end

-- Folders of a world: what one stands on, what stands around, small things that weak phones leave out.
local function layers(parent, place)
	local list = {}
	for i, name in { "Ground", "Scenery", "Deco" } do
		list[i] = Kit.layer(Kit.folder(parent, name), place)
	end
	return list[1], list[2], list[3]
end

-- A landing site: players appear at (0, 36) and see the rocket at (0, -6) right in front of them.
local SITE_TOP = 0.6
local function site(place, holder, ground, scenery, cframe, padName)
	local at = function(x, z, deg)
		return cframe * CFrame.new(x, SITE_TOP, z) * turn(deg or 0)
	end
	prop(ground, "BaseFloor", cframe, 1)
	floor(ground, V(95, 4, 95), cframe * CFrame.new(0, 0.5 - 2, 0))
	launchPad(holder, scenery, padName, at(0, -6, 180))
	prop(scenery, "Gantry", at(27, -6), 1)
	terminal(place, scenery, "RocketTerminal", "TerminalRockets", at(-13, 19, facing(-13, 19, 0, 38)), "Rockets", "Rockets", "Ракеты")
	terminal(place, scenery, "UpgradeTerminal", "TerminalUpgrades", at(13, 19, facing(13, 19, 0, 38)), "Upgrades", "Upgrades", "Улучшения")
	return at
end

local function relics(folder, id, list)
	local holder = Kit.folder(folder, "Relics")
	for i, pos in list do
		Kit.marker(holder, tostring(i), "Artifact", pos + V(0, 3.6, 0), { RelicId = id .. "_" .. i }):AddTag("Relic")
	end
end

local function trial(folder, id, points)
	local holder = Kit.folder(folder, "Trial")
	for i, pos in points do
		local index = i - 1
		local spot = point(holder, tostring(index), CFrame.new(pos + V(0, 4, 0)), V(2, 2, 2), { World = id, Index = index }, "TrialPoint")
		if index == 0 then
			prompt(spot, "Trial", "Start the trial", "Начать испытание", id, 14)
		end
	end
end

-- A thing that turns on a podium: a rocket, a pet or an egg as an example of what there is to get.
local function podium(scenery, model, cframe, scale)
	disc(scenery, cframe.Position, 7.5, 1.1, 5, "397BFF")
	disc(scenery, cframe.Position, 6.7, 1.4, 5, "FFD34E")
	disc(scenery, cframe.Position, 6, 1.6, 5, "FFFFFF")
	prop(scenery, model, cframe * CFrame.new(0, 1.6, 0), scale, { spin = 14 })
end

------------------------------------------------------------------ EARTH
marks.Earth = #Kit.dump + 1
do
	local O = V(0, 0, 0)
	local port = Kit.folder(map, "SharedSpaceport")
	local ground, scenery, deco = layers(port, "Earth")
	local height = Kit.land(ground, O, { "EarthGround" })
	Kit.slices(ground, O, { "EarthPlaza" }, 45)
	prop(ground, "EarthCentre", CFrame.new(O))
	Kit.disc(ground, O, 114, 0.4, 6, "FFFFFF", { transparency = 1, name = "Floor" })
	Kit.disc(ground, O, 20, 2.2, 3, "FFFFFF", { transparency = 1, name = "Floor" })
	Kit.border(ground, O, 318)
	-- a place on the ground; turned to the centre of the plaza
	local function on(angle, radius, deg, sink)
		local cf = polar(O, angle, radius)
		return CFrame.new(cf.X, (if radius < 114 then 0.4 else height(cf.X, cf.Z)) - (sink or 0), cf.Z) * turn(angle + (deg or 0))
	end

	---------------------------------------------------------------- sea and horizon
	Kit.slices(scenery, V(0, -3.3, 0), { "EarthSea" }, 45)
	for x = -1, 1 do
		for z = -1, 1 do
			part(scenery, V(2048, 2, 2048), CFrame.new(x * 2048, -5.4, z * 2048), "35A9F0", { collide = false, shadow = false })
		end
	end
	for i, h in { { 14, 800, 1.9 }, { 58, 640, 1.3 }, { 101, 760, 1.7 }, { 148, 690, 1.4 }, { 190, 820, 2 }, { 236, 660, 1.3 }, { 279, 780, 1.8 }, { 326, 700, 1.4 } } do
		prop(scenery, if i % 2 == 1 then "EarthPeaks" else "EarthHills", polar(O, h[1], h[2], -4) * turn(i * 37 % 40 - 20), h[3])
	end
	for i, c in
		{
			{ 20, 420, 150, 4 },
			{ 52, 560, 210, 5.5 },
			{ 83, 380, 130, 3.4 },
			{ 118, 520, 190, 5 },
			{ 160, 430, 160, 4.2 },
			{ 201, 600, 230, 6 },
			{ 228, 400, 140, 3.6 },
			{ 263, 540, 200, 5.2 },
			{ 300, 410, 150, 4 },
			{ 338, 590, 220, 5.6 },
			{ 23, 300, 200, 3 },
			{ 157, 290, 210, 3 },
			{ 248, 310, 195, 2.8 },
		}
	do
		prop(deco, "CloudPuff", polar(O, c[1], c[2], c[3]) * turn(i * 25), c[4], { float = 5 })
	end
	for i, f in { { 34, 330, 105, 1.4 }, { 122, 380, 140, 1.8 }, { 211, 350, 120, 1.5 }, { 283, 400, 155, 2 } } do
		prop(scenery, "FloatingIsland", polar(O, f[1], f[2], f[3]) * turn(i * 50), f[4], { float = 3 })
	end
	prop(scenery, "PinkCruiser", polar(O, 70, 175, 128) * turn(100), 1.1, { float = 3 })
	prop(scenery, "PinkCruiser", polar(O, 255, 250, 165) * turn(-60), 0.8, { float = 4 })
	prop(scenery, "Lighthouse", on(157.5, 299, 0, 0), 1)
	for _, b in { { 28, 372, 40 }, { 104, 350, 130 }, { 196, 380, 200 }, { 318, 356, -30 } } do
		prop(scenery, "SailBoat", polar(O, b[1], b[2], -3.2) * turn(b[3]), 1, { float = 0.5 })
	end

	---------------------------------------------------------------- plaza
	for i = 0, 7 do
		prop(scenery, "DomeRib", on(22.5 + i * 45, 143))
	end
	prop(scenery, "DomeRing", CFrame.new(0, 112, 0))
	prop(scenery, "HoloGlobe", CFrame.new(0, 2.6, 0), 1.7, { spin = 5 })
	point(port, "Arrival", polar(O, 0, 52, 0.4) * turn(0), V(6, 1, 6))
	for i = 0, 7 do
		local bed = 22.5 + i * 45
		if i % 2 == 0 then
			prop(scenery, ({ "MushroomGiant", "MushroomFlat", "MushroomPink", "MushroomFlat" })[i / 2 + 1], polar(O, bed, 36.5, 1.4) * turn(i * 70), 0.72)
			prop(deco, "Flowers", polar(O, bed - 7, 33, 1.5), 1.2)
			prop(deco, "Flowers", polar(O, bed + 7, 40, 1.5) * turn(80), 1.2)
		else
			prop(scenery, "MushroomSmall", polar(O, bed, 37, 1.4) * turn(i * 40), 1.1)
			prop(deco, "Bush", polar(O, bed - 9, 40, 1.4) * turn(i * 40), 1)
			prop(deco, "Bush", polar(O, bed + 9, 40, 1.4) * turn(i * 90), 0.9)
			prop(deco, "Flowers", polar(O, bed, 31, 1.5), 1.2)
		end
		prop(scenery, "Bench", polar(O, bed, 53.5, 0.4) * turn(180), 1.2)
		prop(scenery, "Lamp", polar(O, bed + 22.5 - 8.5, 60, 0.4) * turn(90), 1)
		prop(scenery, "Lamp", polar(O, bed + 22.5 + 4.5, 150, height(polar(O, bed + 27, 150).X, polar(O, bed + 27, 150).Z)) * turn(90), 1)
	end
	-- road to every base
	for i = 0, 7 do
		for k = 0, 3 do
			prop(ground, "RoadTile", polar(O, i * 45, 122.5 + k * 17), 1.0625)
		end
		floor(ground, V(19, 4, 70), polar(O, i * 45, 148, 0.5 - 2))
	end

	local function show(angle, model, scale)
		podium(scenery, model, polar(O, angle, 112, 0.4), scale)
	end
	local function shop(angle, model, window, en, ru)
		prop(scenery, model, polar(O, angle, 124, -0.3), 1)
		prompt(point(port, model .. "Desk", polar(O, angle, 103, 5), V(12, 6, 4)), "Open", en, ru, window, 18)
	end
	shop(22.5, "ShopRockets", "Rockets", "Rockets", "Ракеты")
	show(10.5, "BlueComet", 0.75)
	show(34.5, "ThunderX", 0.8)
	shop(67.5, "ShopUpgrades", "Upgrades", "Upgrades", "Улучшения")
	show(55.5, "IconGear", 2.2)
	show(79.5, "IconBolt", 2.2)
	shop(112.5, "ShopPets", "Pets", "Pets", "Питомцы")
	show(100.5, "LunarKnight", 0.85)
	show(124.5, "EggEarth4", 2.8)
	for i, board in { "Distance", "Income", "Coins" } do
		local cf = on(157.5 + (i - 2) * 11.4, 126, 0, 0.1)
		prop(scenery, "Board", cf, 0.95)
		point(port, "Surface" .. board, cf * CFrame.new(0, 10.8 * 0.95, -0.75), V(22 * 0.95, 13.4 * 0.95, 0.2), { Board = board }, "Leaderboard")
	end
	local portal = polar(O, 202.5, 118, 0)
	disc(scenery, portal.Position, 19, 0.7, 4, "4B2AA8")
	disc(scenery, portal.Position, 17.4, 0.9, 4, "824DFF")
	prop(scenery, "PortalGate", portal * CFrame.new(0, 0.9, 0), 1.15)
	prompt(point(port, "Portal", portal * CFrame.new(0, 14.2, 0), V(18, 18, 1), nil, "PortalSurface"), "Portal", "Enter portal", "Войти в портал", "", 26)
	local console = polar(O, 247.5, 112, 0)
	disc(scenery, console.Position, 14, 0.8, 4, "397BFF")
	disc(scenery, console.Position, 12.6, 1, 4, "FFFFFF")
	prop(scenery, "Terminal", console * CFrame.new(0, 1, 0), 1.7)
	prompt(point(port, "GroupConsole", console * CFrame.new(0, 8, -5), V(8, 8, 1)), "Group", "Group launch", "Общий запуск", "", 20)
	-- the dream rocket: everybody sees what the game leads to
	local dream = polar(O, 337.5, 116, 0)
	disc(scenery, dream.Position, 17, 1.2, 5, "2350C9")
	disc(scenery, dream.Position, 15.6, 2.4, 5, "FFD34E")
	disc(scenery, dream.Position, 14, 3, 5, "FFFFFF")
	prop(scenery, "UniverseOne", dream * CFrame.new(0, 3, 0), 1.35, { spin = 8, name = "DreamRocket" })
	point(port, "DreamSign", dream * CFrame.new(0, 47, 0), V(2, 2, 2))

	---------------------------------------------------------------- launch pads for everybody, tower
	local pads = Kit.folder(port, "Pads")
	for i, angle in { 22.5, 67.5, 112.5, 157.5, 202.5, 247.5 } do
		local cf = polar(O, angle, 168, 0)
		disc(ground, cf.Position, 23, 0.6, 8, "DCE5F7")
		disc(ground, cf.Position, 24, 0.3, 8, "397BFF")
		launchPad(pads, scenery, "Pad" .. i, cf * CFrame.new(0, SITE_TOP, 0))
		prop(scenery, "Gantry", cf * CFrame.new(23.5, SITE_TOP - 0.3, 6), 1)
		prop(scenery, if i % 2 == 0 then "FuelTank" else "FuelTankGrey", cf * CFrame.new(-23, 0.2, 9), 1.1)
		prop(scenery, if i % 3 == 0 then "Crates" else "Barrels", cf * CFrame.new(-25, 0, -4) * turn(70), 1.1)
	end
	local tower = polar(O, 292.5, 166, 0)
	disc(ground, tower.Position, 24, 0.5, 8, "DCE5F7")
	prop(scenery, "ControlTower", tower * CFrame.new(0, 0.4, 0), 1)
	prop(scenery, "Lander", polar(O, 292.5, 112, 0.4), 1.1)
	prop(scenery, "Rover", polar(O, 282, 112, 0.4) * turn(40), 1.2)
	prop(scenery, "SolarPanel", on(303, 122), 1.1)
	prop(scenery, "Dish", on(337.5, 166), 1.7)
	prop(scenery, "Dish", on(330, 156, 20), 1)
	for k = 0, 2 do
		prop(scenery, if k % 2 == 0 then "FuelTank" else "FuelTankGrey", on(345 + k * 2.6, 162), 1.3)
	end
	for _, b in { 22.5, 67.5, 112.5 } do
		prop(scenery, "Planter", polar(O, b - 7.2, 101, 0.4), 0.8)
		prop(scenery, "Planter", polar(O, b + 7.2, 101, 0.4), 0.8)
	end

	---------------------------------------------------------------- personal bases
	-- The rocket in the middle, the hangar on the left, the yard of the pets on the right.
	local bases = Kit.folder(map, "PersonalBases")
	local avoid = {}
	for i = 1, 8 do
		local angle = (i - 1) * 45
		local cf = polar(O, angle, 230)
		local base = Kit.folder(bases, "Base" .. i, "Model")
		local models, bottom = Kit.folder(base, "Models"), Kit.folder(base, "Floor")
		for _, layer in { models, bottom } do -- all bases look the same, only the first one is written down
			if i == 1 then
				Kit.layer(layer, "Base", cf * CFrame.new(0, SITE_TOP, 0))
			else
				Kit.copy(layer)
			end
		end
		local at = site(base, base, bottom, models, cf, "Pad")
		point(base, "Center", at(0, 0), V(4, 1, 4))
		local spawnSpot = part(base, V(10, 1, 10), at(0, 36) * CFrame.new(0, -0.5, 0), "397BFF", { class = "SpawnLocation", name = "Spawn", transparency = 1 })
		spawnSpot.Neutral = false
		spawnSpot.Enabled = true
		spawnSpot.AllowTeamChangeOnTouch = false
		spawnSpot.Duration = 0
		floor(base, V(40, 1.2, 36), at(-50, -4) * CFrame.new(0, -1, 0))
		prop(models, "Hangar", at(-51, -4, -90) * CFrame.new(0, -0.5, 0), 0.76)
		part(models, V(33, 1, 27), at(-52, -4) * CFrame.new(0, -0.32, 0), "AEBBE6", { collide = false })
		prompt(point(base, "HangarRocket", at(-49, -4, -90), V(2, 1, 2)), "Open", "Rockets", "Ракеты", "Rockets", 20)
		point(base, "Sign", at(-49, -4) * CFrame.new(0, 24, 0), V(2, 2, 2), nil, "BaseSign")
		terminal(base, models, "BaseTerminal", "TerminalBase", at(-31, 24, facing(-31, 24, 0, 38)), "Base", "My base", "Моя база")
		-- the board of the base stands behind the pets
		local board = at(80.5, -3, 90) * CFrame.new(0, -0.8, 0)
		prop(models, "Board", board, 0.8)
		point(base, "StatsSurface", board * CFrame.new(0, 10.8 * 0.8, -0.65), V(22 * 0.8, 13.4 * 0.8, 0.2), nil, "StatsSurface")
		prop(models, "FuelTank", at(42, -32), 1)
		prop(models, "FuelTankGrey", at(42, -41, 90), 1)
		prop(models, "Barrels", at(33, -38, 30), 1)
		prop(models, "Crates", at(-30, -38, 90), 1)
		prop(models, "Tyres", at(-40, -34, 40), 1)
		prop(models, "Crate", at(-23, -41, 20), 1)
		for _, side in { -1, 1 } do
			prop(models, "Lamp", at(side * 11.5, -46, 90 - side * 90), 0.8)
			for _, x in { 17, 30 } do
				prop(models, "Fence", at(side * x, 46.4), 1)
			end
		end
		local slots = Kit.folder(base, "Slots")
		for k, s in { { -30, 40 }, { 30, 41 }, { -44, 23 }, { -43, 37 }, { -28, -27 }, { 20, -40 }, { -13, -40 }, { 44, 41 } } do
			point(slots, tostring(k), at(s[1], s[2]), V(4, 1, 4), nil, "DecorSlot")
		end
		-- The yard: the pets walk around in it, see client/World/Yard.
		local yard = at(55, -4) * CFrame.new(0, 0.4, 0)
		prop(models, "PetYard", at(55, -4, 180), 1)
		floor(base, V(44, 1.4, 44), yard * CFrame.new(0, -0.7, 0))
		point(base, "Yard", yard, V(44, 1, 44))
		-- The eggs of the flights lie here.
		prop(models, "EggNest", at(25, 13, facing(25, 13, 0, 40)), 1)
		prompt(
			point(base, "EggNest", at(25, 13, facing(25, 13, 0, 40)) * CFrame.new(0, 0.9, 0), V(4, 1, 4), nil, "EggNest"),
			"Eggs",
			"Open an egg",
			"Открыть яйцо",
			"",
			14
		)
		-- The altar of enchantments stands between the nest and the yard.
		terminal(base, models, "Altar", "EnchantAltar", at(31, 27, facing(31, 27, 0, 38)), "Pets/Enchant", "Enchant a pet", "Зачаровать питомца")
		table.insert(avoid, { cf.Position, 58 })
		table.insert(avoid, { polar(O, angle, 192).Position, 50 })
		table.insert(avoid, { polar(O, angle, 268).Position, 50 })
		table.insert(avoid, { (cf * CFrame.new(-60, 0, -4)).Position, 24 })
		table.insert(avoid, { (cf * CFrame.new(58, 0, -4)).Position, 32 })
		for r = 114, 190, 10 do
			table.insert(avoid, { polar(O, angle, r).Position, 11 })
		end
		table.insert(avoid, { polar(O, angle + 22.5, 160).Position, 38 })
		table.insert(avoid, { polar(O, angle + 22.5, 124).Position, 44 })
	end

	---------------------------------------------------------------- nature
	for i = 0, 7 do
		-- a small wood on every hill between two bases
		local angle = 22.5 + i * 45
		local big = ({ "MushroomGiant", "MushroomPink", "MushroomFlat" })[i % 3 + 1]
		local other = ({ "MushroomFlat", "MushroomGiant", "MushroomPink" })[i % 3 + 1]
		for _, item in
			{
				{ big, 1.4, 254, 1.2, 60 * i },
				{ other, -3.6, 280, 0.8, 40 * i },
				{ "Tree", 1.6, 235, 1.1, 0 },
				{ "Tree", 6, 276, 1.3, 90 },
				{ "MushroomSmall", -1.4, 268, 1.3, 120 },
				{ "RockBig", 0.8, 219, 1, 30 * i },
			}
		do
			prop(scenery, item[1], on(angle + item[2], item[3], item[5], 0.6), item[4])
			table.insert(avoid, { on(angle + item[2], item[3]).Position, 5 })
		end
	end
	Kit.scatter(scenery, O, 11, { { "Tree", 10, 0.9, 1.4, 8, 0.2 }, { "MushroomSmall", 14, 0.7, 1.3, 6, 0.2 }, { "RockBig", 8, 0.7, 1.1, 7, 0.3 } }, 184, 292, avoid, height)
	Kit.scatter(
		deco,
		O,
		12,
		{ { "Bush", 34, 0.8, 1.4, 4, 0.1 }, { "Flowers", 60, 1, 1.6, 3, 0 }, { "GrassTuft", 110, 1.1, 1.9, 2, 0 }, { "RockSmall", 24, 0.8, 1.6, 2, 0 } },
		116,
		300,
		avoid,
		height
	)
	relics(port, "Earth", {
		on(292.5, 186).Position,
		on(158, 312).Position,
		on(67.5, 251).Position,
		on(337.5, 296).Position,
		polar(O, 0, 23, 0.6).Position,
	})
end

local worldsFolder = Kit.folder(map, "Worlds")

-- A planet: the ground, the landing site in the middle and what every planet has.
-- far: colour of the plain behind the mountains (nil: a floating island); land: a first world with the same shape of the ground.
local function planet(id, far, land)
	marks[id] = #Kit.dump + 1
	local center = Worlds.ById[id].center
	local O = V(center.X, center.Y, center.Z)
	local folder = Kit.folder(worldsFolder, id)
	local ground, scenery, deco = layers(folder, id)
	local height = Kit.land(ground, O, { id .. "Ground", id .. "Ground2" }, land and { land .. "Ground", land .. "Ground2" })
	Kit.border(ground, O, 326)
	if far then
		for x = -1, 1 do
			for z = -1, 1 do
				part(scenery, V(2048, 2, 2048), CFrame.new(O + V(x * 2048, -19, z * 2048)), far, { collide = false, shadow = false })
			end
		end
	end
	site(folder, Kit.folder(folder, "Pads"), ground, scenery, CFrame.new(O), "Pad1")
	point(folder, "Arrival", CFrame.new(O + V(0, SITE_TOP, 36)), V(6, 1, 6))
	local avoid = { { O, 66 } }
	-- a place on the ground at (x, z) from the middle; its front looks at (tx, tz), at the landing site by default
	local function on(x, z, deg, sink)
		return CFrame.new(O.X + x, height(O.X + x, O.Z + z) - (sink or 0), O.Z + z) * turn(deg or facing(x, z, 0, 10))
	end
	-- a big thing; nothing is scattered into its circle
	local function put(model, x, z, scale, deg, sink, free, options)
		table.insert(avoid, { O + V(x, 0, z), free or 14 * scale })
		return prop(scenery, model, on(x, z, deg, sink), scale, options)
	end
	local function track(points)
		local spots = {}
		for i, p in points do
			spots[i] = on(p[1], p[2]).Position
			table.insert(avoid, { spots[i], 13 })
		end
		trial(folder, id, spots)
	end
	local function secrets(list)
		local spots = {}
		for i, p in list do
			spots[i] = on(p[1], p[2]).Position + V(0, p[3] or 0, 0)
			table.insert(avoid, { spots[i], 8 })
		end
		relics(folder, id, spots)
	end
	-- The rarest pet of the world near the landing site: what its eggs can bring.
	local function pet(model, x, z)
		local spot = on(x, z, facing(x, z, 0, 40))
		podium(scenery, model, spot, 1.25)
		prompt(point(folder, "PetShow", spot * CFrame.new(0, 6, 0), V(6, 8, 6)), "Open", "Pets", "Питомцы", "Pets", 16)
		table.insert(avoid, { spot.Position, 14 })
	end
	return {
		O = O,
		folder = folder,
		ground = ground,
		scenery = scenery,
		deco = deco,
		avoid = avoid,
		height = height,
		on = on,
		put = put,
		track = track,
		secrets = secrets,
		pet = pet,
	}
end

------------------------------------------------------------------ MOON
do
	local w = planet("Moon", "8A91B4")
	local put, O = w.put, w.O
	-- the station behind the rocket
	put("MoonDome", 0, -128, 2, nil, 0.6, 40)
	put("MoonDome", 62, -112, 1.4, nil, 0.4, 26)
	put("MoonDome", -62, -112, 1.4, nil, 0.4, 26)
	put("Dish", 98, -84, 2, nil, 0, 22)
	put("Dish", -100, -86, 1.5, nil, 0, 18)
	for i = 0, 3 do
		put("SolarPanel", 78 + i * 3, -40 + i * 24, 1.5, 100, 0, 12)
	end
	put("Lander", -84, 16, 1.7, nil, 0, 20)
	put("MoonFlag", -70, 44, 1.5, 200, 0, 6)
	put("Rover", -74, -24, 1.7, 40, 0, 12)
	put("Rover", 92, -150, 1.5, 220, 0, 12)
	put("Satellite", 74, 66, 1.4, 30, -4, 10)
	for i, r in { { -150, -40, 3.2 }, { 165, 10, 3.6 }, { 150, 150, 3 }, { -140, 150, 3.4 }, { 20, 190, 2.8 }, { -40, -215, 3.4 }, { 180, -150, 3.2 }, { -200, -130, 3 } } do
		put("MoonRock", r[1], r[2], r[3], i * 50, 1.5)
	end
	prop(w.scenery, "PlanetEarth", CFrame.new(O + V(-260, 300, -520)) * CFrame.Angles(0.9, 0.5, 0.2), 14, { spin = 1, solid = false, shadow = false })
	prop(w.scenery, "Satellite", CFrame.new(O + V(110, 95, -160)) * turn(30), 2, { spin = 4, float = 3, solid = false })
	w.pet("StarLeviathan", -56, 74)
	w.secrets({ { 128, 104 }, { -150, 92 }, { -104, -176 }, { 176, -104 }, { -262, 60 } })
	Kit.scatter(w.scenery, O, 5, { { "MoonRock", 24, 0.6, 1.5, 12, 0.6 }, { "RockBig", 14, 0.7, 1.2, 10, 0.6 } }, 74, 300, w.avoid, w.height)
	Kit.scatter(w.deco, O, 6, { { "RockSmall", 40, 0.8, 1.8, 4, 0.2 } }, 70, 300, w.avoid, w.height)
end

------------------------------------------------------------------ MARS
do
	local w = planet("Mars", "C4553A")
	local put, O = w.put, w.O
	put("RockArch", 0, -150, 2.4, nil, 2, 50)
	put("MarsSpire", -74, -178, 1.1, 30, 3, 30)
	put("MarsSpire", 88, -196, 1.25, 80, 3, 32)
	put("MarsSpire", -226, 30, 1, 200, 3, 28)
	put("MarsSpire", 212, 96, 1.15, 140, 3, 30)
	put("Mesa", 196, -122, 1, 20, 3, 44)
	put("Mesa", -170, -150, 1.1, 70, 3, 46)
	put("Mesa", 60, 226, 1.1, 170, 3, 46)
	put("RockArch", -112, 92, 1.7, 40, 1.5, 34)
	put("RockArch", 150, 20, 1.6, 100, 1.5, 32)
	-- science station
	put("MoonDome", 92, -62, 1.3, nil, 0.4, 24)
	put("Greenhouse", 84, 0, 1.2, 90, 0.3, 26)
	put("Greenhouse", 84, 40, 1.2, 90, 0.3, 26)
	put("Dish", 66, -100, 1.5, nil, 0, 16)
	put("MarsDrill", -88, -30, 1.7, nil, 0, 18)
	put("MarsDrill", -96, 22, 1.3, nil, 0, 14)
	put("Rover", -72, 58, 1.6, 140, 0, 12)
	prop(w.scenery, "PlanetMoon", CFrame.new(O + V(-380, 420, -1000)), 9, { spin = 1, solid = false, shadow = false })
	prop(w.scenery, "Asteroid", CFrame.new(O + V(300, 520, -1000)), 12, { spin = 2, solid = false, shadow = false })
	w.track({
		{ -52, 72 },
		{ -112, 92 },
		{ -168, 60 },
		{ -192, -10 },
		{ -150, -74 },
		{ -96, -118 },
		{ -40, -140 },
		{ 0, -150 },
		{ 60, -150 },
		{ 124, -108 },
		{ 150, -46 },
		{ 150, 20 },
	})
	w.pet("SolarPhoenix", 58, 76)
	w.secrets({ { 112, 120 }, { -232, -60 }, { 20, -226 }, { 152, -190 }, { -150, 160 } })
	Kit.scatter(w.scenery, O, 7, { { "MarsCrystal", 18, 0.9, 2, 11, 0.5 }, { "Mesa", 6, 0.28, 0.45, 18, 2 }, { "MarsSpire", 5, 0.25, 0.4, 14, 2 } }, 74, 290, w.avoid, w.height)
	Kit.scatter(w.deco, O, 8, { { "RockSmall", 36, 0.8, 1.8, 4, 0.2 } }, 70, 300, w.avoid, w.height)
end

------------------------------------------------------------------ CRYSTAL
do
	local w = planet("Crystal", "3A2296")
	local put, O = w.put, w.O
	put("CrystalGiant", 0, -168, 2, 10, 2, 60)
	put("CrystalArch", 0, -88, 1.7, nil, 1, 30)
	put("CrystalGiant", -150, -84, 1.3, 80, 2, 36)
	put("CrystalGiant", 158, -96, 1.5, 150, 2, 42)
	put("CrystalGiant", -172, 118, 1.5, 220, 2, 42)
	put("CrystalGiant", 164, 134, 1.3, 290, 2, 36)
	put("CrystalArch", -98, 40, 1.4, 60, 1, 26)
	put("CrystalArch", 106, 22, 1.5, 100, 1, 26)
	w.pet("CrystalHydra", -64, 62)
	for i, s in { { -76, -46, 1.6 }, { 78, -52, 1.7 }, { 72, 66, 1.5 }, { -88, 0, 1.4 } } do
		put("VioletShroom", s[1], s[2], s[3], i * 80, 0.4, 16)
	end
	for i, f in { { -210, 120, -160, 2.6 }, { 230, 140, -60, 3 }, { 60, 165, -300, 3.4 }, { 180, 130, 190, 2.4 }, { -120, 150, 230, 2.6 } } do
		prop(w.deco, "CrystalCluster", CFrame.new(O + V(f[1], f[2], f[3])) * turn(i * 40) * CFrame.Angles(math.pi, 0, 0), f[4], { float = 5 })
	end
	prop(w.scenery, "PlanetIce", CFrame.new(O + V(-460, 420, -1000)) * CFrame.Angles(0.3, 0, 0.3), 17, { spin = 1, solid = false, shadow = false })
	prop(w.scenery, "PlanetMoon", CFrame.new(O + V(420, 520, -1100)), 8, { spin = 1, solid = false, shadow = false })
	w.track({ { 62, 84 }, { 118, 74 }, { 178, 54 }, { 196, -14 }, { 156, -38 }, { 106, -100 }, { 66, -128 }, { 0, -88 }, { -66, -128 }, { -104, -108 }, { -132, -34 } })
	w.secrets({ { -176, -124 }, { 206, -122 }, { -216, 150 }, { 200, 176 }, { 0, -236 } })
	Kit.scatter(w.scenery, O, 9, {
		{ "VioletShroom", 14, 0.8, 1.6, 15, 0.4 },
		{ "CrystalCluster", 26, 0.8, 1.9, 11, 0.6 },
		{ "SpiralPlant", 20, 0.9, 1.8, 8, 0.2 },
		{ "GlowBulb", 26, 0.7, 1.4, 7, 0.2 },
	}, 72, 300, w.avoid, w.height)
	Kit.scatter(w.deco, O, 10, { { "GrassTuft", 50, 1.2, 2.4, 3, 0 }, { "RockSmall", 16, 0.8, 1.6, 4, 0.2 } }, 70, 300, w.avoid, w.height)
end

------------------------------------------------------------------ ICE
do
	local w = planet("Ice", "BFE6FA")
	local put, O = w.put, w.O
	-- the cave: a tunnel of arches into the glacier
	for i = 0, 3 do
		put("IceArch", 0, -96 - i * 20, 1.6 + i * 0.15, 0, 1, 34)
	end
	put("Glacier", 0, -214, 2, 0, 3, 64)
	put("Glacier", -84, -200, 1.4, 40, 3, 44)
	put("Glacier", 92, -198, 1.5, -40, 3, 46)
	put("Glacier", -214, 60, 1.3, 100, 3, 40)
	put("Glacier", 210, 90, 1.4, 240, 3, 42)
	for _, g in { { -88, 22, 1.3 }, { -104, -20, 1.5 }, { -78, 62, 1.1 } } do
		put("Igloo", g[1], g[2], g[3], nil, 0.4, 18)
	end
	-- the frozen station
	put("MoonDome", 98, -46, 1.6, nil, 0.5, 30)
	put("FrozenPod", 86, 26, 1.6, 60, 0.6, 24)
	put("Dish", 74, -92, 1.7, nil, 0, 18)
	put("SnowMound", 128, -30, 1.5, 0, 0.5, 18)
	put("SolarPanel", 72, 66, 1.4, nil, 0, 10)
	prop(w.scenery, "PlanetGolden", CFrame.new(O + V(430, 460, -1050)) * CFrame.Angles(0.35, 0, -0.3), 13, { spin = 1, solid = false, shadow = false })
	w.track({
		{ -54, 86 },
		{ -120, 78 },
		{ -156, 20 },
		{ -168, -46 },
		{ -130, -104 },
		{ -72, -112 },
		{ 0, -96 },
		{ 0, -136 },
		{ 60, -140 },
		{ 122, -112 },
		{ 160, -50 },
		{ 156, 24 },
		{ 112, 84 },
	})
	w.pet("FrostKing", 50, 78)
	w.secrets({ { -140, -150 }, { 0, -168 }, { 178, -96 }, { -104, 170 }, { 20, 240 } })
	Kit.scatter(
		w.scenery,
		O,
		13,
		{ { "SnowPine", 46, 0.9, 1.9, 9, 0.3 }, { "IceSpikes", 22, 0.8, 1.8, 10, 0.5 }, { "SnowMound", 12, 0.7, 1.4, 12, 0.4 } },
		74,
		296,
		w.avoid,
		w.height
	)
	Kit.scatter(w.deco, O, 14, { { "RockSmall", 18, 0.8, 1.6, 4, 0.2 } }, 70, 300, w.avoid, w.height)
end

------------------------------------------------------------------ GOLDEN
do
	local w = planet("Golden", nil)
	local put, O = w.put, w.O
	-- processional way to the ziggurat
	put("Ziggurat", 0, -224, 1.6, 180, 1, 84)
	local zig = w.on(0, -224, 0, 1)
	for i = 0, 11 do -- steps to walk on
		part(w.scenery, V(19, 3.2 * (12 - i), 4.2), zig * CFrame.new(0, 1.6 * (12 - i), 84.8 - i * 4.08), nil, { transparency = 1, name = "Hitbox" })
	end
	put("GoldGate", 0, -76, 1.7, nil, 0.3, 32)
	for i = 0, 2 do
		for _, s in { -1, 1 } do
			put("GoldPillar", s * 20, -100 - i * 18, 1.3, 0, 0.3, 6)
		end
	end
	for k = 0, 4 do
		prop(w.ground, "RoadTile", CFrame.new(O + V(0, 0.2, -58 - k * 17)), 1.0625)
	end
	floor(w.ground, V(19, 4, 86), CFrame.new(O + V(0, 0.7 - 2, -91)))
	table.insert(w.avoid, { O + V(0, 0, -110), 26 })
	for i, g in { { -92, -30, 1.4 }, { 92, -30, 1.4 }, { -170, -120, 1.8 }, { 170, -120, 1.8 }, { -146, 130, 1.7 }, { 146, 130, 1.7 } } do
		put("Obelisk", g[1], g[2], g[3], i * 20, 0.4, 16)
	end
	put("Astrolabe", -88, 36, 1.8, nil, 0, 26, { spin = 6 })
	put("Astrolabe", 214, 24, 2.4, nil, 0, 36, { spin = -5 })
	put("GoldGate", 0, 104, 1.5, 0, 0.3, 30)
	w.pet("PharaohTitan", 66, 62)
	for i = 1, 26 do -- the island lies in a sea of clouds
		local a = i * 47
		prop(w.deco, "CloudPuff", polar(O, a, 380 + (i * 97) % 620, -70 - (i * 31) % 60) * turn(i * 33), 5 + i % 4 * 1.6, { float = 4 })
	end
	for i, c in { { 40, 420, 150 }, { 130, 480, 190 }, { 215, 440, 170 }, { 310, 460, 200 } } do
		prop(w.deco, "CloudPuff", polar(O, c[1], c[2], c[3]) * turn(i * 70), 4.4, { float = 5 })
		prop(w.deco, "FloatingIsland", polar(O, c[1] + 40, c[2], c[3] - 90), 1.6, { float = 4 })
	end
	prop(w.scenery, "PlanetCrystal", CFrame.new(O + V(-460, 470, -1050)) * CFrame.Angles(0.3, 0, 0.2), 14, { spin = 1, solid = false, shadow = false })
	w.track({
		{ 56, 92 },
		{ 112, 96 },
		{ 176, 74 },
		{ 196, -34 },
		{ 150, -70 },
		{ 96, -96 },
		{ 44, -120 },
		{ -44, -120 },
		{ -96, -96 },
		{ -150, -70 },
		{ -190, 0 },
		{ -160, 74 },
		{ -100, 96 },
	})
	w.secrets({ { 0, -224, 41 }, { -196, -150 }, { 196, -150 }, { -150, 172 }, { 270, 20 } })
	Kit.scatter(
		w.scenery,
		O,
		17,
		{ { "GoldTree", 44, 0.9, 1.8, 11, 0.2 }, { "GoldPillar", 12, 0.6, 1.1, 8, 0.3 }, { "Obelisk", 8, 0.4, 0.7, 12, 0.3 } },
		74,
		300,
		w.avoid,
		w.height
	)
	Kit.scatter(w.deco, O, 18, { { "RockSmall", 14, 0.8, 1.6, 4, 0.2 }, { "Flowers", 26, 1.2, 1.8, 3, 0 } }, 70, 300, w.avoid, w.height)
end

------------------------------------------------------------------ THE FAR WORLDS
-- land: shape of the ground; far: colour of the plain behind the mountains, none for islands in the sky;
-- big: things around the landing site, { model, height in studs }; small: scattered ones, { model, how many, smallest and biggest height };
-- air: things that float; the models are <World><model> of blender/themes.py, the wonder is <World>Wonder of blender/landmarks.py
local FAR_WORLDS = {
	{
		id = "Toxic",
		land = "Mars",
		far = "3A5A2C",
		big = { { "MushroomGiant", 46 }, { "RockArch", 30 }, { "MarsSpire", 40 } },
		small = { { "MarsSpire", 8, 9, 18 }, { "GlowBulb", 34, 4, 9 }, { "SpiralPlant", 26, 6, 12 } },
	},
	{
		id = "Candy",
		land = "Moon",
		far = "D98AB0",
		big = { { "MushroomPink", 34 }, { "SnowPine", 32 }, { "CrystalCluster", 20 } },
		small = { { "SnowPine", 30, 10, 20 }, { "MushroomPink", 14, 7, 14 }, { "Tree", 14, 9, 16 }, { "MoonRock", 12, 4, 8 } },
	},
	{
		id = "Coral",
		land = "Crystal",
		far = "2F7F92",
		big = { { "RockArch", 32 }, { "SpiralPlant", 28 }, { "VioletShroom", 30 } },
		small = { { "SpiralPlant", 34, 7, 18 }, { "GlowBulb", 30, 4, 10 }, { "MoonRock", 16, 4, 9 }, { "VioletShroom", 12, 8, 15 } },
	},
	{
		id = "Volcano",
		land = "Mars",
		far = "3A2C2C",
		big = { { "MarsSpire", 48 }, { "RockArch", 32 }, { "Mesa", 30 } },
		small = { { "MarsCrystal", 28, 5, 12 }, { "MarsSpire", 9, 9, 18 }, { "RockBig", 22, 4, 9 } },
	},
	{
		id = "Jungle",
		land = "Ice",
		far = "2F6636",
		big = { { "Tree", 38 }, { "Obelisk", 30 }, { "RockArch", 26 } },
		small = { { "Tree", 48, 12, 26 }, { "MushroomFlat", 12, 5, 10 }, { "SpiralPlant", 30, 5, 11 }, { "Obelisk", 7, 9, 14 } },
	},
	{
		id = "Mecha",
		land = "Moon",
		far = "434F5D",
		big = { { "MoonDome", 28 }, { "MarsDrill", 30 }, { "GoldPillar", 34 } },
		small = { { "GoldPillar", 24, 9, 20 }, { "SolarPanel", 16, 5, 8 }, { "MarsDrill", 9, 9, 14 }, { "Obelisk", 10, 8, 15 } },
	},
	{
		id = "Storm",
		land = "Golden",
		big = { { "CrystalGiant", 36 }, { "GoldPillar", 32 }, { "Obelisk", 30 } },
		small = { { "GoldPillar", 20, 8, 18 }, { "CrystalCluster", 24, 5, 11 }, { "Obelisk", 10, 8, 14 } },
		air = "FloatingIsland",
	},
	{
		id = "Shadow",
		land = "Crystal",
		far = "2C2440",
		big = { { "Obelisk", 38 }, { "GoldGate", 28 }, { "MarsSpire", 44 } },
		small = { { "Tree", 34, 9, 20 }, { "Obelisk", 20, 6, 13 }, { "VioletShroom", 18, 5, 12 }, { "MarsSpire", 7, 9, 17 } },
	},
	{
		id = "Cloud",
		land = "Golden",
		big = { { "GoldGate", 30 }, { "GoldPillar", 34 }, { "Astrolabe", 24 } },
		small = { { "GoldTree", 36, 10, 20 }, { "GoldPillar", 18, 9, 18 } },
		air = "FloatingIsland",
	},
	{
		id = "Ruby",
		land = "Crystal",
		far = "64222F",
		big = { { "CrystalGiant", 42 }, { "CrystalArch", 28 }, { "MarsSpire", 38 } },
		small = { { "CrystalCluster", 40, 5, 14 }, { "MoonRock", 18, 4, 9 }, { "MarsSpire", 7, 9, 16 } },
	},
	{
		id = "Neon",
		land = "Moon",
		far = "1C2148",
		big = { { "CrystalGiant", 40 }, { "CrystalArch", 28 }, { "Obelisk", 38 } },
		small = { { "GoldPillar", 28, 10, 26 }, { "Obelisk", 18, 9, 20 }, { "GlowBulb", 24, 4, 9 } },
	},
	{
		id = "Dragon",
		land = "Mars",
		far = "7A4229",
		big = { { "MarsSpire", 52 }, { "Mesa", 32 }, { "RockArch", 34 } },
		small = { { "MarsSpire", 12, 10, 22 }, { "MarsCrystal", 24, 5, 11 }, { "GoldPillar", 12, 8, 15 } },
	},
	{
		id = "Time",
		land = "Golden",
		big = { { "Astrolabe", 28 }, { "GoldGate", 30 }, { "Obelisk", 34 } },
		small = { { "GoldPillar", 22, 9, 18 }, { "GoldTree", 26, 9, 17 }, { "Obelisk", 10, 8, 14 } },
		air = "Astrolabe",
	},
	{
		id = "Void",
		land = "Ice",
		far = "1C1834",
		big = { { "CrystalGiant", 46 }, { "CrystalArch", 30 }, { "MarsSpire", 44 } },
		small = { { "CrystalCluster", 34, 6, 14 }, { "Obelisk", 18, 9, 20 }, { "MarsSpire", 8, 10, 18 } },
		air = "CrystalCluster",
	},
	{
		id = "Sakura",
		land = "Ice",
		far = "8E5A70",
		big = { { "Tree", 40 }, { "GoldGate", 30 }, { "RockArch", 26 } },
		small = { { "Tree", 50, 12, 24 }, { "GoldGate", 6, 10, 15 }, { "MushroomFlat", 12, 4, 8 }, { "MoonRock", 20, 4, 9 } },
	},
	{
		id = "Pirate",
		land = "Mars",
		far = "5A4A34",
		big = { { "RockArch", 34 }, { "MarsSpire", 46 }, { "GoldPillar", 28 } },
		small = { { "MushroomFlat", 26, 7, 15 }, { "RockBig", 26, 4, 10 }, { "MarsSpire", 9, 9, 18 }, { "GoldPillar", 8, 8, 14 } },
	},
	{
		id = "Spore",
		land = "Crystal",
		far = "3F4F74",
		big = { { "MushroomGiant", 50 }, { "MushroomPink", 36 }, { "VioletShroom", 34 } },
		small = { { "MushroomPink", 22, 8, 18 }, { "VioletShroom", 22, 6, 15 }, { "GlowBulb", 34, 4, 9 }, { "SpiralPlant", 26, 6, 13 } },
	},
	{
		id = "Toy",
		land = "Moon",
		far = "448E4A",
		big = { { "MoonDome", 28 }, { "GoldPillar", 36 }, { "SnowPine", 34 } },
		small = { { "SnowPine", 30, 10, 20 }, { "GoldPillar", 18, 9, 18 }, { "MushroomPink", 14, 7, 13 }, { "Obelisk", 12, 7, 13 } },
	},
	{
		id = "Phantom",
		land = "Ice",
		far = "2E4448",
		big = { { "Obelisk", 36 }, { "GoldGate", 28 }, { "MarsSpire", 44 } },
		small = { { "Tree", 38, 10, 21 }, { "Obelisk", 18, 6, 13 }, { "VioletShroom", 20, 5, 12 }, { "MarsSpire", 7, 9, 17 } },
	},
	{
		id = "Olympus",
		land = "Golden",
		big = { { "GoldGate", 32 }, { "GoldPillar", 38 }, { "Astrolabe", 26 } },
		small = { { "GoldPillar", 24, 10, 20 }, { "GoldTree", 32, 9, 18 }, { "Obelisk", 10, 8, 14 } },
		air = "Astrolabe",
	},
	{
		id = "Circus",
		land = "Moon",
		far = "5C3870",
		big = { { "MoonDome", 30 }, { "CrystalArch", 30 }, { "MushroomPink", 34 } },
		small = { { "MushroomPink", 22, 7, 15 }, { "GlowBulb", 30, 4, 9 }, { "GoldPillar", 18, 9, 17 }, { "MoonDome", 6, 8, 12 } },
	},
	{
		id = "Aurora",
		land = "Ice",
		far = "3C6280",
		big = { { "CrystalGiant", 44 }, { "CrystalArch", 30 }, { "SnowPine", 34 } },
		small = { { "SnowPine", 42, 10, 22 }, { "CrystalCluster", 26, 5, 12 }, { "MoonRock", 18, 4, 9 } },
	},
	{
		id = "Quasar",
		land = "Mars",
		far = "1C2650",
		big = { { "CrystalGiant", 44 }, { "MarsSpire", 48 }, { "MarsDrill", 32 } },
		small = { { "MarsCrystal", 30, 5, 13 }, { "MarsSpire", 10, 9, 20 }, { "MarsDrill", 8, 9, 14 }, { "Astrolabe", 8, 7, 12 } },
	},
	{
		id = "Origin",
		land = "Golden",
		big = { { "CrystalGiant", 42 }, { "Astrolabe", 30 }, { "GoldPillar", 36 } },
		small = { { "GoldTree", 36, 10, 20 }, { "GoldPillar", 18, 9, 19 }, { "Astrolabe", 8, 7, 12 } },
		air = "FloatingIsland",
	},
}
local AROUND = { { 128, 150 }, { 232, 162 }, { 74, 196 }, { 286, 200 }, { 24, 214 }, { 338, 206 }, { 154, 226 }, { 206, 232 }, { 98, 112 }, { 262, 116 } } -- degrees from the front and studs
for number, spec in FAR_WORLDS do
	local id = spec.id
	local w = planet(id, spec.far, spec.land)
	local put, O = w.put, w.O
	local side = if number % 2 == 0 then -1 else 1 -- every second world is a mirror image
	local function scale(model, tall)
		return tall / ModelInfo[id .. model].size.Y
	end
	local function spot(deg, r)
		local t = math.rad(deg)
		return side * math.sin(t) * r, math.cos(t) * r
	end
	put(id .. "Wonder", -78, -132, 1.7, nil, 1.5, 62)
	for i, place in AROUND do
		local big = spec.big[(i + number) % #spec.big + 1]
		local x, z = spot(place[1] + number * 5, place[2])
		local size = big[2] * (0.75 + (i * 7 % 5) * 0.1)
		put(id .. big[1], x, z, scale(big[1], size), i * 67, 1.5, size * 0.62 + 8)
	end
	local x, z = spot(38, 78)
	w.pet(Pets.ByWorld[id][6].model, x, z)
	local path = {}
	for i = 0, 11 do -- once around the landing site
		path[i + 1] = { spot(40 + i * 29, 104 + 26 * math.sin(i * 1.9 + number)) }
	end
	w.track(path)
	local hidden = {}
	for i, r in { 262, 196, 244, 178, 256 } do
		hidden[i] = { spot(i * 72 + number * 11, r) }
	end
	w.secrets(hidden)
	local list = {}
	for i, s in spec.small do
		list[i] = { id .. s[1], s[2], scale(s[1], s[3]), scale(s[1], s[4]), 5 + s[4] * 0.35, 0.4 }
	end
	Kit.scatter(w.scenery, O, 30 + number, list, 74, 296, w.avoid, w.height)
	if spec.air then
		for i = 1, 7 do
			prop(w.deco, id .. spec.air, polar(O, i * 53, 150 + i * 71 % 170, 60 + i * 37 % 70) * turn(i * 40), scale(spec.air, 16 + i % 3 * 6), { float = 4 })
		end
	end
	if not spec.far then -- the island lies in a sea of clouds
		for i = 1, 22 do
			prop(w.deco, "CloudPuff", polar(O, i * 47, 380 + (i * 97) % 560, -70 - (i * 31) % 60) * turn(i * 33), 5 + i % 4 * 1.6, { float = 4 })
		end
	end
	-- the next world in the sky
	local next = Worlds.List[table.find(Worlds.List, Worlds.ById[id]) + 1]
	prop(
		w.scenery,
		if next then next.planet else "PlanetEarth",
		CFrame.new(O + V(side * 440, 460, -1050)) * CFrame.Angles(0.3, 0, side * 0.3),
		14,
		{ spin = 1, solid = false, shadow = false }
	)
end

------------------------------------------------------------------ GALAXY (event location)
do
	marks.Galaxy = #Kit.dump + 1
	local O = V(0, 0, 6000)
	local folder = Kit.folder(worldsFolder, "Galaxy")
	local ground, scenery = layers(folder, "Galaxy")
	local orbs = Kit.folder(folder, "Orbs")
	local n = 0
	local function orb(cframe)
		n += 1
		point(orbs, tostring(n), cframe * CFrame.new(0, 3.6, 0))
	end
	-- an island 20 studs in radius for every 1 of scale; the floor is an invisible disc
	local function island(cframe, scale)
		prop(ground, "StarIsland", cframe * CFrame.new(0, -0.2 * scale, 0), scale)
		disc(ground, cframe.Position, 19.4 * scale, 0, 6, "FFFFFF", { transparency = 1, name = "Floor" })
	end
	-- a bridge of tiles between two radii
	local function bridge(angle, r0, r1)
		local length = r1 - r0
		local count = math.ceil(length / 17)
		for k = 0, count - 1 do
			prop(ground, "RoadTile", polar(O, angle, r0 + length * (k + 0.5) / count, -0.4), 1.0625)
		end
		floor(ground, V(19, 4, length + 6), polar(O, angle, (r0 + r1) / 2, 0.1 - 2))
	end
	island(CFrame.new(O), 2.2)
	for i = 0, 5 do
		bridge(30 + i * 60, 38, 92)
		island(polar(O, 30 + i * 60, 114), 1.25)
		orb(polar(O, 30 + i * 60, 52))
		orb(polar(O, 30 + i * 60, 76))
		orb(polar(O, 30 + i * 60, 114))
		bridge(30 + i * 60, 136, 176)
		island(polar(O, 30 + i * 60, 194), 1)
		orb(polar(O, 30 + i * 60, 156))
		orb(polar(O, 30 + i * 60, 194))
		prop(scenery, "CrystalGiant", polar(O, i * 60, 170, -40) * turn(i * 70), 1.2, { float = 3 })
	end
	point(folder, "Arrival", CFrame.new(O + V(0, 0.3, 6)), V(6, 1, 6))
	prop(scenery, "PortalGate", CFrame.new(O + V(0, 0, 37)), 0.9)
	prompt(point(folder, "Exit", CFrame.new(O + V(0, 11, 36)), V(16, 16, 1)), "LeavePortal", "Return", "Вернуться", "", 18)
	-- inside the painted sky, that is 960 studs from the camera
	prop(scenery, "Sun", CFrame.new(O + V(-220, 200, -640)), 10, { solid = false, shadow = false, spin = 2 })
	for i, p in { { "PlanetCrystal", 330, 100, -560, 8 }, { "PlanetGolden", -520, 60, -250, 6.5 }, { "PlanetIce", 500, 220, 180, 7.5 }, { "PlanetMars", -260, -60, 540, 7 } } do
		prop(scenery, p[1], CFrame.new(O + V(p[2], p[3], p[4])) * CFrame.Angles(0.3, i, 0.2), p[5], { solid = false, shadow = false, spin = 2 })
	end
	for i = 1, 26 do
		prop(scenery, "Asteroid", polar(O, i * 53, 230 + (i * 67) % 260, -70 + (i * 43) % 170) * CFrame.Angles(i, i * 2, 0), 1 + i % 4, { solid = false, float = 4 })
	end
end

local function count(instance)
	local n = 1
	for _, child in instance:GetChildren() do
		n += count(child)
	end
	return n
end

fs.writeFile(Loader.root .. "assets/Map.rbxm", roblox.serializeModel({ map }))
Kit.writePlaces(Loader.root .. "assets/places")
local dumpPath = process.env.RE_DUMP
if dumpPath then
	fs.writeFile(dumpPath, serde.encode("json", { items = Kit.dump, marks = marks }))
end
print("instances:", count(map), "drawn items:", #Kit.dump)
