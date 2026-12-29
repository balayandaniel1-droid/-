-- lune run map/build : writes assets/Map.rbxm (Workspace.Map: ground, streets, invisible walls) and GC_DUMP=<file> for the preview.
-- Houses are not in it: every client builds them from src/shared/City (client/World/Scenery), so the game loads quickly.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Loader = require("../tests/loader")
local ctx = Loader.context()
local Shared = Loader.tree("src/shared", "Shared")
local City = ctx.require(Shared.City)
local V = Vector3.new

local dump = {}
local map = Instance.new("Folder")
map.Name = "Map"
local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = map
	return f
end
local ground, marks, walls, sea = folder("Ground"), folder("Marks"), folder("Walls"), folder("Sea")

local function part(parent, size, cframe, hex, options)
	options = options or {}
	local p = Instance.new("Part")
	p.Name = options.name or "Block"
	p.Size, p.CFrame, p.Color = size, cframe, Color3.fromHex(hex or "FFFFFF")
	p.Material = Enum.Material[options.material or "SmoothPlastic"]
	p.Anchored = true
	p.Transparency = options.clear or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CastShadow = options.shadow == true
	if options.collide == false then
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	end
	p.Parent = parent
	if not options.clear or options.clear < 1 then
		table.insert(
			dump,
			{
				k = "part",
				shape = "Block",
				size = { size.X, size.Y, size.Z },
				cf = { cframe:GetComponents() },
				color = p.Color:ToHex(),
				mat = options.material or "SmoothPlastic",
				tr = options.clear or 0,
			}
		)
	end
	return p
end
-- A plate with its top at `top`.
local function slab(parent, x0, x1, z0, z1, top, thick, hex, options)
	return part(parent, V(x1 - x0, thick, z1 - z0), CFrame.new((x0 + x1) / 2, top - thick / 2, (z0 + z1) / 2), hex, options)
end

local XS, ZS, half, walk = City.XS, City.ZS, City.ROAD / 2, City.WALK
local ASPHALT, PAVE, KERB, LINE, YELLOW = "4A5262", "C6BFB1", "E4DDCF", "EDF0F2", "F2C14E"

-- ground: streets are what lies under everything, blocks stand a little higher
slab(ground, -480, City.SHORE_X, -460, City.SHORE_Z, 0, 6, ASPHALT, { name = "Street" })
slab(ground, City.PIER.x0, City.PIER.x1, City.PIER.z0, City.PIER.z1, 0, 6, "B9AF9F", { name = "Pier" })
for i = 0, 9 do
	slab(marks, City.PIER.x0 + i * 10 - 0.3, City.PIER.x0 + i * 10 + 0.3, City.PIER.z0, City.PIER.z1, 0.05, 0.1, "8F8676", { collide = false })
end
part(sea, V(3000, 2, 3000), CFrame.new(300, -9, 300), "2F8FA6", { collide = false, name = "Sea" })

local GROUND = { "BFD0A8", "93BE79", "D8C9A8", "CFC4B0", "D9D2C2", "B9C0C4", "BFD0A8", "B4AFA6", "B4AFA6" }
local TOP = 0.35 -- height of a kerb: a car does not feel it (City.height knows only the jumps)
for j = 1, 3 do
	for i = 1, 3 do
		local x, z, hx, hz = City.block(i, j)
		slab(ground, x - hx - walk, x + hx + walk, z - hz - walk, z + hz + walk, TOP - 0.05, 1, KERB, { name = "Kerb" })
		slab(ground, x - hx - walk + 0.8, x + hx + walk - 0.8, z - hz - walk + 0.8, z + hz + walk - 0.8, TOP, 1, PAVE, { name = "Pavement" })
		slab(ground, x - hx, x + hx, z - hz, z + hz, TOP + 0.05, 1, GROUND[(j - 1) * 3 + i], { name = "Yard" })
	end
end
-- behind the outer streets: pavements and the gardens of the edge
slab(ground, -480, XS[1] - half, -460, City.SHORE_Z, TOP, 1, PAVE, { name = "Pavement" })
slab(ground, XS[1] - half, City.SHORE_X, -460, ZS[1] - half, TOP, 1, PAVE, { name = "Pavement" })
slab(ground, XS[4] + half, City.SHORE_X, ZS[1] - half, City.SHORE_Z, TOP, 1, "D9C7A2", { name = "Promenade" })
slab(ground, XS[1] - half, XS[4] + half, ZS[4] + half, City.SHORE_Z, TOP, 1, "D9C7A2", { name = "Promenade" })
for i = 0, 27 do -- boards of the promenade
	local z = ZS[1] + 10 + i * 24
	slab(marks, XS[4] + half + 8, City.SHORE_X - 6, z, z + 0.6, TOP + 0.06, 0.1, "B79F74", { collide = false })
end
-- wall along the sea with an opening for the pier
for _, w in
	{
		{ City.SHORE_X - 2, City.SHORE_X, -460, City.PIER.z0 },
		{ City.SHORE_X - 2, City.SHORE_X, City.PIER.z1, City.SHORE_Z },
		{ -480, City.SHORE_X, City.SHORE_Z - 2, City.SHORE_Z },
	}
