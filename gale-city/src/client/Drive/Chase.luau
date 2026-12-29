--!strict
-- The alarm of the patrol. Speed cameras, crashes and urgent parcels raise it, up to three cars come after the player.
-- Out of their sight it falls. Standing next to a patrol for a moment means a fine.
-- The patrol lives on the device of the player it follows; the server pays or takes the fine (JobService).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Cars = require(Shared.Config.Cars)
local City = require(Shared.City)
local Drive = require(Shared.Drive)
local GameConfig = require(Shared.Config.GameConfig)
local Patrol = require(Shared.Patrol)
local CarView = require(script.Parent.CarView)
local Driver = require(script.Parent.Driver)
local Street = require(script.Parent.Street)
local Signal = require(script.Parent.Parent.Core.Signal)
local Sound = require(script.Parent.Parent.Core.Sound)
local State = require(script.Parent.Parent.Core.State)

type Unit = { view: CarView.View, body: Drive.Body, mind: Patrol.Mind, siren: Sound?, clash: number, away: number, light: { PointLight } }

local A = GameConfig.ALARM
local Chase = {
	level = 0, -- 0 to 100
	seen = false,
	holding = 0, -- 0 to 1: how close the patrol is to catching the player
	units = {} :: { Unit },
	began = Signal.new(),
	escaped = Signal.new(), -- coins
	caught = Signal.new(), -- { fine, job }
	flash = Signal.new(), -- a speed camera
}
local active = false
local held = 0
local cameras: { number } = {}
local since = 0

function Chase.wanted(): number
	local count = 0
	for _, from in A.LEVELS do
		if Chase.level >= from then
			count += 1
		end
	end
	return count
end

function Chase.raise(amount: number)
	if not Driver.driving or Driver.locked then
		return
	end
	Chase.level = math.min(A.max, Chase.level + amount)
	if not active then
		active = true
		since = 0
		Chase.level = math.max(Chase.level, 18)
		task.spawn(State.request, "alarm")
		Sound.music("chase")
		Chase.began:fire()
	end
end

local function remove(index: number)
	local unit = table.remove(Chase.units, index)
	if unit then
		CarView.destroy(unit.view)
	end
end

-- A crossing out of sight, not too far away.
local function place(): (number, number)
	local b = Driver.body
	local best, bx, bz = math.huge, City.crossing(1)
	for node = 1, #City.XS * #City.ZS do
		local x, z = City.crossing(node)
		local d = math.sqrt((x - b.x) ^ 2 + (z - b.z) ^ 2)
		local ahead = (x - b.x) * -math.sin(b.yaw) + (z - b.z) * -math.cos(b.yaw)
		-- better behind the player, never right in front of the camera
		local cost = math.abs(d - 170) + (if ahead > 0 then 60 else 0) + (if d < 110 then 400 else 0)
		for _, unit in Chase.units do
			if (unit.body.x - x) ^ 2 + (unit.body.z - z) ^ 2 < 30 ^ 2 then
				cost += 300
			end
		end
		if cost < best then
			best, bx, bz = cost, x, z
		end
	end
	return bx, bz
end

