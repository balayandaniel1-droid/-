--!strict
-- The road of the flight, seen only by this client: the rocket, the items of the course, the sights beside it.
-- Course coordinates (s, x, y): see Path.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local FlightCourse = require(Shared.FlightCourse)
local ModelInfo = require(Shared.ModelInfo)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local Exhaust = require(script.Parent.Exhaust)
local Path = require(script.Parent.Path)
local Sights = require(script.Parent.Sights)

local Scene = {}
Scene.__index = Scene

local AHEAD, BEHIND = 430, 30 -- items
local NEW_SIGHTS = 3 -- in one frame
local SHIFT = Vector3.new(0, 20000, 0) -- open space lies high above all the worlds
local LOOK: { [string]: { any } } = { -- model, scale, spin in rad/s
	coin = { "Coin", 1.1, 3 },
	ring = { "SpaceRing", 1, 0 },
	orb = { "FuelOrb", 1.2, 1.5 },
	booster = { "Booster", 1.1, 0 },
	cloud = { "GiftCloud", 1.4, 0.6 },
	gem = { "Gem", 1.5, 2.4 },
	artifact = { "Artifact", 1.3, 1.6 },
	rock = { "LavaRock", 1.4, 0.7 },
}
local SPARK: { [string]: Color3 } = {
	coin = Color3.fromHex("FFD34E"),
	ring = Color3.fromHex("FFE27A"),
	orb = Color3.fromHex("6BFF8F"),
	booster = Color3.fromHex("FF9A3C"),
	cloud = Color3.fromHex("FF9AD8"),
	gem = Color3.fromHex("65DFFF"),
	artifact = Color3.fromHex("C08CFF"),
	rock = Color3.fromHex("FF8A2B"),
}
local STAYS = { ring = true, booster = true, rock = true } -- not swallowed by the rocket

export type Item = { data: FlightCourse.Item, model: Model, place: CFrame, taken: number? }
type Thing = { sight: Sights.Sight, model: Model, place: CFrame, size: number, born: number }

-- All rockets are about ten studs long in flight.
function Scene.scale(rocketId: string): number
	local size = ModelInfo[rocketId].size
	return 10 / math.max(size.Y, size.X * 1.15)
end

local function trail(root: BasePart, tail: number, color: ColorSequence): Trail
	local item = Instance.new("Trail")
	for i, x in { -0.9, 0.9 } do
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(x, tail, 0)
		at.Parent = root
		if i == 1 then
			item.Attachment0 = at
		else
			item.Attachment1 = at
		end
	end
	item.Color = color
	item.Transparency = NumberSequence.new(0.35, 1)
	item.WidthScale = NumberSequence.new(1, 0.1)
	item.Lifetime = 0.3
	item.LightEmission = 1
	item.LightInfluence = 0
	item.FaceCamera = true
	item.Parent = root
	return item
end