do
	slab(ground, w[1], w[2], w[3], w[4], 3.2, 3.2, "EDE3D0", { name = "SeaWall", shadow = true })
	slab(ground, w[1] - 0.4, w[2] + 0.4, w[3] - 0.4, w[4] + 0.4, 3.8, 0.6, "C8744A", { name = "SeaWall" })
end

-- lines on the streets
local function dashes(vertical, at, from, to)
	local s = from + 6
	while s < to - 6 do
		if vertical then
			slab(marks, at - 0.35, at + 0.35, s, s + 8, 0.06, 0.1, YELLOW, { collide = false })
		else
			slab(marks, s, s + 8, at - 0.35, at + 0.35, 0.06, 0.1, YELLOW, { collide = false })
		end
		s += 18
	end
end
local cross = half + walk + 3 -- zebras lie behind the corners
for _, x in XS do
	for j = 1, #ZS - 1 do
		dashes(true, x, ZS[j] + cross + 4, ZS[j + 1] - cross - 4)
	end
end
for _, z in ZS do
	for i = 1, #XS - 1 do
		dashes(false, z, XS[i] + cross + 4, XS[i + 1] - cross - 4)
	end
end
for i, x in XS do
	for j, z in ZS do
		for k = -3, 3 do
			for _, s in { 1, -1 } do
				if (s == 1 and j < #ZS) or (s == -1 and j > 1) then
					slab(marks, x + k * 4.4 - 1.1, x + k * 4.4 + 1.1, z + s * (half + 6) - 3.4, z + s * (half + 6) + 3.4, 0.06, 0.1, LINE, { collide = false })
				end
				if (s == 1 and i < #XS) or (s == -1 and i > 1) then
					slab(marks, x + s * (half + 6) - 3.4, x + s * (half + 6) + 3.4, z + k * 4.4 - 1.1, z + k * 4.4 + 1.1, 0.06, 0.1, LINE, { collide = false })
				end
			end
		end
	end
end
-- Clock Square: a star of the winds
do
	local x, z = City.block(2, 2)
	for i = 0, 7 do
		local long = if i % 2 == 0 then 44 else 30
		local cf = CFrame.new(x, TOP + 0.1, z) * CFrame.Angles(0, math.rad(i * 45), 0) * CFrame.new(0, 0, -long / 2 - 12)
		part(marks, V(if i % 2 == 0 then 6 else 3.4, 0.12, long), cf, if i % 2 == 0 then "2B7F86" else "C8744A", { collide = false })
	end
end
-- parking place in front of the garage
do
	local d = City.depot
	for i = -2, 2 do
		slab(marks, d.x + i * 14 - 7.3, d.x + i * 14 - 6.7, d.z - 11, d.z + 11, TOP + 0.12, 0.1, YELLOW, { collide = false })
	end
end

-- what stops people: the same boxes that stop cars, and the end of the world
for _, b in City.boxes do
	if b.x0 < City.SHORE_X - 3 or b.x1 < 465 then
		slab(walls, b.x0, b.x1, b.z0, b.z1, b.top, b.top, nil, { clear = 1, name = "Wall" })
	end
end
for _, r in City.ramps do
	local w = Instance.new("WedgePart")
	w.Name, w.Anchored, w.Transparency = "Ramp", true, 1
	w.Size = V(City.RAMP.wide, City.RAMP.high, City.RAMP.long)
	-- a wedge is high at its back (+Z), like the model
	w.CFrame = CFrame.new(r.x, City.RAMP.high / 2, r.z) * CFrame.Angles(0, math.rad(r.turn), 0)
	w.Parent = walls
end
local E = City.EDGE
for _, w in
	{
		{ E.x0 - 4, E.x0, E.z0, E.z1 },
		{ City.SHORE_X - 1, City.SHORE_X, -460, City.PIER.z0 },
		{ City.SHORE_X - 1, City.SHORE_X, City.PIER.z1, E.z1 },
		{ E.x0, City.SHORE_X, E.z0 - 4, E.z0 },
		{ E.x0, City.SHORE_X, E.z1 - 1, E.z1 + 3 },
		{ City.PIER.x0, E.x1, City.PIER.z0 - 1, City.PIER.z0 },
		{ City.PIER.x0, E.x1, City.PIER.z1, City.PIER.z1 + 1 },
		{ E.x1, E.x1 + 4, City.PIER.z0, City.PIER.z1 },
	}
do
	slab(walls, w[1], w[2], w[3], w[4], 120, 120, nil, { clear = 1, name = "Border" })
end
local spawn = Instance.new("SpawnLocation")
spawn.Name, spawn.Anchored, spawn.Transparency, spawn.Neutral, spawn.Duration = "Spawn", true, 1, true, 0
spawn.CanCollide = false
spawn.Size = V(12, 1, 12)
spawn.CFrame = CFrame.new(City.spawn.x, 0.9, City.spawn.z) * CFrame.Angles(0, math.rad(70), 0)
spawn.Parent = map

fs.writeFile("assets/Map.rbxm", roblox.serializeModel({ map }))
local path = process.env.GC_DUMP
if path then
	for _, p in ctx.require(Shared.Scene).list() do
		table.insert(dump, { k = "prop", model = p.model, scale = 1, cf = { p.cframe:GetComponents() }, color = nil })
	end
	fs.writeFile(path, serde.encode("json", dump))
end
print("parts", #dump, "walls", #City.boxes)
