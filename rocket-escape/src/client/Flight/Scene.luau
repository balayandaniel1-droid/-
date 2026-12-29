--!strict
-- The way up, seen only by this client: the rocket and everything it passes (Sights).
-- s: studs above the start; x: to the right of the first camera, z: away from it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local FlightModel = require(Shared.FlightModel)
local ModelInfo = require(Shared.ModelInfo)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local Exhaust = require(script.Parent.Exhaust)
local Sights = require(script.Parent.Sights)

local Scene = {}
Scene.__index = Scene

local BEHIND = 90 -- things below the rocket that are still there
local NEW_THINGS = 3 -- in one frame
local SHIFT = Vector3.new(0, 20000, 0) -- the upper sky and space lie high above all the worlds
local DEPTH = 0.3 -- planets are models near the camera that look three times farther and bigger
local EGG = 1.9 -- scale of an egg in its ring
local UP = Vector3.yAxis

type Thing = { sight: Sights.Sight, model: Model, egg: Model?, place: CFrame, size: number, born: number, taken: number? }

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
function Scene.new(info: any, curve: FlightModel.Curve)
	local low = Settings.low()
	local folder = Instance.new("Folder")
	folder.Name = "FlightScene"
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

	local rng = Random.new(info.plan.seed)
	local lines: { BasePart }, lineAt: { Vector3 } = {}, {}
	for i = 1, if low then 10 else 26 do
		local line = Instance.new("Part")
		line.Size = Vector3.new(0.1, rng:NextNumber(8, 18), 0.1)
		line.Material = Enum.Material.Neon
		line.Color = Color3.fromHex("F2FBFF")
		line.Transparency = 1
		line.Anchored = true
		line.CanCollide, line.CanTouch, line.CanQuery, line.CastShadow = false, false, false, false
		line.Parent = folder
		local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(13, 46)
		lines[i] = line
		lineAt[i] = Vector3.new(math.cos(angle) * distance, rng:NextNumber(0, 240), math.sin(angle) * distance)
	end

	return setmetatable({
		folder = folder,
		plan = Sights.list(curve, info.plan.seed, low),
		planned = 1,
		high = false, -- above the clouds
		origin = Vector3.zero, -- the middle of the rocket at the start
		right = Vector3.xAxis,
		back = Vector3.zAxis, -- away from the first camera
		upright = CFrame.identity, -- the windows look at the first camera
		turn = CFrame.identity, -- how the rocket stood when the flight began
		center = Vector3.zero,
		model = model,
		root = root,
		exhaust = exhaust,
		spark = spark,
		trail = trail(root, 0.6 * scale, ColorSequence.new(exhaust.inner, exhaust.outer)),
		half = size.Y * scale / 2,
		things = {} :: { Thing },
		lines = lines,
		lineAt = lineAt,
	}, Scene)
end
export type Scene = typeof(Scene.new({} :: any, {} :: any))

-- The middle of the rocket is at the start of the way from now on. front: the side of the camera;
-- rocket: how it stands on the pad stage.
function Scene.begin(self: Scene, origin: Vector3, front: Vector3, rocket: CFrame)
	self.origin = origin
	self.back = -front
	self.right = self.back:Cross(UP)
	self.upright = CFrame.lookAlong(Vector3.zero, front)
	self.turn = self.upright:Inverse() * rocket.Rotation
	self.folder.Parent = Workspace
end

function Scene.point(self: Scene, s: number, x: number, z: number): Vector3
	return self.origin + self.right * x + self.back * z + UP * s
end

---------------------------------------------------------------- things beside the way
local function add(self: Scene, sight: Sights.Sight)
	local place = CFrame.new(self:point(sight.s, sight.x, sight.z)) * self.upright * sight.turn
	local model = Models.create(sight.model, place, {
		scale = sight.scale,
		dynamic = true,
		shadow = false,
		color = if sight.kind == "ring" then nil else sight.color,
		parent = self.folder,
		ready = function(ring)
			if sight.kind == "ring" and sight.color then -- only the light of a gate has the colour of the world
				for _, part in ring:GetChildren() do
					if part:IsA("PartOperation") and part.Material == Enum.Material.Neon then
						part.UsePartColor = true
						part.Color = sight.color
					end
				end
			end
		end,
	})
	local egg: Model? = nil
	if sight.kind == "ring" and sight.egg then
		egg = Models.create(sight.egg.model, place, { scale = EGG, dynamic = true, shadow = false, parent = self.folder })
	end
	local size = ModelInfo[sight.model].size
	table.insert(
		self.things,
		{
			sight = sight,
			model = model,
			egg = egg,
			place = place,
			size = math.max(size.X, size.Y, size.Z) * sight.scale / 2,
			born = os.clock(),
		} :: Thing
	)
end

