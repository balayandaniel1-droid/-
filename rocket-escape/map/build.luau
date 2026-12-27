-- lune run map/build : creates assets/Map.rbxm (Workspace.Map) and a dump for the Blender preview.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local Kit = require("./kit")
local Loader = require("../tests/loader")
local ctx = Loader.context()
local shared = Loader.tree("src/shared", "Shared")
local Worlds = ctx.require(shared.Config.Worlds)
local part, disc, prop, point, prompt, polar = Kit.part, Kit.disc, Kit.prop, Kit.point, Kit.prompt, Kit.polar

local V = Vector3.new
local map = Instance.new("Folder")
map.Name = "Map"
local marks = {} -- index of the first dump entry of every world

local function pad(folder, name, cframe, body)
	disc(folder.Parent, cframe.Position, 27, 0.6, 1.6, body or "C9D3E8")
	disc(folder.Parent, cframe.Position, 27.6, 0.4, 1, "65DFFF", { material = "Neon", shadow = false })
	prop(folder.Parent, "LaunchPad", cframe * CFrame.new(0, 0.6, 0), 1)
	disc(folder.Parent, cframe.Position, 16.5, 2.2, 1.6, "2B3350", { transparency = 1, name = "PadFloor" })
	local p = point(folder, name, cframe * CFrame.new(0, 2.4, 0), V(4, 1, 4), nil, "LaunchPad")
	prompt(p, "Launch", "Launch", "Запуск", "", 34)
	return p
end

local function terminal(parent, name, cframe, window, en, ru)
	local t = prop(parent, "Terminal", cframe, 1, { name = name })
	prompt(t, "Open", en, ru, window)
	return t
end

local function relics(folder, id, list)
	local holder = Kit.folder(folder, "Relics")
	for i, pos in list do
		local r = prop(holder, "Artifact", CFrame.new(pos + V(0, 3.6, 0)), 1, { name = tostring(i), solid = false, attributes = { RelicId = id .. "_" .. i } })
		r:AddTag("Relic")
	end
end

local function trial(folder, id, points, en, ru)
	local holder = Kit.folder(folder, "Trial")
	for i, pos in points do
		local index = i - 1
		local p = point(holder, tostring(index), CFrame.new(pos + V(0, 4, 0)), V(2, 2, 2), { World = id, Index = index }, "TrialPoint")
		if index == 0 then
			prompt(p, "Trial", en, ru, id, 14)
		end
	end
end

