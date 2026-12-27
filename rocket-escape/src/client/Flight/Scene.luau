--!strict
-- The place where the flight happens: a long tube far away from the map, seen only by this client.
-- Course coordinates: s studs forward, x to the right, y up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local FlightCourse = require(Shared.FlightCourse)
local Rockets = require(Shared.Config.Rockets)
local Worlds = require(Shared.Config.Worlds)
local MeshIndex = require(Shared.MeshIndex)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local Exhaust = require(script.Parent.Exhaust)

local Scene = {}
Scene.__index = Scene

-- Behind the backs of all the worlds: the flight goes towards -Z and never sees the map.
local ORIGIN = Vector3.new(0, 3000, -3000)
local AHEAD, BEHIND = 430, 30
local LOOK: { [string]: { any } } = { -- model, scale, spin in rad/s
	coin = { "Coin", 1, 3 },
	ring = { "SpaceRing", 1, 0 },
	orb = { "FuelOrb", 1.1, 1.5 },
	booster = { "Booster", 1, 0 },
	cloud = { "GiftCloud", 1.3, 0.6 },
	gem = { "Gem", 1.3, 2.4 },
	artifact = { "Artifact", 1.2, 1.6 },
	rock = { "Asteroid", 1.35, 0.7 },
}
local SPARK: { [string]: Color3 } = {
	coin = Color3.fromHex("FFD34E"),
	ring = Color3.fromHex("65DFFF"),
	orb = Color3.fromHex("6BFF8F"),
	booster = Color3.fromHex("FF9A3C"),
	cloud = Color3.fromHex("FFFFFF"),
	gem = Color3.fromHex("65DFFF"),
	artifact = Color3.fromHex("C08CFF"),
	rock = Color3.fromHex("B0A8A0"),
}

export type Item = { data: FlightCourse.Item, model: Model, taken: number? }

function Scene.point(s: number, x: number, y: number): Vector3
	return ORIGIN + Vector3.new(x, y, -s)
end

function Scene.new(info: any)
	local folder = Instance.new("Folder")
	folder.Name = "FlightScene"
	folder.Parent = Workspace
	local rocket = Rockets.ById[info.rocket] or Rockets.List[1]
	local size = MeshIndex.Assets[rocket.id].size
	local scale = 10 / math.max(size[2], size[1] * 1.15)
	local model = Models.create(rocket.id, CFrame.new(Scene.point(0, 0, 0)), { scale = scale, dynamic = true, parent = folder, shadow = false })
	local root = model.PrimaryPart :: BasePart
	local exhaust = Exhaust.attach(root, rocket.id, scale)
	exhaust:hold()

	local spark = Instance.new("ParticleEmitter")
	spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spark.Enabled = false
	spark.Lifetime = NumberRange.new(0.25, 0.5)
	spark.Speed = NumberRange.new(10, 26)
	spark.SpreadAngle = Vector2.new(180, 180)
	spark.Size = NumberSequence.new(1.4, 0)
	spark.LightEmission = 1
	spark.LightInfluence = 0
	spark.Parent = root

	local self = setmetatable({
		folder = folder,
		info = info,
		model = model,
		root = root,
		exhaust = exhaust,
		spark = spark,
		half = size[2] * scale / 2,
		items = {} :: { Item },
		chunk = -1,
		lines = {} :: { BasePart },
		lineAt = {} :: { Vector3 },
		rng = Random.new(info.seed),
	}, Scene)
	self:scenery()
	return self
end

export type Scene = typeof(Scene.new({} :: any))