-- Built during the countdown, shown by begin().
function Scene.new(info: any)
	local low = Settings.low()
	local folder, space = Instance.new("Folder"), Instance.new("Folder")
	folder.Name, space.Name = "FlightScene", "Space"
	local scale = Scene.scale(info.rocket)
	local size = ModelInfo[info.rocket].size
	local model = Models.create(info.rocket, CFrame.identity, { scale = scale, dynamic = true, parent = folder, shadow = false })
	local root = model.PrimaryPart :: BasePart
	local exhaust = Exhaust.attach(root, info.rocket, scale)
	exhaust:hold()

	local spark = Instance.new("ParticleEmitter")
	spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spark.Enabled = false
	spark.Lifetime = NumberRange.new(0.3, 0.6)
	spark.Speed = NumberRange.new(14, 34)
	spark.SpreadAngle = Vector2.new(180, 180)
	spark.Size = NumberSequence.new(2.4, 0)
	spark.LightEmission = 1
	spark.LightInfluence = 0
	spark.LockedToPart = true
	spark.Parent = root

	local rng = Random.new(info.seed)
	local lines: { BasePart }, lineAt: { Vector3 } = {}, {}
	for i = 1, if low then 10 else 26 do
		local line = Instance.new("Part")
		line.Size = Vector3.new(0.1, 0.1, rng:NextNumber(8, 18))
		line.Material = Enum.Material.Neon
		line.Color = Color3.fromHex("F2FBFF")
		line.Transparency = 1
		line.Anchored = true
		line.CanCollide, line.CanTouch, line.CanQuery, line.CastShadow = false, false, false, false
		line.Parent = folder
		local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(20, 50)
		lines[i] = line
		lineAt[i] = Vector3.new(math.cos(angle) * distance, math.sin(angle) * distance, rng:NextNumber(0, 260))
	end

	return setmetatable({
		folder = folder,
		space = space, -- the sights of open space wait here
		inSpace = false,
		fogged = false,
		info = info,
		path = Path.new(Vector3.zero, Vector3.zAxis),
		model = model,
		root = root,
		exhaust = exhaust,
		spark = spark,
		trail = trail(root, 0.6 * scale, ColorSequence.new(exhaust.inner, exhaust.outer)),
		half = size.Y * scale / 2,
		center = Vector3.zero,
		turn = CFrame.identity, -- how the rocket stood when the flight began
		items = {} :: { Item },
		chunk = -1,
		plan = Sights.list(info.world, info.seed, low),
		planned = 1,
		things = {} :: { Thing },
		lines = lines,
		lineAt = lineAt,
	}, Scene)
end
export type Scene = typeof(Scene.new({} :: any))

-- The middle of the rocket is at the start of the road from now on. rocket: its CFrame on the pad stage.
function Scene.begin(self: Scene, origin: Vector3, side: Vector3, rocket: CFrame)
	self.path = Path.new(origin, side)
	self.turn = (self.path:at(0) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi, 0)).Rotation:Inverse() * rocket.Rotation
	self.folder.Parent = Workspace
end

---------------------------------------------------------------- things along the road
function Scene.place(self: Scene, sight: Sights.Sight, ran: number): CFrame
	local at = self.path:at(sight.s + ran)
	local point = at * Vector3.new(sight.x, sight.y, 0)
	if sight.space then
		return CFrame.new(point) * at.Rotation * sight.turn
	end
	return CFrame.lookAlong(point, self.path.side) * sight.turn -- upright under the sky
end

function Scene.addSight(self: Scene, sight: Sights.Sight)
	local place = self:place(sight, 0)
	local model = Models.create(sight.model, place, {
		scale = sight.scale,
		dynamic = true,
		shadow = false,
		color = if sight.model == "SpaceGate" then nil else sight.color,
		parent = if sight.space then self.space else self.folder,
	})
	if sight.model == "SpaceGate" and sight.color then
		-- only the light of a gate has the colour of the zone
		for _, part in model:GetChildren() do
			if part:IsA("PartOperation") and part.Material == Enum.Material.Neon then
				part.UsePartColor = true
				part.Color = sight.color:Lerp(Color3.fromHex("65DFFF"), 0.45)
			end
		end
	end
	local size = ModelInfo[sight.model].size
	table.insert(self.things, { sight = sight, model = model, place = place, size = math.max(size.X, size.Y, size.Z) * sight.scale / 2, born = os.clock() })
end

-- Creates what comes into view and removes what is left behind.
function Scene.stream(self: Scene, s: number)
	while (self.chunk + 1) * FlightCourse.CHUNK < s + AHEAD do
		self.chunk += 1
		for _, data in FlightCourse.chunk(self.info.seed, self.chunk, self.info.options) do
			local look = LOOK[data.kind]
			local place = self.path:at(data.s) * CFrame.new(data.x, data.y, 0)
			local model = Models.create(look[1], place, { scale = look[2], dynamic = true, parent = self.folder, shadow = false })
			table.insert(self.items, { data = data, model = model, place = place })
		end
	end
	for i = #self.items, 1, -1 do
		local item = self.items[i]
		if item.data.s < s - BEHIND then
			item.model:Destroy()
			table.remove(self.items, i)
		end
	end
	for _ = 1, NEW_SIGHTS do
		local sight = self.plan[self.planned]
		if not sight or sight.from > s then
			break
		end
		self.planned += 1
		self:addSight(sight)
	end
	for i = #self.things, 1, -1 do
		local thing = self.things[i]
		if thing.sight.s + thing.size + 40 < s then
			thing.model:Destroy()
			table.remove(self.things, i)
		end
	end
