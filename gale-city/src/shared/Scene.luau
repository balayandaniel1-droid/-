--!strict
-- All models that stand in the city: the houses of the plan and the small things along the streets.
local City = require(script.Parent.City)

export type Item = { model: string, cframe: CFrame, small: boolean, spin: boolean? }

local Scene = {}

function Scene.list(): { Item }
	local items: { Item } = {}
	local function put(model: string, x: number, y: number, z: number, turn: number, small: boolean, spin: boolean?)
		table.insert(items, { model = model, cframe = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn), 0), small = small, spin = spin })
	end
	for _, p in City.places do
		put(p.model, p.x, (p.y or 0) + 0.35, p.z, p.turn, p.model == "Pine")
		if p.model == "Turbine" then
			put("TurbineBlades", p.x + math.sin(math.rad(p.turn)) * -7, 85.6, p.z - math.cos(math.rad(p.turn)) * 7, p.turn, false, true)
		end
	end
	for _, r in City.ramps do
		put("Ramp", r.x, 0.05, r.z, r.turn, false)
	end
	for _, c in City.cameras do
		local _, _, vertical = City.street(c.x, c.z)
		local off = City.ROAD / 2 + 3
		put("CameraPost", if vertical then c.x + off else c.x, 0.3, if vertical then c.z else c.z + off, if vertical then 90 else 0, false)
	end
	for _, s in City.stops do
		local bx, bz, vertical = City.street(s.x, s.z)
		local dx, dz = if vertical then math.sign(s.x - bx) else 0, if vertical then 0 else math.sign(s.z - bz)
		put("StopSign", s.x + dx * 7, 0.3, s.z + dz * 7, if vertical then 90 else 0, false)
		put("Bench", s.x + dx * 9.5 + (if vertical then 0 else 9), 0.3, s.z + dz * 9.5 + (if vertical then 9 else 0), math.deg(math.atan2(dx, dz)), true)
	end
	-- lamps, trees and hydrants along the pavements, away from the corners and the stops
	local edge = City.ROAD / 2 + 2.4
	local function row(vertical: boolean, at: number, from: number, to: number, side: number, n: number)
		for k = 1, 3 do
			local s = from + (to - from) * k / 4 + side * 9
			local x, z = if vertical then at + side * edge else s, if vertical then s else at + side * edge
			local free = true
			for _, stop in City.stops do
				if (stop.x - x) ^ 2 + (stop.z - z) ^ 2 < 22 ^ 2 then
					free = false
				end
			end
			for _, c in City.cameras do
				if (c.x - x) ^ 2 + (c.z - z) ^ 2 < 24 ^ 2 then
					free = false
				end
			end
			if free then
				local turn = if vertical then (if side > 0 then 90 else 270) else (if side > 0 then 0 else 180)
				put("Lamp", x, 0.3, z, turn, true)
				if (k + n) % 3 == 0 then
					put("Hydrant", if vertical then x else x + 7, 0.3, if vertical then z + 7 else z, 0, true)
				end
			end
		end
	end
	local n = 0
	for i, x in City.XS do
		for j = 1, #City.ZS - 1 do
			for _, side in { 1, -1 } do
				n += 1
				row(true, x, City.ZS[j] + 26, City.ZS[j + 1] - 26, side, n + i)
			end
		end
	end
	for j, z in City.ZS do
		for i = 1, #City.XS - 1 do
			for _, side in { 1, -1 } do
				n += 1
				row(false, z, City.XS[i] + 26, City.XS[i + 1] - 26, side, n + j)
			end
		end
	end
	for i = 0, 8 do -- promenade
		put("Tree", 338, 0.3, -270 + i * 58, i * 77, false)
		put("Bench", 358, 0.3, -245 + i * 58, 90, true)
	end
	for i = 0, 9 do
		put(if i % 3 == 1 then "Pine" else "Tree", -285 + i * 58, 0.3, 345, i * 91, false)
	end
	for i, b in { { 400, 150, 20 }, { 420, 250, 200 }, { 405, 300, 160 }, { 60, 402, 70 }, { -60, 410, 250 }, { 210, 405, 95 }, { 430, 20, 10 }, { 470, -120, 340 } } do
		put("Boat", b[1], -9, b[2], b[3], i % 2 == 0)
	end
	for i = 0, 3 do -- sails of the wind park out at sea
		put("Turbine", 760 + (i % 2) * 160, -10, -260 + i * 210, 110, false)
		put("TurbineBlades", 760 + (i % 2) * 160 - 6.6, 75.3, -260 + i * 210 + 2.4, 110, false, true)
	end
	for _, c in { { -262, 56 }, { -196, 62 }, { 100, -40 } } do
		put("Cone", c[1], 0.35, c[2], 0, true)
	end
	return items
end

return Scene
