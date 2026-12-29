--!strict
-- How a car drives. Pure numbers, no Roblox physics: the same on every device and easy to test.
-- yaw 0 looks to the north (-Z), growing yaw turns to the left (as CFrame.Angles).
local City = require(script.Parent.City)

export type Input = { gas: number, brake: number, steer: number, drift: boolean }
export type Stats = { top: number, pull: number, grip: number, turn: number, half: number, wide: number }
export type Body = {
	x: number,
	y: number,
	z: number,
	yaw: number,
	vx: number,
	vz: number,
	vy: number,
	air: number, -- seconds in the air
	steer: number, -- smooth steering, for the wheels too
	pitch: number,
	slide: number, -- speed sideways
	speed: number, -- speed forwards, below zero backwards
	hit: number, -- how hard it hit something in this step
	landed: number, -- seconds of the jump that ended in this step
}

local Drive = {}
local GRAVITY = 70
local STEP = 1 / 60

function Drive.new(x: number, z: number, yaw: number): Body
	return { x = x, y = City.height(x, z), z = z, yaw = yaw, vx = 0, vz = 0, vy = 0, air = 0, steer = 0, pitch = 0, slide = 0, speed = 0, hit = 0, landed = 0 }
end

local function wallAt(body: Body, nx: number, nz: number, deep: number)
	body.x += nx * deep
	body.z += nz * deep
	local into = body.vx * nx + body.vz * nz
	if into < 0 then
		body.hit = math.max(body.hit, -into)
		-- the part into the wall bounces back a little, the part along it loses some speed
		body.vx -= nx * into * 1.28
		body.vz -= nz * into * 1.28
		body.vx *= 0.985
		body.vz *= 0.985
	end
end

-- Three circles along the car against houses, trees and the end of the city.
local function collide(body: Body, stats: Stats)
	local fx, fz = -math.sin(body.yaw), -math.cos(body.yaw)
	local r, reach = stats.wide * 0.92, stats.half - stats.wide * 0.92
	for k = -1, 1 do
		local px, pz = body.x + fx * reach * k, body.z + fz * reach * k
		local around = City.near(px, pz)
		for _, box in around.boxes do
			if body.y < box.top then
				local cx, cz = math.clamp(px, box.x0, box.x1), math.clamp(pz, box.z0, box.z1)
				local dx, dz = px - cx, pz - cz
				local d = math.sqrt(dx * dx + dz * dz)
				if d < 1e-4 then -- the middle is inside: leave through the nearest wall
					local left, right, up, down = px - box.x0, box.x1 - px, pz - box.z0, box.z1 - pz
					local least = math.min(left, right, up, down)
					local nx = if least == left then -1 elseif least == right then 1 else 0
					local nz = if nx ~= 0 then 0 elseif least == up then -1 else 1
					wallAt(body, nx, nz, least + r)
				elseif d < r then
					wallAt(body, dx / d, dz / d, r - d)
				end
			end
		end
		for _, c in around.circles do
			local dx, dz = px - c.x, pz - c.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < r + c.r and d > 1e-4 then
				wallAt(body, dx / d, dz / d, r + c.r - d)
			end
		end
	end
	local E = City.EDGE
	if body.x < E.x0 + r then
		wallAt(body, 1, 0, E.x0 + r - body.x)
	elseif body.x > E.x1 - r then
		wallAt(body, -1, 0, body.x - E.x1 + r)
	end
	if body.z < E.z0 + r then
		wallAt(body, 0, 1, E.z0 + r - body.z)
	elseif body.z > E.z1 - r then
		wallAt(body, 0, -1, body.z - E.z1 + r)
	end
end

-- How high the ground stands in front of the car: the back and the sides of a jump are walls.
local function rise(body: Body, half: number): number
	local fx, fz = -math.sin(body.yaw) * half, -math.cos(body.yaw) * half
	local most = City.height(body.x, body.z)
	if math.abs(most - body.y) < 2.6 and most > 0 then
		return 0 -- drives on it
	end
	return math.max(most, City.height(body.x + fx, body.z + fz), City.height(body.x - fx, body.z - fz)) - body.y
end

