--!strict
-- The traffic as this client sees it. A car stops behind the player and drives on later; one that was hit slides away
-- and comes back when nobody looks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Drive = require(Shared.Drive)
local Traffic = require(Shared.Traffic)
local CarView = require(script.Parent.CarView)
local Driver = require(script.Parent.Driver)
local Signal = require(script.Parent.Parent.Core.Signal)
local Sound = require(script.Parent.Parent.Core.Sound)

type Car = { car: Traffic.Car, view: CarView.View, body: Drive.Body, late: number, speed: number, hit: number }

local Street = {
	bumped = Signal.new(), -- the player hit a car of the town, how hard
}
local list: { Car } = {}
local HALF, WEIGHT = 7.2, 1.1
local ROLL = { gas = 0, brake = 0, steer = 0, drift = true }
local STATS = { top = 100, pull = 0, grip = 1.6, turn = 0, half = HALF, wide = 3.4 }
local lastHorn = 0

-- Somebody in front, on the way of the car?
local function blocked(b: Drive.Body): boolean
	local fx, fz = -math.sin(b.yaw), -math.cos(b.yaw)
	local function ahead(x: number, z: number, reach: number): boolean
		local dx, dz = x - b.x, z - b.z
		local along = dx * fx + dz * fz
		return along > 2 and along < reach and math.abs(dx * fz - dz * fx) < 5.6
	end
	if ahead(Driver.body.x, Driver.body.z, 25) then
		return true
	end
	if not Driver.driving then
		local camera = Workspace.CurrentCamera
		local subject = camera and camera.CameraSubject
		local root = subject and subject:IsA("Humanoid") and subject.RootPart
		if root and ahead(root.Position.X, root.Position.Z, 20) then
			return true
		end
	end
	for _, other in list do
		if other.body ~= b and ahead(other.body.x, other.body.z, 19) then
			return true
		end
	end
	return false
end

function Street.start()
	for _, car in Traffic.cars do
		local x, z, yaw = Traffic.at(car.ring, car.start)
		local view = CarView.new(car.model, car.paint, CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0))
		table.insert(list, { car = car, view = view, body = Drive.new(x, z, yaw), late = 0, speed = car.speed, hit = 0 })
	end
	RunService.PreRender:Connect(function(dt)
		local now = Workspace:GetServerTimeNow()
		local me = Driver.body
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for _, item in list do
			local b, car = item.body, item.car
			local far = (b.x - eye.X) ^ 2 + (b.z - eye.Z) ^ 2
			local before = b.steer
			if item.hit > 0 then
				-- pushed: slides like a car without a driver
				item.hit -= dt
				Drive.move(b, STATS, ROLL, dt)
				if item.hit <= 0 then
					if far < 170 ^ 2 then
						item.hit = 0.5
					else
						item.late, item.speed = 0, car.speed
					end
				end
			else
				local halt = far < 200 ^ 2 and blocked(b)
				local want = if halt then 0 else car.speed
				if halt and item.speed > 14 and os.clock() - lastHorn > 4 then
					lastHorn = os.clock()
					Sound.play("horn", 0.9 + (car.ring % 3) * 0.12)
				end
				item.speed += math.clamp(want - item.speed, -dt * 60, dt * 18)
				-- after a stop a car drives behind its time table; it does not hurry
				item.late += (car.speed - item.speed) * dt
				local x, z, yaw = Traffic.at(car.ring, car.start + car.speed * (now % 100000) - item.late)
				before = (b.yaw - yaw + math.pi) % (2 * math.pi) - math.pi
				b.x, b.z, b.y, b.yaw = x, z, 0, yaw
				b.vx, b.vz, b.speed = -math.sin(yaw) * item.speed, -math.cos(yaw) * item.speed, item.speed
			end
			local steer = if item.hit > 0 then 0 else math.clamp(before / math.max(dt, 0.001) * 0.4, -1, 1)
			CarView.move(item.view, CFrame.new(b.x, b.y, b.z) * CFrame.Angles(0, b.yaw, 0), b.speed, steer, dt, far > 160 ^ 2)
			if Driver.driving then
				local hard = Drive.bump(me, Driver.stats.weight, Driver.stats.half, b, WEIGHT, HALF)
				if hard > 0 then
					Driver.crash(hard)
					if hard > 14 then
						item.hit = 6
						Street.bumped:fire(hard)
					end
				end
			end
		end
	end)
end

return Street