------------------------------------------------------------------ EARTH: SharedSpaceport
marks.Earth = #Kit.dump + 1
do
	local O = V(0, 0, 0)
	local port = Kit.folder(map, "SharedSpaceport")
	local ground = Kit.folder(port, "Ground")
	disc(ground, O, 640, -1.2, 30, "57C46A")
	disc(ground, O, 652, -2.2, 24, "3E9E58")
	disc(ground, O, 600, -26, 60, "6A4A63")
	-- soft patches of grass
	local rng = Kit.rng(77)
	for i = 1, 46 do
		local cf = polar(O, rng:NextNumber(0, 360), rng:NextNumber(190, 600))
		disc(ground, cf.Position, rng:NextNumber(14, 42), -1.15 + i * 0.004, 0.5, if i % 3 == 0 then "7A6CF0" elseif i % 3 == 1 then "4AB45F" else "6BD67C", { shadow = false })
	end

	-- plaza
	disc(ground, O, 178, -0.3, 3, "2B3350")
	disc(ground, O, 176, -0.15, 3, "65DFFF", { material = "Neon", shadow = false })
	disc(ground, O, 172, 0, 3, "DCE5F7")
	disc(ground, O, 118, 0.12, 3, "2350C9")
	disc(ground, O, 116.6, 0.2, 3, "C9D6F2")
	-- golden ring road, like on the reference
	for i = 1, 60 do
		local cf = polar(O, i * 6, 104, 0.24)
		part(ground, V(10.4, 0.4, 13), cf, if i % 2 == 0 then "FFC93A" else "F0B52A")
		if i % 2 == 0 then
			part(ground, V(2.4, 0.42, 5), cf * CFrame.new(0, 0.03, 0), "FFE9A8", { shadow = false })
		end
	end
	disc(ground, O, 94, 0.3, 3, "65DFFF", { material = "Neon", shadow = false })
	disc(ground, O, 93, 0.4, 3, "EDF2FF")
	for i = 1, 16 do
		part(ground, V(1.2, 0.3, 60), polar(O, i * 22.5, 62, 0.34), "B7C6EA", { shadow = false })
	end
	disc(ground, O, 34, 0.7, 3, "397BFF")
	disc(ground, O, 32.6, 0.85, 3, "F4F7FF")
	disc(ground, O, 22, 1.1, 3, "2B3350")
	prop(port, "HoloGlobe", Kit.at(0, 1.1, 0), 1.5)

	point(port, "Arrival", polar(O, 180, 58, 0.5) * CFrame.Angles(0, 0, 0), V(6, 1, 6))

	-- shops: angle 0 is +Z, players arrive at -Z
	for _, s in
		{
			{ "ShopRockets", -42, "Rockets", "Rockets", "Ракеты" },
			{ "ShopUpgrades", 0, "Upgrades", "Upgrades", "Улучшения" },
			{ "ShopPets", 42, "Pets", "Pets", "Питомцы" },
		}
	do
		local cf = polar(O, s[2], 138, 0)
		prop(port, s[1], cf, 1.25)
		local desk = point(port, s[1] .. "Desk", cf * CFrame.new(0, 5, -22), V(12, 4, 6))
		prompt(desk, "Open", s[4], s[5], s[3], 22)
	end
	local capsule = polar(O, 62, 128, 0)
	disc(ground, capsule.Position, 9, 1, 2, "824DFF")
	local c1 = prop(port, "CapsuleOrbit", capsule * CFrame.new(0, 1, 0), 1.3, { attributes = { Spin = 20 } })
	prompt(c1, "Hatch", "Open capsule", "Открыть капсулу", "Orbit", 18)

	-- leaderboards
	for i, board in { "Distance", "Launches", "Coins", "Rebirths", "RareRockets" } do
		local cf = polar(O, 98 + i * 14 - 14, 150, 0)
		prop(port, "Board", cf, 1.1, { name = "Board" .. board })
		-- surface for the client list, front looks at the plaza
		point(port, "Surface" .. board, cf * CFrame.new(0, 11.9, -0.95), V(24.6, 15.4, 0.2), { Board = board }, "Leaderboard")
	end

	-- group launch pads
	local pads = Kit.folder(port, "Pads")
	for i = 1, 6 do
		local angle = -150 + (i - 1) * 17
		local cf = polar(O, angle, 250, 0)
		pad(pads, "Pad" .. i, cf)
		Kit.road(ground, polar(O, angle, 172).Position, polar(O, angle, 226).Position, 14, 0, "AEBCE0", "65DFFF")
		prop(port, "Gantry", cf * CFrame.new(23, 0.6, 6), 1)
	end
	local console = polar(O, -107, 156, 0)
	disc(ground, console.Position, 13, 0.5, 2, "397BFF")
	local gc = prop(port, "Terminal", console * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, 0), 1.6, { name = "GroupConsole" })
	prompt(gc, "Group", "Group launch", "Общий запуск", "", 22)

	-- portal of the Galaxy event
	local portal = polar(O, -68, 146, 0)
	disc(ground, portal.Position, 17, 0.5, 2, "4B2AA8")
	prop(port, "PortalGate", portal * CFrame.new(0, 0.5, 0), 1.1)
	local pp = point(port, "Portal", portal * CFrame.new(0, 13, 0), V(18, 18, 1), nil, "PortalSurface")
	prompt(pp, "Portal", "Enter portal", "Войти в портал", "", 20)

	prop(port, "ControlTower", polar(O, 21, 205, -1), 1.35)
	prop(port, "ControlTower", polar(O, 172, 232, -1), 0.8)
	for i = 0, 9 do
		prop(port, "SkyArch", CFrame.new(0, -4, 0) * CFrame.Angles(0, math.rad(i * 36 + 9), 0), 1, { solid = false })
	end
	prop(port, "PinkCruiser", Kit.at(-165, 104, 120, 118), 1.25, { solid = false, attributes = { Float = 3 } })
	prop(port, "PinkCruiser", Kit.at(230, 150, -210, -40), 0.8, { solid = false, attributes = { Float = 4 } })
	for i, f in { { 250, 90, 210, 1.5 }, { -290, 120, -120, 1.9 }, { 90, 150, 330, 2.3 }, { -120, 170, -340, 1.7 }, { 360, 130, -60, 1.6 } } do
		prop(port, "FloatingIsland", Kit.at(f[1], f[2], f[3], i * 50), f[4], { solid = false, attributes = { Float = 2 + i % 3 } })
	end
	-- furniture
	for i = 1, 12 do
		local a = i * 30 + 15
		prop(port, "Lamp", polar(O, a, 122, 0), 1.1)
		prop(port, if i % 2 == 0 then "Planter" else "Bench", polar(O, a, 80, 0.4) * CFrame.Angles(0, math.pi, 0), 1.2)
	end
	for _, c in { { 24, 118 }, { 27, 122 }, { 70, 150 }, { -88, 158 }, { -84, 162 } } do
		prop(port, "Crate", polar(O, c[1], c[2], 0), 1.1)
	end
	prop(port, "Dish", polar(O, 14, 172, 0), 1.8)
	for i = 0, 2 do
		prop(port, "FuelTank", polar(O, -28 - i * 4, 186, -1), 1.8)
	end

	---------------------------------------------------------------- personal bases
	local bases = Kit.folder(map, "PersonalBases")
	local avoid = { { O, 196 } }
	for i = 1, 6 do
		table.insert(avoid, { polar(O, -150 + (i - 1) * 17, 250).Position, 32 })
	end
	for i = 1, 8 do
		local angle = i * 45 - 22.5
		local cf = polar(O, angle, 480, 0)
		local base = Kit.folder(bases, "Base" .. i, "Model")
		local floor = Kit.folder(base, "Floor")
		local B = function(x, y, z, deg)
			return cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(deg or 0), 0)
		end
		part(floor, V(132, 6, 132), B(0, -3.4, 0), "2B3350")
		part(floor, V(130, 6, 130), B(0, -3.15, 0), "65DFFF", { material = "Neon", shadow = false })
		part(floor, V(127, 6, 127), B(0, -3, 0), "DCE5F7")
		part(floor, V(100, 0.4, 100), B(0, 0, 0), "C3D0EE")
		part(floor, V(18, 0.4, 44), B(0, 0.12, -42), "FFC93A")
		for k = 0, 4 do
			part(floor, V(3, 0.42, 5), B(0, 0.15, -60 + k * 8), "FFE9A8", { shadow = false })
		end
		point(base, "Center", B(0, 0.2, 0), V(4, 1, 4))
		local sp = Kit.part(base, V(12, 1, 12), B(0, 0.1, -48), "397BFF", { class = "SpawnLocation", name = "Spawn" })
		sp.Neutral = false
		sp.Enabled = true
		sp.AllowTeamChangeOnTouch = false
		sp.Duration = 0
		-- the launch pad (kept inside the base model as "Pad")
		disc(floor, B(0, 0, -4).Position, 20, 0.7, 1.4, "397BFF")
		prop(base, "LaunchPad", B(0, 0.7, -4), 1)
		disc(floor, B(0, 0, -4).Position, 16.5, 2.3, 1.6, "2B3350", { transparency = 1, name = "PadFloor" })
		local padPart = point(base, "Pad", B(0, 2.5, -4), V(4, 1, 4), nil, "LaunchPad")
		prompt(padPart, "Launch", "Launch", "Запуск", "", 34)
		prop(base, "Hangar", B(0, 0.2, 40), 0.95)
		point(base, "HangarRocket", B(0, 0.4, 40), V(2, 1, 2))
		terminal(base, "RocketTerminal", B(-30, 0.2, -26, 25), "Rockets", "Rockets", "Ракеты")
		terminal(base, "UpgradeTerminal", B(30, 0.2, -26, -25), "Upgrades", "Upgrades", "Улучшения")
		terminal(base, "BaseTerminal", B(30, 0.2, -42, -40), "Base", "My base", "Моя база")
		prop(base, "Board", B(-44, 0.2, -4, -90), 0.62, { name = "StatsBoard" })
		point(base, "StatsSurface", B(-44, 0.2, -4, -90) * CFrame.new(0, 6.7, -0.55), V(13.9, 8.7, 0.2), nil, "StatsSurface")
		point(base, "Sign", B(0, 26, -66), V(2, 2, 2), nil, "BaseSign")
		local slots = Kit.folder(base, "Slots")
		for k, s in { { -54, -30 }, { 54, -30 }, { -54, -50 }, { 54, -50 }, { -52, 44 }, { 52, 48 }, { 52, -10 }, { -34, 56 } } do
			point(slots, tostring(k), B(s[1], 0.2, s[2]), V(4, 1, 4), nil, "DecorSlot")
		end
		for k = -1, 1, 2 do
			for j = 0, 3 do
				prop(base, "Fence", B(k * 62.5, 0, -46 + j * 30, 90), 1.6, { deco = false })
			end
			prop(base, "Lamp", B(k * 14, 0, -58, 90 + k * 90), 0.9)
		end
		Kit.road(ground, polar(O, angle, 172).Position, polar(O, angle, 414).Position, 20, 0, "AEBCE0", "FFD34E")
		table.insert(avoid, { cf.Position, 98 })
		for r = 200, 400, 25 do
			table.insert(avoid, { polar(O, angle, r).Position, 14 })
		end
	end
	local nature = Kit.folder(port, "Nature")
	Kit.scatter(nature, O, 11, {
		{ "MushroomGiant", 16, 1.1, 2.1, 30 },
		{ "MushroomFlat", 14, 1, 1.9, 26 },
		{ "RockBig", 14, 1, 2.4, 16 },
		{ "MushroomSmall", 40, 0.9, 1.9, 9 },
		{ "RockSmall", 26, 0.9, 2, 5, true },
		{ "GrassTuft", 90, 1, 2.2, 3, true },
	}, 190, 620, avoid, -1.2)
	relics(port, "Earth", {
		polar(O, 21, 238, -1).Position,
		polar(O, 200, 590, -1).Position,
		polar(O, 90, 600, -1).Position,
		polar(O, -75, 330, -1).Position,
		polar(O, 135, 388, -1).Position + V(26, 0, 0),
	})
	Kit.border(port, O, 632)
