--!strict
-- Every player has one car on the street. Its driver moves it (client/Drive/Driver), the server checks
-- how far it can have come, keeps its place and tells it to everybody.
-- Attributes of a Player: Slot (number of the car), Car, Paint (what it looks like), Driving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local City = require(Shared.City)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Stats = require(Shared.Stats)
local Wire = require(Shared.Wire)
local DataService = require(script.Parent.DataService)
local Router = require(script.Parent.Router)
local StoryService = require(script.Parent.StoryService)

export type Car = {
	place: Wire.Place,
	driving: boolean,
	at: number, -- time of the last accepted place
	free: number, -- studs that the car may still go
	travelled: number, -- on wheels, for the jobs
	refused: number,
	called: number,
}

local CarService = {}
local cars: { [Player]: Car } = {}
local LOOSE = 1.4 -- a push from another car makes it faster than its engine
local HIDDEN = -14 -- a driver waits under the street, the car is what everybody sees

function CarService.get(player: Player): Car?
	return cars[player]
end

local function rootOf(player: Player): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid, humanoid and humanoid.RootPart
end

local function top(player: Player): number
	local data = DataService.get(player)
	return if data then Stats.car(data.car, data.cars[data.car]).top else 100
end

-- Name and colour of the car for all clients.
function CarService.look(player: Player)
	local data = DataService.get(player)
	if data then
		player:SetAttribute("Car", data.car)
		player:SetAttribute("Paint", data.cars[data.car].paint)
	end
end

local function put(car: Car, x: number, z: number, yaw: number)
	local p = car.place
	p.x, p.y, p.z, p.yaw = x, City.height(x, z), z, yaw
	p.steer, p.speed, p.drift, p.brake = 0, 0, false, false
	car.at, car.free = os.clock(), 0
end

-- Sends the driver back to the last good place.
local function correct(player: Player, car: Car)
	Router.push(player, "place", { x = car.place.x, z = car.place.z, yaw = car.place.yaw })
end

function CarService.accept(player: Player, p: Wire.Place): boolean
	local car = cars[player]
	if not car or not car.driving then
		return false
	end
	local now = os.clock()
	local limit = top(player) * LOOSE
	car.free = math.min(car.free + (now - car.at) * limit, limit * 1.5)
	car.at = now
	local old = car.place
	local way = math.sqrt((p.x - old.x) ^ 2 + (p.z - old.z) ^ 2)
	local E = City.EDGE
	local inside = p.x >= E.x0 and p.x <= E.x1 and p.z >= E.z0 and p.z <= E.z1 and p.y >= 0 and p.y < 60
	if way > car.free + 6 or not inside or math.abs(p.speed) > limit * 1.2 then
		car.refused += 1
		if car.refused % 6 == 1 then
			correct(player, car)
		end
		return false
	end
	car.refused = 0
	car.free = math.max(0, car.free - way)
	car.travelled += way
	p.slot = old.slot
	car.place = p
	return true
end

-- Free ground next to a car for its driver.
local function beside(p: Wire.Place): (number, number)
	local rx, rz = math.cos(p.yaw), -math.sin(p.yaw)
	for _, out in { -7, 7, -10, 10, -14, 14 } do
		local x, z = p.x + rx * out, p.z + rz * out
		if City.free(x, z, 1.6) and City.height(x, z) == 0 then
			return x, z
		end
	end
	local x, z = City.street(p.x, p.z)
	return x, z
end

local function leave(player: Player, car: Car)
	car.driving = false
	car.place.speed, car.place.steer, car.place.drift, car.place.brake = 0, 0, false, false
	player:SetAttribute("Driving", false)
	local _, root = rootOf(player)
	if root then
		local x, z = beside(car.place)
		root.CFrame = CFrame.new(x, 3.6, z) * CFrame.Angles(0, car.place.yaw, 0)
		root.Anchored = false
	end
end