end

-- The sky is left behind: the whole road moves to a place without any world around it.
function Scene.enterSpace(self: Scene)
	self.inSpace = true
	self.path.origin += SHIFT
	for _, item in self.items do
		item.place += SHIFT
	end
	for _, thing in self.things do
		thing.place += SHIFT
		Models.move(thing.model, thing.place)
	end
	self.space.Parent = self.folder
	self.trail:Clear()
end

-- The item flies into the rocket instead of just vanishing.
function Scene.take(self: Scene, item: Item)
	item.taken = os.clock()
	self.spark.Color = ColorSequence.new(SPARK[item.data.kind])
	self.spark:Emit(if item.data.kind == "coin" then 6 else 26)
end

---------------------------------------------------------------- every frame
-- glide: the rocket is still turning from its position on the pad (1 -> 0); eye: where the camera is
function Scene.update(self: Scene, s: number, x: number, y: number, tilt: Vector2, glide: number, eye: Vector3)
	local now = os.clock()
	local frame = self.path:at(s) * CFrame.new(x, y, 0)
	local center = frame.Position
	self.center = center
	-- Nose forward, the windows to the camera: the model stands upright, so it is laid down first.
	local turn = CFrame.Angles(tilt.Y * 0.35, -tilt.X * 0.35, -tilt.X * 0.7) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi, 0)
	if glide > 0 then
		turn *= CFrame.identity:Lerp(self.turn, glide)
	end
	Models.move(self.model, frame * turn * CFrame.new(0, -self.half, 0))

	local parts, frames = {}, {}
	for i = #self.items, 1, -1 do
		local item = self.items[i]
		local root = item.model.PrimaryPart
		if root then
			local data, place = item.data, item.place
			if item.taken and not STAYS[data.kind] then
				local k = (now - item.taken) / 0.16
				if k >= 1 then
					item.model:Destroy()
					table.remove(self.items, i)
					continue
				end
				place = place.Rotation + place.Position:Lerp(center, k)
			end
			local spin = LOOK[data.kind][3] * now + data.s * 0.02
			table.insert(parts, root)
			table.insert(frames, place * CFrame.Angles(if data.kind == "rock" then now * 0.5 + data.id else 0, if spin == data.s * 0.02 then 0 else spin, 0))
		end
	end
	for _, thing in self.things do
		local sight, root = thing.sight, thing.model.PrimaryPart
		if root and (sight.spin ~= 0 or sight.run ~= 0 or sight.depth) and sight.space == self.inSpace then
			local place = thing.place
			if sight.run ~= 0 then
				place = self:place(sight, sight.run * (now - thing.born))
			end
			if sight.depth then
				place = place.Rotation + eye:Lerp(place.Position, sight.depth)
			end
			table.insert(parts, root)
			table.insert(frames, place * CFrame.Angles(0, sight.spin * now, 0))
		end
	end
	-- no lines before the camera looks along the road
	local clear = 1 - 0.5 * math.clamp((s - 130) / 80, 0, 1)
	for i, line in self.lines do
		if line.Transparency ~= clear then
			line.Transparency = clear
		end
		-- Lines run towards the camera and start again far ahead.
		local at = self.lineAt[i]
		table.insert(parts, line)
		table.insert(frames, self.path:at(s + 230 - (at.Z + s * 2.2) % 260) * CFrame.new(at.X, at.Y, 0))
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Scene.destroy(self: Scene)
	self.space:Destroy()
	self.folder:Destroy()
end

return Scene
