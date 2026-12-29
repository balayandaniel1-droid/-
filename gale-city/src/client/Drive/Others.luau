--!strict
-- Cars of the other players, and the places of the own parked car as the server tells them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Cars = require(Shared.Config.Cars)
local Drive = require(Shared.Drive)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Wire = require(Shared.Wire)
local CarView = require(script.Parent.CarView)
local Driver = require(script.Parent.Driver)

export type Other = { view: CarView.View, look: string, from: Wire.Place, to: Wire.Place, at: number, body: Drive.Body, car: Cars.Car }

local Others = { list = {} :: { [Player]: Other } }
local player = Players.LocalPlayer
local latest: { [number]: Wire.Place } = {}

local function owner(slot: number): Player?
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("Slot") == slot then
			return other
		end
	end
	return nil
end

local function cframe(p: Wire.Place): CFrame
	return CFrame.new(p.x, p.y, p.z) * CFrame.Angles(0, p.yaw, 0)
end

local function arrive(p: Wire.Place)
	latest[p.slot] = p
	local who = owner(p.slot)
	if not who then
		return
	end
	if who == player then
		local b = Driver.body
		if not Driver.driving and (math.abs(b.x - p.x) > 0.5 or math.abs(b.z - p.z) > 0.5) then
			Driver.put(p.x, p.z, p.yaw)
		end
		return
	end
	local id, paint = who:GetAttribute("Car"), who:GetAttribute("Paint")
	local car = if type(id) == "string" then Cars.ById[id] else nil
	if not car or type(paint) ~= "string" then
		return
	end
	local other = Others.list[who]
	if other and other.look ~= car.id .. paint then
		CarView.destroy(other.view)
		Others.list[who] = nil
		other = nil :: any
	end
	if not other then
		Others.list[who] = {
			view = CarView.new(car.id, paint, cframe(p), true),
			look = car.id .. paint,
			from = p,
			to = p,
			at = os.clock(),
			body = Drive.new(p.x, p.z, p.yaw),
			car = car,
		}
		return
	end
	other.from, other.to, other.at = other.to, p, os.clock()
end

local function remove(who: Player)
	local other = Others.list[who]
	if other then
		CarView.destroy(other.view)
		Others.list[who] = nil
	end
end

function Others.start()
	Net.Drive.OnClientEvent:Connect(function(message: any)
		if typeof(message) ~= "buffer" then
			return
		end
		for at = 0, buffer.len(message) - Wire.SIZE, Wire.SIZE do
			arrive(Wire.read(message, at))
		end
	end)
	Players.PlayerRemoving:Connect(remove)
	RunService.PreRender:Connect(function(dt)
		for _, other in Others.list do
			-- between the last two places, a little ahead when a message is late
			local k = math.min((os.clock() - other.at) / GameConfig.SEND_RATE, 1.6)
			local a, b = other.from, other.to
			local far = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 > 60 ^ 2
			local at = if far then cframe(b) else cframe(a):Lerp(cframe(b), k)
			CarView.move(other.view, at, b.speed, b.steer, dt)
			CarView.skid(other.view, b.drift)
			local body = other.body
			body.x, body.y, body.z, body.yaw = at.X, at.Y, at.Z, b.yaw
			body.vx, body.vz = -math.sin(b.yaw) * b.speed, -math.cos(b.yaw) * b.speed
			-- Everybody moves only the own car.
			if Driver.driving then
				Driver.crash(Drive.bump(Driver.body, Driver.stats.weight, Driver.stats.half, body, other.car.weight, other.car.half))
			end
		end
	end)
end

return Others