local function step(body: Body, stats: Stats, input: Input, dt: number)
	local wasX, wasZ, wasRise = body.x, body.z, rise(body, stats.half * 0.8)
	local fx, fz = -math.sin(body.yaw), -math.cos(body.yaw)
	local rx, rz = -fz, fx -- to the right
	local ahead, side = body.vx * fx + body.vz * fz, body.vx * rx + body.vz * rz
	body.steer += math.clamp(input.steer - body.steer, -dt * 7, dt * 7)
	if body.air <= 0 then
		local share = math.abs(ahead) / stats.top
		if input.gas > 0 then
			ahead += input.gas * stats.pull * (if ahead < 0 then 2 else math.max(0, 1 - share ^ 1.6)) * dt
		end
		if input.brake > 0 then
			if ahead > 1 then
				ahead = math.max(0, ahead - 88 * input.brake * dt)
			else
				ahead = math.max(-stats.top * 0.32, ahead - stats.pull * 0.8 * input.brake * dt)
			end
		end
		if input.gas <= 0 and input.brake <= 0 then
			ahead -= math.sign(ahead) * math.min(math.abs(ahead), (6 + math.abs(ahead) * 0.16) * dt)
		end
		-- turning: little when slow, less again when very fast
		local pace = math.clamp(math.abs(ahead) / 16, 0, 1) * (1 - 0.42 * math.clamp(share, 0, 1))
		local drift = input.drift and math.abs(ahead) > 24
		local rate = math.rad(stats.turn) * pace * (if drift then 1.32 else 1)
		local before = body.yaw
		body.yaw -= body.steer * rate * dt * math.sign(ahead)
		-- the speed stays where it was, the car turns: that becomes sliding, the tyres end it
		local turned = body.yaw - before
		local c, s = math.cos(turned), math.sin(turned)
		ahead, side = ahead * c - side * s, side * c + ahead * s
		side *= math.exp(-stats.grip * (if drift then 0.24 else 1) * dt)
		if drift then
			ahead -= math.abs(side) * 0.22 * dt
		end
		fx, fz = -math.sin(body.yaw), -math.cos(body.yaw)
		rx, rz = -fz, fx
	else
		body.yaw -= body.steer * 0.5 * dt
	end
	body.vx, body.vz = fx * ahead + rx * side, fz * ahead + rz * side
	body.x += body.vx * dt
	body.z += body.vz * dt
	local now = rise(body, stats.half * 0.8)
	if now > 2.6 and now >= wasRise then
		body.hit = math.max(body.hit, math.sqrt(body.vx ^ 2 + body.vz ^ 2))
		body.x, body.z = wasX, wasZ
		body.vx *= -0.3
		body.vz *= -0.3
	end
	-- up and down
	local ground = City.height(body.x, body.z)
	if body.air > 0 or body.y > ground + 0.6 then
		body.vy -= GRAVITY * dt
		body.y += body.vy * dt
		body.air += dt
		body.pitch += math.clamp(math.clamp(body.vy / 60, -0.3, 0.3) - body.pitch, -dt * 1.2, dt * 1.2)
		if body.y <= ground then
			body.y, body.vy = ground, 0
			body.landed, body.air = body.air, 0
		end
	else
		local step = ground - body.y
		if step <= 2.6 then
			local climb = step / dt
			body.y = ground
			-- keeps the way up of the jump for the moment when the ground ends
			body.vy = if climb > 0 then math.min(climb, 40) elseif step < -0.01 then climb else body.vy * 0.5
			body.pitch += (math.clamp(math.atan2(climb, math.max(math.abs(ahead), 12)) * math.sign(ahead), -0.4, 0.4) - body.pitch) * math.min(1, dt * 12)
		end
	end
	collide(body, stats)
	fx, fz = -math.sin(body.yaw), -math.cos(body.yaw)
	body.speed = body.vx * fx + body.vz * fz
	body.slide = body.vx * -fz + body.vz * fx
end

-- Moves the car by dt seconds in equal small steps, so slow phones drive the same way.
function Drive.move(body: Body, stats: Stats, input: Input, dt: number)
	body.hit, body.landed = 0, 0
	local left = math.min(dt, 0.25)
	while left > 1e-5 do
		local part = math.min(left, STEP)
		step(body, stats, input, part)
		left -= part
	end
end

-- Two cars push each other apart. Returns how hard they met.
function Drive.bump(a: Body, aWeight: number, aHalf: number, b: Body, bWeight: number, bHalf: number): number
	local dx, dz = a.x - b.x, a.z - b.z
	if dx * dx + dz * dz > (aHalf + bHalf + 4) ^ 2 or math.abs(a.y - b.y) > 5 then
		return 0
	end
	local best, bx, bz = 0, 0, 0
	local r = 3.4
	local afx, afz, bfx, bfz = -math.sin(a.yaw), -math.cos(a.yaw), -math.sin(b.yaw), -math.cos(b.yaw)
	for i = -1, 1 do
		for j = -1, 1 do
			local ex = a.x + afx * (aHalf - r) * i - b.x - bfx * (bHalf - r) * j
			local ez = a.z + afz * (aHalf - r) * i - b.z - bfz * (bHalf - r) * j
			local d = math.sqrt(ex * ex + ez * ez)
			local deep = r * 2 - d
			if deep > best and d > 1e-4 then
				best, bx, bz = deep, ex / d, ez / d
			end
		end
	end
	if best <= 0 then
		return 0
	end
	local total = aWeight + bWeight
	a.x += bx * best * bWeight / total
	a.z += bz * best * bWeight / total
	b.x -= bx * best * aWeight / total
	b.z -= bz * best * aWeight / total
	local into = (a.vx - b.vx) * bx + (a.vz - b.vz) * bz
	if into >= 0 then
		return 0
	end
	local push = -into * 1.35 / total
	a.vx += bx * push * bWeight
	a.vz += bz * push * bWeight
	b.vx -= bx * push * aWeight
	b.vz -= bz * push * aWeight
	return -into
end

return Drive