local function enter(player: Player): (boolean, string?)
	local car = cars[player]
	local humanoid, root = rootOf(player)
	if not car or car.driving or not humanoid or not root or humanoid.Health <= 0 then
		return false, "busy"
	end
	local p = car.place
	if (Vector3.new(p.x, root.Position.Y, p.z) - root.Position).Magnitude > GameConfig.ENTER_DISTANCE + 8 then
		return false, "far"
	end
	root.Anchored = true
	root.CFrame = CFrame.new(p.x, HIDDEN, p.z)
	car.driving, car.at, car.free = true, os.clock(), 0
	player:SetAttribute("Driving", true)
	StoryService.progress(player, "enter")
	return true, nil
end

-- The car comes to the street next to its owner.
local function call(player: Player): (boolean, string?)
	local car = cars[player]
	local _, root = rootOf(player)
	if not car or car.driving or not root then
		return false, "busy"
	end
	if os.clock() - car.called < 4 then
		return false, "busy"
	end
	car.called = os.clock()
	local at = root.Position
	local x, z, vertical = City.street(at.X, at.Z)
	-- the lane at the side where the player stands, looking the way this lane goes
	local side = if vertical then (if at.X >= x then 1 else -1) else (if at.Z >= z then 1 else -1)
	if vertical then
		put(car, x + side * City.LANE, z, if side > 0 then 0 else math.pi)
	else
		put(car, x, z + side * City.LANE, if side > 0 then math.pi / 2 else -math.pi / 2)
	end
	return true, nil
end

-- Puts the car on its place in front of the garage.
local function park(player: Player, car: Car)
	local d = City.depot
	local n = (car.place.slot - 1) % 5 - 2
	put(car, d.x + n * 14, d.z, math.rad(d.turn))
end

local function slot(): number
	local used = {}
	for _, car in cars do
		used[car.place.slot] = true
	end
	local n = 1
	while used[n] do
		n += 1
	end
	return n
end

local function spawnCharacter(player: Player)
	local car = cars[player]
	if car and car.driving then
		car.driving = false
		player:SetAttribute("Driving", false)
	end
	if player.Parent then
		player:LoadCharacterAsync()
	end
end

local function broadcast(all: boolean)
	local list = {}
	for _, car in cars do
		if car.driving or all then
			table.insert(list, car.place)
		end
	end
	if #list == 0 then
		return
	end
	local message = buffer.create(#list * Wire.SIZE)
	for i, place in list do
		Wire.write(message, (i - 1) * Wire.SIZE, place)
	end
	Net.Drive:FireAllClients(message)
end

function CarService.start()
	DataService.onReady(function(player)
		local car: Car = {
			place = { slot = slot(), x = 0, y = 0, z = 0, yaw = 0, steer = 0, speed = 0, drift = false, brake = false },
			driving = false,
			at = os.clock(),
			free = 0,
			travelled = 0,
			refused = 0,
			called = -60,
		}
		cars[player] = car
		park(player, car)
		CarService.look(player)
		player:SetAttribute("Slot", car.place.slot)
		player:SetAttribute("Driving", false)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Once(function()
					task.wait(3)
					spawnCharacter(player)
				end)
			end
		end)
		task.spawn(spawnCharacter, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		cars[player] = nil
	end)
	Router.on("enter", {}, 0.3, enter)
	Router.on("call", {}, 0.5, call)
	Router.on("exit", {}, 0.3, function(player)
		local car = cars[player]
		if not car or not car.driving then
			return false, "busy"
		end
		leave(player, car)
		return true
	end)
	Net.Drive.OnServerEvent:Connect(function(player: Player, message: any)
		if typeof(message) ~= "buffer" or buffer.len(message) ~= Wire.SIZE then
			return
		end
		CarService.accept(player, Wire.read(message, 0))
	end)
	local since, rest = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		rest += dt
		if since >= GameConfig.SEND_RATE then
			since %= GameConfig.SEND_RATE
			-- parked cars are told once a second
			local all = rest >= 1
			if all then
				rest = 0
			end
			broadcast(all)
		end
	end)
end

return CarService
