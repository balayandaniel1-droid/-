-- lune run tests/drive : the physics, the traffic, the ways and the patrol without Roblox.
local process = require("@lune/process")
local Loader = require("./loader")
local ctx = Loader.context()
local Shared = Loader.tree("src/shared", "Shared")
local City, Drive, Traffic, Patrol = ctx.require(Shared.City), ctx.require(Shared.Drive), ctx.require(Shared.Traffic), ctx.require(Shared.Patrol)
local Cars = ctx.require(Shared.Config.Cars)
local good, bad = 0, 0
local function check(name, ok, detail)
	if ok then
		good += 1
	else
		bad += 1
		print("FAILED", name, detail or "")
	end
end
local GAS = { gas = 1, brake = 0, steer = 0, drift = false }
local function run(body, car, input, seconds, each)
	for _ = 1, seconds * 60 do
		Drive.move(body, car, input, 1 / 60)
		if each then
			each()
		end
	end
end

for _, car in Cars.List do
	-- straight along the west street, from the south to the north
	local b = Drive.new(-330 + City.LANE, 300, 0)
	local t60, t = nil, 0
	run(b, car, GAS, 5, function()
		t += 1 / 60
		if not t60 and b.speed > car.top * 0.6 then
			t60 = t
		end
	end)
	check(car.id .. " speeds up", b.speed > car.top * 0.8 and t60 and t60 < 3, b.speed)
	check(car.id .. " drives north", b.z < 100 and math.abs(b.x + 330 - City.LANE) < 0.5, b.z)
	local from = b.z
	run(b, car, { gas = 0, brake = 1, steer = 0, drift = false }, 1.6)
	check(car.id .. " stops", math.abs(b.speed) < 25 and from - b.z < 90, from - b.z)
	-- a corner: 90 degrees to the right at a normal speed must fit into a crossing
	b = Drive.new(-130 + City.LANE, 60 + 100, 0)
	b.vz = -46
	local turned = 0
	run(b, car, { gas = 0.35, brake = 0, steer = 1, drift = false }, 1.5, function()
		if turned == 0 and b.yaw < -math.pi / 2 then
			turned = b.x + 130 - City.LANE
		end
	end)
	check(car.id .. " takes a corner", turned > 0 and turned < 34, turned)
	-- drift slides more than a normal turn
	local function slide(drift)
		local d = Drive.new(20, -100, math.rad(-90))
		d.vx = 70
		local most = 0
		run(d, car, { gas = 1, brake = 0, steer = 1, drift = drift }, 0.7, function()
			most = math.max(most, math.abs(d.slide))
		end)
		return most
	end
	check(car.id .. " drifts", slide(true) > slide(false) * 1.6 and slide(true) > 25, slide(true) .. " " .. slide(false))
end

do -- a wall stops the car and does not let it through at any speed
	local car = Cars.ById.Gust
	for i = 0, 11 do
		local a = i * math.pi / 6
		local b = Drive.new(-25, 58, a)
		run(b, car, { gas = 1, brake = 0, steer = 0, drift = false }, 6)
		local inside = false
		for _, box in City.boxes do
			if b.x > box.x0 and b.x < box.x1 and b.z > box.z0 and b.z < box.z1 then
				inside = true
			end
		end
		check("no wall is passed " .. i, not inside and b.x > City.EDGE.x0 and b.x < City.EDGE.x1 and b.z > City.EDGE.z0 and b.z < City.EDGE.z1 and b.x == b.x)
	end
end

for i, ramp in City.ramps do -- every jump works
	local a = math.rad(ramp.turn)
	local dx, dz = math.sin(a), math.cos(a) -- way up
	local x, z = ramp.x - dx * 34, ramp.z - dz * 34
	local b = Drive.new(x, z, math.atan2(-dx, -dz))
	b.vx, b.vz = dx * 60, dz * 60
	local most, landed = 0, 0
	run(b, Cars.List[1], GAS, 3, function()
		most, landed = math.max(most, b.y), math.max(landed, b.landed)
	end)
	check("ramp " .. i .. " throws the car", City.free(x, z, 4) and most > 8.5 and landed > 0.45, `{most} {landed} {City.free(x, z, 4)}`)
	for _ = 1, 60 do -- it may be on the way down from a kerb or the next jump
		if b.air > 0 then
			run(b, Cars.List[1], { gas = 0, brake = 1, steer = 0, drift = false }, 1 / 60)
		end
	end
	check("ramp " .. i .. " ends on the ground", b.y == City.height(b.x, b.z))
	local back = Drive.new(ramp.x + dx * 40, ramp.z + dz * 40, math.atan2(dx, dz))
	back.vx, back.vz = -dx * 60, -dz * 60
	run(back, Cars.List[1], GAS, 2)
	check("ramp " .. i .. " is a wall from behind", back.y < 1, back.y)
