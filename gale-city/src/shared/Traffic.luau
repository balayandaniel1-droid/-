--!strict
-- Cars of the town. Every block has its own ring in the lane next to it and all of them only turn right,
-- so the rings never cross. The place follows from the time: everybody sees the same cars without any messages.
local City = require(script.Parent.City)

export type Car = { ring: number, start: number, speed: number, model: string, paint: string }

local Traffic = {}
local RADIUS = 9 -- of the corners
local PAINTS = { "8FB8C9", "D9A98C", "B7563F", "EFE3CC", "6F7F95", "C9B3D6", "7FA88A", "E8C46A" }

type Ring = { x0: number, x1: number, z0: number, z1: number, length: number }
local rings: { Ring } = {}
for i = 1, #City.XS - 1 do
	for j = 1, #City.ZS - 1 do
		local l = City.LANE
		local ring = { x0 = City.XS[i] + l, x1 = City.XS[i + 1] - l, z0 = City.ZS[j] + l, z1 = City.ZS[j + 1] - l, length = 0 }
		ring.length = 2 * (ring.x1 - ring.x0 + ring.z1 - ring.z0) - 8 * RADIUS + 2 * math.pi * RADIUS
		table.insert(rings, ring)
	end
end
Traffic.rings = rings

local cars: { Car } = {}
for i, ring in rings do
	for k = 0, 1 do
		local n = #cars + 1
		table.insert(cars, {
			ring = i,
			start = ring.length * (k / 2 + (i * 0.137) % 0.3),
			speed = 27 + (i * 5) % 9, -- one speed for a ring, nobody catches up
			model = if n % 4 == 0 then "TrafficVan" else "TrafficSedan",
			paint = PAINTS[n % #PAINTS + 1],
		})
	end
end
Traffic.cars = cars

-- Place on a ring after `way` studs: x, z, yaw. Clockwise seen from above, the block is on the right.
function Traffic.at(index: number, way: number): (number, number, number)
	local ring = rings[index]
	local w, h, r = ring.x1 - ring.x0 - 2 * RADIUS, ring.z1 - ring.z0 - 2 * RADIUS, RADIUS
	local arc = math.pi / 2 * r
	local s = way % ring.length
	-- north side to the east, east side to the south, south side to the west, west side to the north
	for k, part in { { w, ring.x0 + r, ring.z0, 1, 0 }, { h, ring.x1, ring.z0 + r, 0, 1 }, { w, ring.x1 - r, ring.z1, -1, 0 }, { h, ring.x0, ring.z1 - r, 0, -1 } } do
		local long, sx, sz, dx, dz = part[1], part[2], part[3], part[4], part[5]
		local yaw = math.atan2(-dx, -dz)
		if s <= long then
			return sx + dx * s, sz + dz * s, yaw
		end
		s -= long
		if s <= arc or k == 4 then
			local a = math.min(s, arc) / r
			-- the centre of the corner lies to the right
			local rx, rz = -dz, dx
			local cx, cz = sx + dx * long + rx * r, sz + dz * long + rz * r
			return cx - rx * r * math.cos(a) + dx * r * math.sin(a), cz - rz * r * math.cos(a) + dz * r * math.sin(a), yaw - a
		end
		s -= arc
	end
	return ring.x0, ring.z0, 0
end

return Traffic