local function remove(thing: Thing)
	thing.model:Destroy()
	if thing.egg then
		thing.egg:Destroy()
	end
end

-- Creates what comes into view and removes what is left behind.
function Scene.stream(self: Scene, point: FlightModel.Point)
	for _ = 1, NEW_THINGS do
		local sight = self.plan.list[self.planned]
		if not sight or sight.from > point.s then
			break
		end
		self.planned += 1
		add(self, sight)
	end
	for i = #self.things, 1, -1 do
		local thing = self.things[i]
		local level = thing.sight.level
		if if level then level + 2 < point.levels else thing.sight.s + thing.size + BEHIND < point.s then
			remove(thing)
			table.remove(self.things, i)
		end
	end
end

-- The Earth is left behind: the whole way moves to a place without any world around it.
function Scene.rise(self: Scene)
	self.high = true
	self.origin += SHIFT
	for _, thing in self.things do
		thing.place += SHIFT
		Models.move(thing.model, thing.place)
	end
	self.trail:Clear()
end

-- Rings that the rocket has just passed: their eggs fly into it.
function Scene.pass(self: Scene, s: number): { Sights.Sight }
	local passed = {}
	for _, thing in self.things do
		local sight = thing.sight
		if sight.kind == "ring" and sight.reached and not thing.taken and s + self.half * 0.6 >= sight.s then
			thing.taken = os.clock()
			self.spark.Color = ColorSequence.new(sight.color or Color3.fromHex("FFE27A"))
			self.spark:Emit(if sight.color then 40 else 24)
			table.insert(passed, sight)
		end
	end
	return passed
end

---------------------------------------------------------------- every frame
-- t: seconds of the flight; eye: where the camera is
function Scene.update(self: Scene, point: FlightModel.Point, t: number, eye: Vector3)
	local now, s = os.clock(), point.s
	-- The rocket sways a little and shows itself from all sides.
	local calm = math.min(t / 2, 1)
	local center = self:point(s, math.sin(t * 0.9) * 0.9 * calm, math.sin(t * 0.7) * 0.6 * calm)
	self.center = center
	local turn = CFrame.Angles(math.sin(t * 1.3) * 0.04 * calm, 0, math.cos(t * 1.1) * 0.05 * calm) * CFrame.Angles(0, 0.4 * t * calm, 0)
	if t < 1 then
		local k = 1 - t
		turn *= CFrame.identity:Lerp(self.turn, k * k * (3 - 2 * k))
	end
	Models.move(self.model, CFrame.new(center) * self.upright * turn * CFrame.new(0, -self.half, 0))

	local parts, frames = {}, {}
	for _, thing in self.things do
		local sight, root = thing.sight, thing.model.PrimaryPart
		if not root then
			continue
		end
		if sight.level then
			-- as far aside and above as it seems, but near the camera and small
			local seems = center + self.right * sight.x + self.back * sight.z + UP * ((sight.level - point.levels) * Sights.STEP)
			table.insert(parts, root)
			table.insert(frames, CFrame.new(eye:Lerp(seems, DEPTH)) * self.upright * sight.turn * CFrame.Angles(0, sight.spin * now, 0))
		elseif sight.kind == "ring" then
			table.insert(parts, root)
			table.insert(frames, thing.place * CFrame.Angles(0, 0, sight.spin * now))
			local egg = thing.egg
			local core = egg and egg.PrimaryPart
			if egg and core then
				local at = thing.place.Position - UP * (1.5 * EGG)
				local k = if thing.taken then (now - thing.taken) / 0.14 else 0
				if k >= 1 then
					egg:Destroy()
					thing.egg = nil
				else
					table.insert(parts, core)
					table.insert(frames, CFrame.new(at:Lerp(center, k)) * self.upright * CFrame.Angles(0, now * 1.6, 0))
				end
			end
		elseif sight.spin ~= 0 or sight.run ~= 0 then
			table.insert(parts, root)
			table.insert(frames, (thing.place + self.right * (sight.run * (now - thing.born))) * CFrame.Angles(0, sight.spin * now, 0))
		end
	end
	-- Lines run down past the rocket and begin again far above; a boost makes them bright.
	local clear = 1 - math.clamp((t - 0.6) / 1.2, 0, 1) * math.clamp(point.speed / 190, 0, 1) * (0.32 + 0.4 * point.boost)
	clear = math.floor(clear * 20) / 20
	for i, line in self.lines do
		if line.Transparency ~= clear then
			line.Transparency = clear
		end
		local at = self.lineAt[i]
		table.insert(parts, line)
		table.insert(frames, CFrame.new(self:point(s + 150 - (at.Y + s * 1.8) % 240, at.X, at.Z)))
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Scene.destroy(self: Scene)
	self.folder:Destroy()
end

return Scene