end

do -- the traffic keeps to the streets and never meets
	local bad1, near, jump = 0, math.huge, 0
	local before = {}
	for t = 0, 240 do
		local now = {}
		for n, c in Traffic.cars do
			local x, z = Traffic.at(c.ring, c.start + c.speed * t * 0.25)
			now[n] = { x, z }
			if not City.free(x, z, 4.5) then
				bad1 += 1
			end
			if before[n] then
				jump = math.max(jump, math.sqrt((before[n][1] - x) ^ 2 + (before[n][2] - z) ^ 2) / 0.25 / c.speed)
			end
		end
		before = now
		for i = 1, #now do
			for j = i + 1, #now do
				near = math.min(near, (now[i][1] - now[j][1]) ^ 2 + (now[i][2] - now[j][2]) ^ 2)
			end
		end
	end
	check("traffic is free of houses", bad1 == 0, bad1)
	check("traffic never meets", near > 13 ^ 2, math.sqrt(near))
	check("traffic moves evenly", jump < 1.05, jump)
	local x0, z0, yaw = Traffic.at(1, 5)
	local x1, z1 = Traffic.at(1, 6)
	check("traffic looks where it drives", (x1 - x0) * -math.sin(yaw) + (z1 - z0) * -math.cos(yaw) > 0.99)
end

for _, stop in City.stops do
	check("stop " .. stop.id .. " is free", City.free(stop.x, stop.z, 6))
	for _, other in City.stops do
		if other ~= stop then
			local points, length = City.route(stop.x, stop.z, other.x, other.z)
			local ok = length > 0
			for i = 2, #points do
				local d = points[i] - points[i - 1]
				if (math.abs(d.X) > 0.01 and math.abs(d.Y) > 0.01) or City.blocked(points[i].X, points[i].Y, points[i - 1].X, points[i - 1].Y) then
					ok = false
				end
			end
			check(`way {stop.id} {other.id}`, ok, length)
		end
	end
end
check("depot is free", City.free(City.depot.x, City.depot.z, 5))
check("spawn is free", City.free(City.spawn.x, City.spawn.z, 2))

do -- the patrol reaches a car that stands anywhere and stays behind a car that drives
	local places = 0
	for _, stop in City.stops do
		local target = Drive.new(stop.x, stop.z, 0)
		local p, mind = Drive.new(-330, -300, math.pi), Patrol.mind(0)
		local reached = false
		for _ = 1, 40 * 30 do
			Drive.move(p, Cars.Patrol, Patrol.think(mind, p, target, 1 / 30), 1 / 30)
			if (p.x - stop.x) ^ 2 + (p.z - stop.z) ^ 2 < 18 ^ 2 then
				reached = true
				break
			end
		end
		places += if reached then 1 else 0
		check("patrol reaches " .. stop.id, reached, `{p.x // 1} {p.z // 1}`)
	end
	-- a driver on the ring around the middle block
	local lost = 0
	local p, mind = Drive.new(-130, 60, 0), Patrol.mind(1)
	for t = 0, 60 * 30 do
		local x, z, yaw = Traffic.at(5, 60 + t / 30 * 55)
		local target = Drive.new(x, z, yaw)
		target.vx, target.vz = -math.sin(yaw) * 55, -math.cos(yaw) * 55
		Drive.move(p, Cars.Patrol, Patrol.think(mind, p, target, 1 / 30), 1 / 30)
		if t > 300 and (p.x - x) ^ 2 + (p.z - z) ^ 2 > 110 ^ 2 then
			lost += 1
		end
	end
	check("patrol follows", lost < 60 * 30 * 0.25, lost)
end

do
	local a, b = Drive.new(0, -100, math.rad(-90)), Drive.new(11, -100, math.rad(-90))
	a.vx = 50
	local hard = Drive.bump(a, 1, 6.8, b, 1, 7)
	check("cars push each other", hard > 45 and b.vx > 25 and a.vx < 25 and b.x - a.x > 13, `{hard} {a.vx} {b.vx} {b.x - a.x}`)
end
print(good .. " ok, " .. bad .. " failed")
if bad > 0 then
	process.exit(1)
end