local function add()
	local x, z = place()
	local b = Driver.body
	local ax, az = Patrol.aim(x, z, b.x, b.z)
	local body = Drive.new(x, z, math.atan2(-(ax - x), -(az - z)))
	local view = CarView.new("Patrol", nil, CFrame.new(x, 0, z) * CFrame.Angles(0, body.yaw, 0), true)
	local lights = {}
	for i, color in { "8A5BE8", "FFC53D" } do
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(if i == 1 then 1.4 else -1.4, 6.4, 0)
		at.Parent = view.root
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(color)
		light.Range = 26
		light.Brightness = 3
		light.Parent = at
		table.insert(lights, light)
	end
	table.insert(Chase.units, {
		view = view,
		body = body,
		mind = Patrol.mind((#Chase.units % 3) - 1),
		siren = Sound.loop("siren", view.root),
		clash = 0,
		away = 0,
		light = lights,
	})
end

local function finish()
	active, held = false, 0
	Chase.level, Chase.seen, Chase.holding = 0, false, 0
	for i = #Chase.units, 1, -1 do
		remove(i)
	end
	Sound.music("music")
end

local function cameraWatch(dt: number)
	local b = Driver.body
	for i, camera in City.cameras do
		cameras[i] = math.max(0, (cameras[i] or 0) - dt)
		if cameras[i] == 0 and b.speed * GameConfig.KMH > A.cameraSpeed and (b.x - camera.x) ^ 2 + (b.z - camera.z) ^ 2 < 20 ^ 2 then
			cameras[i] = 8
			Sound.play("camera")
			Chase.flash:fire()
			Chase.raise(A.camera)
		end
	end
end

local function follow(dt: number)
	local me = Driver.body
	since += dt
	while #Chase.units < Chase.wanted() do
		add()
	end
	if #Chase.units > math.max(Chase.wanted(), 1) then
		remove(#Chase.units)
	end
	local seen, nearest = false, math.huge
	for i, unit in Chase.units do
		local b = unit.body
		Drive.move(b, Cars.Patrol, Patrol.think(unit.mind, b, me, dt), dt)
		for j = i + 1, #Chase.units do
			Drive.bump(b, 1, Cars.Patrol.half, Chase.units[j].body, 1, Cars.Patrol.half)
		end
		unit.clash = math.max(0, unit.clash - dt)
		local hard = Drive.bump(me, Driver.stats.weight, Driver.stats.half, b, Cars.Patrol.weight, Cars.Patrol.half)
		if hard > 0 then
			Driver.crash(hard)
			if hard > 16 and unit.clash == 0 then
				unit.clash = 1.5
				Chase.raise(A.patrol * 0.5)
			end
		end
		local d = math.sqrt((b.x - me.x) ^ 2 + (b.z - me.z) ^ 2)
		nearest = math.min(nearest, d)
		if d < 45 or (d < A.sight and not City.blocked(b.x, b.z, me.x, me.z)) then
			seen = true
		end
		CarView.move(unit.view, CFrame.new(b.x, b.y, b.z) * CFrame.Angles(0, b.yaw, 0) * CFrame.Angles(b.pitch, 0, 0), b.speed, b.steer, dt)
		CarView.skid(unit.view, math.abs(b.slide) > 14)
		local blink = (os.clock() * 5 + i) % 2 < 1
		unit.light[1].Enabled, unit.light[2].Enabled = blink, not blink
		-- one that lost the way comes back from another side
		unit.away = if d > 240 then unit.away + dt else 0
		if unit.away > 5 then
			unit.away = 0
			b.x, b.z = place()
			b.vx, b.vz = 0, 0
		end
	end
	Chase.seen = seen
	local pace = math.sqrt(me.vx ^ 2 + me.vz ^ 2)
	held = if nearest < A.catchRadius and pace < A.catchSpeed then held + dt else math.max(0, held - dt * 1.5)
	Chase.holding = math.clamp(held / A.caught, 0, 1)
	if held >= A.caught then
		Driver.locked = true
		Sound.play("caught")
		finish()
		task.spawn(function()
			local ok, result = State.request("caught")
			Chase.caught:fire(if ok then result else { fine = 0 })
			task.wait(2.2)
			Driver.locked = false
		end)
		return
	end
	if seen then
		Chase.level = math.min(A.max, Chase.level + dt * 1.1)
	elseif since > 3 then
		Chase.level -= dt * A.calm
		if Chase.level <= 0 then
			finish()
			task.spawn(function()
				local ok, coins = State.request("escaped")
				Chase.escaped:fire(if ok then coins else 0)
			end)
		end
	end
end

function Chase.active(): boolean
	return active
end

function Chase.start()
	Street.bumped:connect(function(hard)
		if not active and hard < A.light then
			return -- a scratch in the traffic is forgiven
		end
		Chase.raise(A.crash * math.clamp(hard / 40, 0.5, 1.5))
	end)
	-- the passenger's parcel is on board: the race begins
	State.on("job", function(job)
		if job.kind == "courier" and job.stage == "carry" then
			Chase.raise(45)
		end
	end)
	Driver.changed:connect(function(driving)
		if not driving and active then
			-- who gets out is not followed any more, but gets nothing either
			finish()
		end
	end)
	RunService.PreRender:Connect(function(dt)
		if not Driver.driving then
			return
		end
		cameraWatch(dt)
		if active then
			follow(math.min(dt, 0.1))
		end
	end)
end

return Chase
