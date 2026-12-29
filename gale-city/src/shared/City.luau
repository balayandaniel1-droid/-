--!strict
-- Plan of the first district, Old Harbour. The map (map/build.luau), the physics of the cars, the traffic and the jobs use the same numbers.
-- X grows to the east, Z to the south. Streets run along straight lines; a car drives on the right side.
local ModelInfo = require(script.Parent.ModelInfo)

export type Box = { x0: number, x1: number, z0: number, z1: number, top: number }
export type Place = { model: string, x: number, z: number, turn: number, y: number? }
export type Ramp = { x: number, z: number, turn: number }
export type Stop = { id: string, name: { [string]: string }, x: number, z: number }

local City = {}

City.XS = { -330, -130, 80, 290 } -- streets from north to south
City.ZS = { -300, -100, 100, 300 } -- streets from west to east
City.ROAD = 34 -- width
City.WALK = 9 -- pavement on both sides
City.LANE = 8.5 -- middle of a lane from the middle of the street
City.EDGE = { x0 = -420, x1 = 470, z0 = -390, z1 = 372 } -- cars cannot leave
City.SHORE_X, City.SHORE_Z = 372, 372 -- the sea begins here, only the pier goes on

local places: { Place } = {}
local ramps: { Ramp } = {}
local function put(model: string, x: number, z: number, turn: number?, y: number?)
	table.insert(places, { model = model, x = x, z = z, turn = turn or 0, y = y })
end