-- Clouds first, then planets, satellites and asteroids along the road.
function Scene.scenery(self: any)
	local rng = self.rng :: Random
	local low = Settings.low()
	local function put(name: string, s: number, x: number, y: number, scale: number)
		Models.create(
			name,
			CFrame.new(Scene.point(s, x, y)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
			{ scale = scale, parent = self.folder, shadow = false }
		)
	end
	local function aside(near: number, far: number): (number, number)
		local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(near, far)
		return math.cos(angle) * distance, math.sin(angle) * distance
	end
	local world = Worlds.ById[self.info.world]
	local air = world ~= nil and world.sky.density > 0
	for i = 1, if low then 12 else 30 do
		local x, y = aside(46, 130)
		put(if air then "CloudPuff" else "Asteroid", i * (if low then 95 else 40) + rng:NextNumber(0, 30), x, y, rng:NextNumber(0.9, 2.2))
	end
	local planets = { "PlanetMoon", "PlanetMars", "PlanetCrystal", "PlanetIce", "PlanetGolden", "Sun" }
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	for i, name in planets do
		put(name, 1500 + (i - 1) * 1700, side * rng:NextNumber(150, 240), rng:NextNumber(-60, 90), rng:NextNumber(5, 9))
		side = -side
	end
	for i = 1, if low then 10 else 26 do
		local x, y = aside(50, 150)
		put(if i % 6 == 0 then "Satellite" else "Asteroid", 1500 + i * 380 + rng:NextNumber(0, 200), x, y, rng:NextNumber(0.8, 2.6))
	end
	for i = 1, if low then 8 else 20 do
		local line = Instance.new("Part")
		line.Size = Vector3.new(0.16, 0.16, 16)
		line.Material = Enum.Material.Neon
		line.Color = Color3.fromHex("DDF6FF")
		line.Transparency = 0.55
		line.Anchored = true
		line.CanCollide = false
		line.CanTouch = false
		line.CanQuery = false
		line.CastShadow = false
		line.Parent = self.folder
		self.lines[i] = line
		local x, y = aside(16, 44)
		self.lineAt[i] = Vector3.new(x, y, rng:NextNumber(0, 260))
	end
end

-- Creates the items ahead and removes the ones left behind.
function Scene.stream(self: any, s: number)
	while (self.chunk + 1) * FlightCourse.CHUNK < s + AHEAD do
		self.chunk += 1
		for _, data in FlightCourse.chunk(self.info.seed, self.chunk, self.info.options) do
			local look = LOOK[data.kind]
			local model = Models.create(look[1], CFrame.new(Scene.point(data.s, data.x, data.y)), { scale = look[2], dynamic = true, parent = self.folder, shadow = false })
			table.insert(self.items, { data = data, model = model })
		end
	end
	for i = #self.items, 1, -1 do
		local item = self.items[i]
		if item.data.s < s - BEHIND then
			item.model:Destroy()
			table.remove(self.items, i)
		end
	end
end

-- The item flies into the rocket instead of just vanishing.
function Scene.take(self: any, item: Item)
	item.taken = os.clock()
	self.spark.Color = ColorSequence.new(SPARK[item.data.kind])
	self.spark:Emit(if item.data.kind == "coin" then 5 else 22)
end

function Scene.update(self: any, s: number, x: number, y: number, tilt: Vector2, dt: number)
	local now = os.clock()
	local center = Scene.point(s, x, y)
	-- Nose forward: the model stands upright, so it is laid down first.
	local cframe = CFrame.new(center) * CFrame.Angles(tilt.Y * 0.35, -tilt.X * 0.35, -tilt.X * 0.7) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -self.half, 0)
	Models.move(self.model, cframe)

	local parts, frames = {}, {}
	for i = #self.items, 1, -1 do
		local item = self.items[i] :: Item
		local root = item.model.PrimaryPart
		if root then
			local data = item.data
			local place = Scene.point(data.s, data.x, data.y)
			if item.taken and data.kind ~= "ring" and data.kind ~= "booster" and data.kind ~= "rock" then
				local k = (now - item.taken) / 0.16
				if k >= 1 then
					item.model:Destroy()
					table.remove(self.items, i)
					continue
				end
				place = place:Lerp(center, k)
			end
			local spin = LOOK[data.kind][3]
			table.insert(parts, root)
			table.insert(frames, CFrame.new(place) * CFrame.Angles(if data.kind == "rock" then now * 0.5 + data.id else 0, now * spin + data.s * 0.02, 0))
		end
	end
	for i, line in self.lines do
		local at = self.lineAt[i]
		-- Lines run towards the camera and start again far ahead.
		local forward = 230 - (at.Z + s * 2.2) % 260
		table.insert(parts, line)
		table.insert(frames, CFrame.new(Scene.point(s + forward, at.X, at.Y)))
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Scene.destroy(self: any)
	self.folder:Destroy()
end

return Scene