end

------------------------------------------------------------------ helper for the planets
local worldsFolder = Kit.folder(map, "Worlds")

local function planet(id, radius, top, edge, under, patches, seed)
	marks[id] = #Kit.dump + 1
	local world = Worlds.ById[id]
	local O = world.center
	local folder = Kit.folder(worldsFolder, id)
	local ground = Kit.folder(folder, "Ground")
	disc(ground, O, radius, 0, 20, top)
	disc(ground, O, radius + 10, -1.4, 16, edge)
	disc(ground, O, radius - 30, -16, 60, under)
	local rng = Kit.rng(seed)
	for i = 1, 40 do
		local cf = polar(O, rng:NextNumber(0, 360), rng:NextNumber(30, radius - 30))
		disc(ground, cf.Position, rng:NextNumber(14, 52), 0.05 + i * 0.006, 0.5, patches[i % #patches + 1], { shadow = false })
	end
	Kit.border(folder, O, radius - 6)
	return folder, ground, O
end

-- Arrival zone and the launch pad of a planet. Returns circles the scatter must keep free.
local function arrival(folder, ground, O, body, accent)
	point(folder, "Arrival", Kit.at(O.X, 0.6, O.Z + 60, 0), V(6, 1, 6))
	disc(ground, O + V(0, 0, 60), 20, 0.55, 2, body)
	disc(ground, O + V(0, 0, 60), 21, 0.42, 2, accent, { material = "Neon", shadow = false })
	Kit.road(ground, O + V(0, 0, 42), O + V(0, 0, -2), 13, 0.45, body, accent)
	local pads = Kit.folder(folder, "Pads")
	pad(pads, "Pad1", Kit.at(O.X, 0, O.Z - 28, 180), body)
	prop(folder, "Gantry", Kit.at(O.X + 24, 0.6, O.Z - 34, 0), 1)
	terminal(folder, "RocketTerminal", Kit.at(O.X - 17, 0.4, O.Z + 34, -120), "Rockets", "Rockets", "Ракеты")
	terminal(folder, "UpgradeTerminal", Kit.at(O.X + 17, 0.4, O.Z + 34, 120), "Upgrades", "Upgrades", "Улучшения")
	return { { O + V(0, 0, -28), 40 }, { O + V(0, 0, 60), 34 }, { O + V(0, 0, 20), 22 } }
end

------------------------------------------------------------------ MOON
do
	local folder, ground, O = planet("Moon", 330, "B9BED2", "8C92AE", "5C6284", { "AAB0C8", "C6CBDD", "9FA5C0" }, 21)
	local avoid = arrival(folder, ground, O, "DCE5F7", "65DFFF")
	-- crater field with walkable rims
	for i, c in { { 130, 110, 2.2 }, { -150, 90, 1.7 }, { -100, -170, 2.5 }, { 170, -110, 1.5 }, { 20, 210, 1.3 }, { -230, -40, 1.2 } } do
		local pos = O + V(c[1], 0.3, c[2])
		prop(folder, "CraterRim", CFrame.new(pos) * CFrame.Angles(0, i, 0), c[3])
		for k = 1, 16 do
			part(folder, V(7.2 * c[3], 3.2 * c[3], 5 * c[3]), polar(pos, k * 22.5, 16.4 * c[3], 1.5 * c[3]), nil, { transparency = 1, name = "Hitbox" })
		end
		table.insert(avoid, { pos, 26 * c[3] })
	end
	-- the base
	local base = O + V(85, 0, -30)
	prop(folder, "MoonDome", CFrame.new(base) * CFrame.Angles(0, math.rad(90), 0), 1.5)
	prop(folder, "MoonDome", CFrame.new(base + V(46, 0, 34)) * CFrame.Angles(0, math.rad(60), 0), 1)
	prop(folder, "Dish", CFrame.new(base + V(8, 0, 44)), 1.5)
	for i = 0, 3 do
		prop(folder, "SolarPanel", CFrame.new(base + V(-14 + i * 18, 0, -46)), 1.3)
	end
	table.insert(avoid, { base, 62 })
	prop(folder, "Lander", Kit.at(O.X - 78, 0.4, O.Z - 34, 40), 1.4)
	prop(folder, "MoonFlag", Kit.at(O.X - 60, 0.4, O.Z - 52, 0), 1.2)
	prop(folder, "Rover", Kit.at(O.X - 52, 0.4, O.Z + 24, 70), 1.3)
	table.insert(avoid, { O + V(-70, 0, -30), 34 })
	Kit.scatter(folder, O, 5, { { "MoonRock", 26, 0.9, 3.4, 14 }, { "RockSmall", 26, 0.8, 1.8, 4, true } }, 70, 318, avoid)
	local gp = Kit.prop(folder, "PlanetEarth", Kit.at(O.X + 260, 260, O.Z - 900, 30), 13, { solid = false, attributes = { Spin = 1 } })
	gp.Name = "SkyPlanet"
	relics(folder, "Moon", { O + V(130, 0.3, 110), O + V(-150, 0.3, 90), O + V(-100, 0.3, -170), O + V(170, 0.3, -110), O + V(-292, 0, 60) })
end

------------------------------------------------------------------ MARS
do
	local folder, ground, O = planet("Mars", 340, "D9623A", "A8412F", "7A2E26", { "CC5834", "E37848", "BF4E30" }, 33)
	local avoid = arrival(folder, ground, O, "FFE9CC", "FF8A2B")
	-- canyon walls
	for i = 1, 14 do
		local a = i * 25.7
		prop(folder, if i % 3 == 0 then "MarsSpire" else "Mesa", polar(O, a, 284 + (i % 2) * 18, -2) * CFrame.Angles(0, i, 0), 1 + (i % 4) * 0.22)
		table.insert(avoid, { polar(O, a, 290).Position, 40 })
	end
	for _, r in { { -96, 40, 20, 1.5 }, { 112, 104, -50, 1.8 }, { 20, -190, 85, 2.1 } } do
		prop(folder, "RockArch", Kit.at(O.X + r[1], 0, O.Z + r[2], r[3]), r[4])
		table.insert(avoid, { O + V(r[1], 0, r[2]), 36 * r[4] / 1.5 })
	end
	prop(folder, "Greenhouse", Kit.at(O.X + 92, 0.3, O.Z - 20, 90), 1.2)
	prop(folder, "Greenhouse", Kit.at(O.X + 92, 0.3, O.Z - 68, 90), 1.2)
	prop(folder, "MoonDome", Kit.at(O.X + 140, 0.3, O.Z - 40, 90), 1)
	prop(folder, "MarsDrill", Kit.at(O.X - 90, 0.2, O.Z - 60, 0), 1.4)
	prop(folder, "Rover", Kit.at(O.X - 60, 0.4, O.Z - 30, 110), 1.3)
	table.insert(avoid, { O + V(110, 0, -44), 58 })
	table.insert(avoid, { O + V(-84, 0, -56), 26 })
	-- trial: a slalom through the arches, over two rows of stones
	local track = {
		V(-40, 0, 60),
		V(-96, 0, 40),
		V(-160, 0, 60),
		V(-196, 0, 0),
		V(-170, 0, -70),
		V(-120, 0, -130),
		V(-50, 0, -170),
		V(20, 0, -190),
		V(90, 0, -180),
		V(150, 0, -130),
		V(190, 0, -60),
	}
	local points = {}
	for i, v in track do
		points[i] = O + v
		table.insert(avoid, { O + v, 16 })
	end
	trial(folder, "Mars", points, "Start the trial", "Начать испытание")
	Kit.scatter(folder, O, 7, { { "MarsCrystal", 16, 0.9, 2, 12 }, { "RockSmall", 24, 0.8, 1.6, 4, true }, { "Mesa", 5, 0.3, 0.5, 20 } }, 70, 250, avoid)
	relics(folder, "Mars", { O + V(112, 0.3, 128), O + V(-226, 0, -40), O + V(20, 0, -222), O + V(168, 0.3, -84), O + V(-150, 0, 150) })
end

------------------------------------------------------------------ CRYSTAL
do
	local folder, ground, O = planet("Crystal", 330, "5B3BC0", "4B2AA8", "2E1870", { "6A48D4", "8455E8", "4E33AE" }, 44)
	local avoid = arrival(folder, ground, O, "E8DDFF", "FF6FD0")
	for i, g in { { -110, -70, 1.6 }, { 140, -120, 2 }, { -170, 120, 1.9 }, { 160, 130, 1.5 }, { 10, -230, 2.3 } } do
		prop(folder, "CrystalGiant", Kit.at(O.X + g[1], -1, O.Z + g[2], i * 70), g[3])
		table.insert(avoid, { O + V(g[1], 0, g[2]), 26 * g[3] })
	end
	for _, r in { { 0, 100, 0, 1.6 }, { -80, 40, 60, 1.3 }, { 90, 10, -70, 1.4 } } do
		prop(folder, "CrystalArch", Kit.at(O.X + r[1], 0, O.Z + r[2], r[3]), r[4])
		table.insert(avoid, { O + V(r[1], 0, r[2]), 30 })
	end
	-- glowing river
	for i = 0, 26 do
		local a = i * 9 - 60
		local cf = polar(O, a, 205 + math.sin(i * 0.8) * 18, 0.3)
		part(
			ground,
			V(34, 0.4, 16),
			cf * CFrame.Angles(0, math.rad(math.cos(i * 0.8) * 14), 0),
			if i % 2 == 0 then "65DFFF" else "7DE6FF",
			{ material = "Neon", shadow = false, collide = false }
		)
	end
	local cap = O + V(-46, 0, 78)
	disc(ground, cap, 9, 1, 2, "FF6FC1")
	local c = prop(folder, "CapsuleCrystal", CFrame.new(cap + V(0, 1, 0)) * CFrame.Angles(0, math.rad(150), 0), 1.3, { attributes = { Spin = 20 } })
	prompt(c, "Hatch", "Open capsule", "Открыть капсулу", "Crystal", 18)
	table.insert(avoid, { cap, 18 })
	local points = {}
	for i = 0, 10 do
		local pos = polar(O, 40 + i * 27, 120 + (i % 2) * 46).Position
		table.insert(points, pos)
		table.insert(avoid, { pos, 16 })
	end
	trial(folder, "Crystal", points, "Start the trial", "Начать испытание")
	Kit.scatter(folder, O, 9, {
		{ "VioletShroom", 16, 1, 2.2, 18 },
		{ "CrystalCluster", 30, 0.8, 2.2, 11 },
		{ "SpiralPlant", 22, 0.9, 1.9, 9 },
		{ "GlowBulb", 34, 0.7, 1.5, 7 },
		{ "GrassTuft", 60, 1, 2, 3, true },
	}, 64, 318, avoid)
	for i, f in { { -200, 110, 150 }, { 220, 130, -40 }, { 40, 150, -300 } } do
		prop(folder, "CrystalCluster", Kit.at(O.X + f[1], f[2], O.Z + f[3], i * 40) * CFrame.Angles(math.pi, 0, 0), 2.6, { solid = false, attributes = { Float = 4 } })
	end
	prop(folder, "PlanetIce", Kit.at(O.X - 700, 420, O.Z - 800, 0), 18, { solid = false, attributes = { Spin = 1 } })
	relics(folder, "Crystal", { O + V(-150, 0, -112), O + V(196, 0, -150), O + V(-222, 0, 160), O + V(206, 0, 160), O + V(0, 0, -292) })
end

------------------------------------------------------------------ ICE
do
	local folder, ground, O = planet("Ice", 340, "F2FAFF", "BDEBFF", "6CB9F2", { "E2F3FF", "FFFFFF", "D3ECFC" }, 55)
	local avoid = arrival(folder, ground, O, "C9E4FA", "397BFF")
	for i = 1, 11 do
		prop(folder, "Glacier", polar(O, i * 32.7, 296, -3) * CFrame.Angles(0, i * 0.4, 0), 1.2 + (i % 3) * 0.4)
		table.insert(avoid, { polar(O, i * 32.7, 296).Position, 52 })
	end
	-- frozen lake
	disc(ground, O + V(-120, 0, -110), 70, 0.42, 0.7, "9ADCFF", { material = "Ice" })
	disc(ground, O + V(-120, 0, -110), 52, 0.46, 0.7, "7CCBF7", { material = "Ice" })
	table.insert(avoid, { O + V(-120, 0, -110), 58 })
	-- frozen station
	local st = O + V(130, 0, -60)
	prop(folder, "MoonDome", CFrame.new(st) * CFrame.Angles(0, math.rad(80), 0), 1.3)
	prop(folder, "FrozenPod", CFrame.new(st + V(-6, 0, 58)) * CFrame.Angles(0, math.rad(-50), 0), 1.6)
	prop(folder, "SnowMound", CFrame.new(st + V(26, 0, 0)), 1.6)
	prop(folder, "Dish", CFrame.new(st + V(30, 0, -44)), 1.5)
	table.insert(avoid, { st, 50 })
	table.insert(avoid, { st + V(-6, 0, 58), 30 })
	for _, g in { { -70, 100, 160 }, { -104, 124, 120 }, { -60, 140, 200 } } do
		prop(folder, "Igloo", Kit.at(O.X + g[1], 0.2, O.Z + g[2], g[3]), 1.2)
		table.insert(avoid, { O + V(g[1], 0, g[2]), 18 })
	end
	-- ice cave: a tunnel of arches with a roof of snow
	for i = 0, 5 do
		local cf = Kit.at(O.X + 70 + i * 4, 0, O.Z + 120 + i * 17, 12)
		prop(folder, "IceArch", cf, 1.35)
		if i < 5 then
			prop(folder, "SnowMound", cf * CFrame.new(0, 33, 8), 2, { solid = false })
		end
		table.insert(avoid, { cf.Position, 34 })
	end
	local track = {
		V(-34, 0, 72),
		V(-90, 0, 60),
		V(-150, 0, 20),
		V(-190, 0, -50),
		V(-150, 0, -120),
		V(-90, 0, -160),
		V(-20, 0, -180),
		V(50, 0, -150),
		V(80, 0, -90),
		V(76, 0, -20),
		V(66, 0, 50),
		V(72, 0, 122),
		V(88, 0, 196),
	}
	local points = {}
	for i, v in track do
		points[i] = O + v
		table.insert(avoid, { O + v, 14 })
	end
	trial(folder, "Ice", points, "Start the trial", "Начать испытание")
	Kit.scatter(
		folder,
		O,
		13,
		{ { "SnowPine", 44, 0.9, 2.1, 10 }, { "IceSpikes", 26, 0.8, 2, 11 }, { "SnowMound", 14, 0.8, 1.8, 14, true }, { "RockSmall", 14, 0.8, 1.6, 4, true } },
		66,
		262,
		avoid
	)
	relics(folder, "Ice", { O + V(-120, 0.4, -110), O + V(90, 0.2, 206), O + V(172, 0, -60), O + V(-100, 0, 160), O + V(-10, 0, -240) })
end

------------------------------------------------------------------ GOLDEN
do
	local folder, ground, O = planet("Golden", 340, "F2D9A0", "D98A1F", "8A5638", { "EBCB86", "F8E6BC", "E2BC70" }, 66)
	local avoid = arrival(folder, ground, O, "FFFFFF", "FFD34E")
	-- processional way to the ziggurat
	local zig = O + V(0, 0, -210)
	prop(folder, "Ziggurat", CFrame.new(zig) * CFrame.Angles(0, math.pi, 0), 1.5)
	for i = 0, 11 do -- steps to walk on
		part(folder, V(18, 3 * (12 - i), 3.9), CFrame.new(zig + V(0, 1.5 * (12 - i), 79.5 - i * 3.82)), nil, { transparency = 1, name = "Hitbox" })
	end
	table.insert(avoid, { zig, 90 })
	Kit.road(ground, O + V(0, 0, -56), O + V(0, 0, -128), 18, 0.4, "FFFFFF", "FFD34E")
	table.insert(avoid, { O + V(0, 0, -95), 32 })
	for i = 0, 3 do
		for _, s in { -1, 1 } do
			prop(folder, "GoldPillar", Kit.at(O.X + s * 17, 0.3, O.Z - 66 - i * 18, 0), 1.2)
		end
	end
	prop(folder, "GoldGate", Kit.at(O.X, 0.3, O.Z + 96, 0), 1.6)
	table.insert(avoid, { O + V(0, 0, 96), 34 })
	for _, g in { { -120, 0, 1.6 }, { 120, 0, 1.6 }, { -190, -120, 2 }, { 190, -120, 2 }, { -150, 150, 1.8 }, { 150, 150, 1.8 } } do
		prop(folder, "Obelisk", Kit.at(O.X + g[1], 0, O.Z + g[2], 0), g[3])
		table.insert(avoid, { O + V(g[1], 0, g[2]), 22 })
	end
	prop(folder, "Astrolabe", Kit.at(O.X - 80, 0.3, O.Z + 60, 0), 1.7, { attributes = { Spin = 6 } })
	prop(folder, "Astrolabe", Kit.at(O.X + 210, 0.3, O.Z + 20, 0), 2.6, { attributes = { Spin = -5 } })
	table.insert(avoid, { O + V(-80, 0, 60), 30 })
	table.insert(avoid, { O + V(210, 0, 20), 44 })
	local cap = O + V(48, 0, 78)
	disc(ground, cap, 9, 1, 2, "1C2C6B")
	local c = prop(folder, "CapsuleGolden", CFrame.new(cap + V(0, 1, 0)) * CFrame.Angles(0, math.rad(-150), 0), 1.3, { attributes = { Spin = 20 } })
	prompt(c, "Hatch", "Open capsule", "Открыть капсулу", "Golden", 18)
	table.insert(avoid, { cap, 18 })
	local points = {}
	for i = 0, 12 do
		local pos = polar(O, 60 + i * 20, 158 + (i % 2) * 30).Position
		-- the part of the track in front of the ziggurat goes around it
		table.insert(points, if pos.Z < O.Z - 105 then V(pos.X, 0, O.Z - 105) else pos)
		table.insert(avoid, { points[#points], 14 })
	end
	trial(folder, "Golden", points, "Start the trial", "Начать испытание")
	Kit.scatter(
		folder,
		O,
		17,
		{ { "GoldTree", 40, 1, 2, 13 }, { "GoldPillar", 14, 0.7, 1.3, 9 }, { "RockSmall", 16, 0.8, 1.6, 4, true }, { "Obelisk", 8, 0.5, 0.8, 14 } },
		72,
		322,
		avoid
	)
	for i, f in { { -230, 120, 90 }, { 240, 140, -90 } } do
		prop(folder, "Astrolabe", Kit.at(O.X + f[1], f[2], O.Z + f[3], i * 60), 2.2, { solid = false, attributes = { Float = 4 } })
	end
	relics(folder, "Golden", { zig + V(0, 36.4, 0), O + V(-190, 0, -150), O + V(190, 0, -150), O + V(-150, 0, 182), O + V(300, 0, 20) })
end

------------------------------------------------------------------ GALAXY (event location)
do
	marks.Galaxy = #Kit.dump + 1
	local O = V(0, 0, 6000)
	local folder = Kit.folder(worldsFolder, "Galaxy")
	local orbs = Kit.folder(folder, "Orbs")
	disc(folder, O, 60, 0, 8, "2E1870")
	disc(folder, O, 61, -0.4, 7, "FF6FD0", { material = "Neon", shadow = false })
	disc(folder, O, 40, 0.1, 1, "4B2AA8")
	point(folder, "Arrival", CFrame.new(O + V(0, 0.5, 20)), V(6, 1, 6))
	local exit = prop(folder, "PortalGate", CFrame.new(O + V(0, 0, 46)), 0.8, { name = "Exit" })
	prompt(exit, "LeavePortal", "Return", "Вернуться", "", 16)
	local n = 0
	for ring = 1, 3 do
		for i = 1, ring * 5 do
			local cf = polar(O, 360 / (ring * 5) * i + ring * 20, 50 + ring * 46, ring * 5)
			local size = 26 - ring * 3
			disc(folder, cf.Position, size, 0, 5, if i % 2 == 0 then "4B2AA8" else "2350C9")
			disc(folder, cf.Position, size + 0.7, -0.5, 4, if ring % 2 == 0 then "65DFFF" else "A06BFF", { material = "Neon", shadow = false })
			point(orbs, tostring(n + 1), cf * CFrame.new(0, 4, 0))
			n += 1
			if i % 2 == 0 then
				prop(folder, "CrystalCluster", cf * CFrame.new(size * 0.55, 0, 0), 0.7)
			end
		end
	end
	prop(folder, "Sun", CFrame.new(O + V(0, 300, -900)), 12, { solid = false })
end

local function count(instance)
	local n = 1
	for _, child in instance:GetChildren() do
		n += count(child)
	end
	return n
end

fs.writeFile(Loader.root .. "assets/Map.rbxm", roblox.serializeModel({ map }))
local dumpPath = process.env.RE_DUMP
if dumpPath then
	fs.writeFile(dumpPath, serde.encode("json", { items = Kit.dump, marks = marks }))
end
print("instances:", count(map), "drawn items:", #Kit.dump)