-- turn 0: the front looks to the north (-Z); 90: to the west; 180: to the south; 270: to the east
-- Blocks between the streets: centre and half size of the ground behind the pavements.
local function block(i: number, j: number): (number, number, number, number)
	local x0, x1, z0, z1 = City.XS[i], City.XS[i + 1], City.ZS[j], City.ZS[j + 1]
	local side = City.ROAD / 2 + City.WALK
	return (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2 - side, (z1 - z0) / 2 - side
end
City.block = block

---------------------------------------------------------------- the nine blocks
do -- 1,1 Terraces: houses around a yard with a way through from east to west
	local x, z = block(1, 1)
	put("HouseChalk", x - 48, z - 48, 0)
	put("HouseRose", x, z - 48, 0)
	put("HouseMint", x + 48, z - 48, 0)
	put("ShopSea", x - 48, z + 48, 180)
	put("HouseChalk", x, z + 48, 180)
	put("ShopSaffron", x + 48, z + 48, 180)
	for i = -2, 2 do
		put("Tree", x + i * 28, z + (if i % 2 == 0 then 19 else -19), i * 50)
	end
end
do -- 2,1 Wind Field: turbines and two jumps
	local x, z = block(2, 1)
	put("Turbine", x - 52, z - 46, 0)
	put("Turbine", x + 4, z + 46, 0)
	put("Turbine", x + 54, z - 40, 0)
	table.insert(ramps, { x = x - 30, z = z + 14, turn = 90 })
	table.insert(ramps, { x = x + 34, z = z - 6, turn = 270 })
	for i, at in { { -66, 20 }, { -60, 54 }, { 66, 30 }, { 40, 58 }, { -14, -58 }, { 24, -54 } } do
		put(if i % 2 == 0 then "Tree" else "Pine", x + at[1], z + at[2], i * 70)
	end
end
do -- 3,1 Market
	local x, z = block(3, 1)
	put("ShopSaffron", x - 50, z - 50, 0)
	put("ShopPlum", x, z - 50, 0)
	put("ShopSea", x + 50, z - 50, 0)
	put("ShopPlum", x + 54, z + 14, 270)
	for i = 0, 5 do
		put("Stall", x - 58 + (i % 3) * 34, z + (if i < 3 then 8 else 46), if i < 3 then 180 else 0)
	end
	put("Tree", x + 48, z + 54, 40)
	put("Tree", x - 70, z - 18, 200)
end
do -- 1,2 Depot of Kite Cabs: the player starts here
	local x, z = block(1, 2)
	put("Depot", x - 8, z - 34, 180)
	put("HouseMint", x - 48, z + 50, 180)
	put("HouseRose", x + 52, z + 50, 180)
	put("Pine", x - 66, z - 6, 0)
	put("Tree", x + 60, z - 40, 120)
	put("Tree", x + 2, z + 58, 10)
end
do -- 2,2 Clock Square
	local x, z = block(2, 2)
	put("ClockTower", x, z, 0)
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		put("Tree", x + math.sin(a) * 58, z + math.cos(a) * 54, i * 80)
	end
end
do -- 3,2 Offices
	local x, z = block(3, 2)
	put("TowerSail", x - 44, z - 38, 0)
	put("TowerRotor", x + 44, z - 40, 0)
	put("TowerSpire", x + 40, z + 38, 180)
	put("ShopPlum", x - 50, z + 46, 180)
end
do -- 1,3 Old houses
	local x, z = block(1, 3)
	put("HouseRose", x - 50, z - 48, 0)
	put("ShopSaffron", x, z - 48, 0)
	put("HouseChalk", x + 50, z - 48, 0)
	put("HouseMint", x - 48, z + 48, 180)
	put("ShopPlum", x + 4, z + 48, 180)
	put("HouseRose", x + 52, z + 48, 180)
	put("Tree", x - 24, z, 30)
	put("Tree", x + 24, z + 4, 150)
end
do -- 2,3 Warehouses with a narrow lane
	local x, z = block(2, 3)
	put("Warehouse", x - 26, z - 46, 180)
	put("Warehouse", x + 24, z + 46, 0)
	table.insert(ramps, { x = x + 44, z = z - 6, turn = 90 })
	put("Container", x + 52, z - 52, 90)
	put("ContainerCopper", x - 52, z + 40, 90)
end
do -- 3,3 Harbour
	local x, z = block(3, 3)
	put("Crane", x - 40, z + 20, 180)
	put("Crane", x + 40, z + 20, 180)
	for i, c in { { -60, -50, 0 }, { -60, -36, 1 }, { -30, -52, 1 }, { 30, -52, 0 }, { 30, -38, 0 }, { 62, -46, 1 }, { -34, 56, 1 }, { 60, 54, 0 } } do
		put(if c[3] == 0 then "Container" else "ContainerCopper", x + c[1], z + c[2], if i % 3 == 0 then 90 else 0)
	end
	put("Container", x - 60, z - 43, 0, 9.6)
	table.insert(ramps, { x = x, z = z + 4, turn = 0 })
end
---------------------------------------------------------------- behind the outer streets
do
	local row = { "HouseRose", "ShopSaffron", "HouseChalk", "ShopSea", "HouseMint", "ShopPlum" }
	local n = 0
	for x = -300, 330, 52 do
		n += 1
		put(row[n % 6 + 1], x, City.ZS[1] - 49, 180)
	end
	for z = -270, 300, 52 do
		n += 1
		put(row[(n * 5) % 6 + 1], City.XS[1] - 49, z, 270)
	end
end
put("Lighthouse", 440, 200, 90)
City.PIER = { x0 = 372, x1 = 470, z0 = 180, z1 = 220 }

City.places = places
City.ramps = ramps
City.RAMP = { long = 30, wide = 18, high = 8 }
City.cameras = { { x = 80, z = -200 }, { x = -230, z = 100 }, { x = 185, z = 300 } }
City.depot = { x = -238, z = 30, turn = 180 } -- parking place in front of the garage
City.spawn = { x = -216, z = 34 }

---------------------------------------------------------------- what stops a car
local boxes: { Box } = {}
local circles: { { x: number, z: number, r: number } } = {}
for _, place in places do
	local info = ModelInfo[place.model]
	local solid = info and info.solid
	if solid and not (place.y and place.y > 3) then
		local a = math.rad(place.turn)
		local c, s = math.cos(a), math.sin(a)
		for _, b in solid do
			local x, z = b[1] * c + b[3] * s, -b[1] * s + b[3] * c
			local across = math.abs(s) > 0.5
			local hx, hz = (if across then b[6] else b[4]) / 2, (if across then b[4] else b[6]) / 2
			table.insert(boxes, { x0 = place.x + x - hx, x1 = place.x + x + hx, z0 = place.z + z - hz, z1 = place.z + z + hz, top = b[2] + b[5] / 2 })
		end
	elseif place.model == "Tree" or place.model == "Pine" then
		table.insert(circles, { x = place.x, z = place.z, r = 1.1 })
	end
end
-- The wall along the sea has one opening: the pier.
local E, P = City.EDGE, City.PIER
table.insert(boxes, { x0 = City.SHORE_X - 2, x1 = E.x1 + 40, z0 = E.z0 - 40, z1 = P.z0, top = 4 })
table.insert(boxes, { x0 = City.SHORE_X - 2, x1 = E.x1 + 40, z0 = P.z1, z1 = E.z1 + 40, top = 4 })
City.boxes = boxes
City.circles = circles

-- Boxes and trees near a point, from a coarse grid.
local CELL = 60
local grid: { [number]: { boxes: { Box }, circles: { { x: number, z: number, r: number } } } } = {}
local function cell(x: number, z: number): number
	return (x // CELL + 100) * 1000 + (z // CELL + 100)
end
local function slot(id: number)
	local found = grid[id]
	if not found then
		found = { boxes = {}, circles = {} }
		grid[id] = found
	end
	return found
end
for _, box in boxes do
	for i = (box.x0 - 14) // CELL, (box.x1 + 14) // CELL do
		for j = (box.z0 - 14) // CELL, (box.z1 + 14) // CELL do
			table.insert(slot((i + 100) * 1000 + j + 100).boxes, box)
		end
	end
end
for _, c in circles do
	for i = (c.x - 16) // CELL, (c.x + 16) // CELL do
		for j = (c.z - 16) // CELL, (c.z + 16) // CELL do
			table.insert(slot((i + 100) * 1000 + j + 100).circles, c)
		end
	end
end
local EMPTY = { boxes = {}, circles = {} }
function City.near(x: number, z: number)
	return grid[cell(x, z)] or EMPTY
end

-- Height of the ground: flat, only the jumps rise.
function City.height(x: number, z: number): number
	for _, ramp in ramps do
		local dx, dz = x - ramp.x, z - ramp.z
		if math.abs(dx) < 20 and math.abs(dz) < 20 then
			local a = math.rad(ramp.turn)
			-- the model climbs to its back, that is +Z before it is turned
			local along = dx * math.sin(a) + dz * math.cos(a)
			local side = dx * math.cos(a) - dz * math.sin(a)
			if math.abs(side) <= City.RAMP.wide / 2 and math.abs(along) <= City.RAMP.long / 2 then
				return (along / City.RAMP.long + 0.5) * City.RAMP.high
			end
		end
	end
	return 0
end

-- Is there a house between two points?
local function clip(from: number, way: number, least: number, most: number, t0: number, t1: number): (number, number)
	if math.abs(way) < 1e-6 then
		if from < least or from > most then
			return 1, 0
		end
		return t0, t1
	end
	local a, b = (least - from) / way, (most - from) / way
	return math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
end
function City.blocked(x0: number, z0: number, x1: number, z1: number): boolean
	for _, box in boxes do
		if box.top > 8 then
			local t0, t1 = clip(x0, x1 - x0, box.x0, box.x1, 0, 1)
			t0, t1 = clip(z0, z1 - z0, box.z0, box.z1, t0, t1)
			if t0 < t1 then
				return true
			end
		end
	end
	return false
end

-- Is a circle free of houses, trees and the sea?
function City.free(x: number, z: number, r: number): boolean
	if x - r < E.x0 or x + r > E.x1 or z - r < E.z0 or z + r > E.z1 then
		return false
	end
	local around = City.near(x, z)
	for _, box in around.boxes do
		if x + r > box.x0 and x - r < box.x1 and z + r > box.z0 and z - r < box.z1 then
			return false
		end
	end
	for _, c in around.circles do
		if (x - c.x) ^ 2 + (z - c.z) ^ 2 < (r + c.r) ^ 2 then
			return false
		end
	end
	return true
end

---------------------------------------------------------------- streets as a graph
-- Crossing i, j has the number (j - 1) * 4 + i.
City.COLUMNS = #City.XS
function City.crossing(node: number): (number, number)
	return City.XS[(node - 1) % City.COLUMNS + 1], City.ZS[(node - 1) // City.COLUMNS + 1]
end
function City.nearest(x: number, z: number): number
	local best, found = math.huge, 1
	for node = 1, #City.XS * #City.ZS do
		local nx, nz = City.crossing(node)
		local d = math.abs(nx - x) + math.abs(nz - z)
		if d < best then
			best, found = d, node
		end
	end
	return found
end

-- Closest point of the middle of a street, and whether that street goes from north to south.
function City.street(x: number, z: number): (number, number, boolean)
	local best, bx, bz, vertical = math.huge, 0, 0, false
	for _, sx in City.XS do
		local d = math.abs(x - sx)
		if d < best then
			best, bx, bz, vertical = d, sx, math.clamp(z, City.ZS[1], City.ZS[#City.ZS]), true
		end
	end
	for _, sz in City.ZS do
		local d = math.abs(z - sz)
		if d < best then
			best, bx, bz, vertical = d, math.clamp(x, City.XS[1], City.XS[#City.XS]), sz, false
		end
	end
	return bx, bz, vertical
end

-- Way along the streets: points from one place to another, the length comes second.
function City.route(x0: number, z0: number, x1: number, z1: number): ({ Vector2 }, number)
	local ax, az, av = City.street(x0, z0)
	local bx, bz, bv = City.street(x1, z1)
	local points = { Vector2.new(ax, az) }
	if av and bv and ax ~= bx then -- both on streets from north to south: change over on a street from west to east
		local best, over = math.huge, City.ZS[1]
		for _, z in City.ZS do
			local d = math.abs(az - z) + math.abs(bz - z)
			if d < best then
				best, over = d, z
			end
		end
		table.insert(points, Vector2.new(ax, over))
		table.insert(points, Vector2.new(bx, over))
	elseif not av and not bv and az ~= bz then
		local best, over = math.huge, City.XS[1]
		for _, x in City.XS do
			local d = math.abs(ax - x) + math.abs(bx - x)
			if d < best then
				best, over = d, x
			end
		end
		table.insert(points, Vector2.new(over, az))
		table.insert(points, Vector2.new(over, bz))
	elseif av ~= bv then
		table.insert(points, if av then Vector2.new(ax, bz) else Vector2.new(bx, az))
	end
	table.insert(points, Vector2.new(bx, bz))
	local length = 0
	for i = 2, #points do
		length += (points[i] - points[i - 1]).Magnitude
	end
	return points, length
end

---------------------------------------------------------------- where people wait
-- At the pavement in the middle of a street, on the side of its block.
local side = City.ROAD / 2 - 4
City.stops = {
	{ id = "terraces", name = { en = "Terraces", ru = "Террасы" }, x = -230, z = -100 - side },
	{ id = "wind", name = { en = "Wind Field", ru = "Поле ветряков" }, x = -25, z = -100 - side },
	{ id = "market", name = { en = "Market", ru = "Рынок" }, x = 185, z = -100 - side },
	{ id = "north", name = { en = "North Street", ru = "Северная улица" }, x = 20, z = -300 + side },
	{ id = "depot", name = { en = "Kite Cabs", ru = "Парк «Воздушный змей»" }, x = -190, z = 100 - side },
	{ id = "clock", name = { en = "Clock Square", ru = "Часовая площадь" }, x = 80 - side, z = 0 },
	{ id = "office", name = { en = "Sail Tower", ru = "Башня «Парус»" }, x = 80 + side, z = -40 },
	{ id = "bank", name = { en = "Spire Tower", ru = "Башня «Шпиль»" }, x = 290 - side, z = 40 },
	{ id = "old", name = { en = "Old Houses", ru = "Старые дома" }, x = -330 + side, z = 200 },
	{ id = "store", name = { en = "Warehouses", ru = "Склады" }, x = -25, z = 100 + side },
	{ id = "harbour", name = { en = "Harbour", ru = "Порт" }, x = 185, z = 300 - side },
	{ id = "light", name = { en = "Lighthouse", ru = "Маяк" }, x = 290 + side, z = 200 },
	{ id = "south", name = { en = "South Street", ru = "Южная улица" }, x = -80, z = 300 - side },
	{ id = "corner", name = { en = "North Corner", ru = "Северный угол" }, x = 250, z = -300 + side },
} :: { Stop }
City.stop = {} :: { [string]: Stop }
for _, stop in City.stops do
	City.stop[stop.id] = stop
end

return City
