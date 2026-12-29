--!strict
-- Engine fire, smoke and light. Colours and the particle style come from the rocket's config.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelInfo = require(ReplicatedStorage.Shared.ModelInfo)
local Rockets = require(ReplicatedStorage.Shared.Config.Rockets)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)

local TEXTURES = "rbxasset://textures/particles/"

export type Exhaust = {
	inner: Color3,
	outer: Color3,
	set: (self: Exhaust, power: number) -> (), -- 0..2, 0 stops the flame; call it every frame
	smoke: (self: Exhaust, on: boolean) -> (),
	burst: (self: Exhaust, count: number) -> (),
	hold: (self: Exhaust) -> (),
}

-- texture, rate, size at start/end (in nozzle radii), life, speed, spread, light, spin
local STYLES: { [string]: { any } } = {
	Fire = { "fire_main.dds", 26, 1.7, 0.4, 0.5, 34, 14, 0.5, 90 },
	Ice = { "sparkles_main.dds", 44, 1.5, 0.3, 0.7, 36, 14, 0.8, 60 },
	Spark = { "sparkles_main.dds", 70, 1.4, 0.2, 0.55, 54, 20, 0.8, 220 },
	Star = { "sparkles_main.dds", 50, 1.9, 0.5, 0.8, 32, 18, 0.8, 140 },
	Smoke = { "smoke_main.dds", 20, 1.4, 3.6, 0.7, 24, 14, 0.2, 60 },
	Cube = { "sparkles_main.dds", 50, 1.3, 0.6, 0.6, 36, 16, 0.8, 300 },
}

local Exhaust = {}

local function range(a: number, b: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function emitter(parent: Instance): ParticleEmitter
	local item = Instance.new("ParticleEmitter")
	item.Enabled = false
	item.EmissionDirection = Enum.NormalId.Bottom
	item.Rotation = NumberRange.new(0, 360)
	item.Parent = parent
	return item
end

-- A solid flame hanging from a nozzle; the models are 2 studs wide and 10 long.
type Tongue = { part: BasePart, weld: Weld, wide: Vector3, nozzle: Vector3, radius: number, long: number }
local function tongue(root: BasePart, name: string, color: Color3, nozzle: Vector3, radius: number, long: number): Tongue?
	local part = Models.piece(name, color, root.Parent)
	if not part then
		return nil
	end
	local wide = part.Size
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = root, part
	weld.Parent = part
	part.Massless = true
	part.Anchored = false
	part.Transparency = 1
	return { part = part, weld = weld, wide = wide, nozzle = nozzle, radius = radius, long = long }
end

-- root: the invisible root of a rocket model; scale: scale of that model.
function Exhaust.attach(root: BasePart, rocketId: string, scale: number): Exhaust
	local rocket = Rockets.ById[rocketId] or Rockets.List[1]
	local style = STYLES[rocket.trail[3]] or STYLES.Fire
	local inner, outer = rocket.trail[1] :: Color3, rocket.trail[2] :: Color3
	local flames: { ParticleEmitter }, clouds: { ParticleEmitter }, tongues: { Tongue } = {}, {}, {}
	local nozzles = ModelInfo[rocket.id].nozzles or { { 0, 0, 0, 1 } }
	local budget = 1 / math.sqrt(#nozzles)
	for index, nozzle in nozzles do
		local radius = math.max(nozzle[4] * scale, 0.35)
		local point = Vector3.new(nozzle[1], nozzle[2], nozzle[3]) * scale
		local at = Instance.new("Attachment")
		at.Position = point - Vector3.new(0, radius * 3, 0) -- sparks fly around the end of the flame
		at.Parent = root

		for _, entry in { { "FlameTongues", outer, 1.25, 7.5 }, { "Flame", inner:Lerp(Color3.new(1, 1, 1), 0.35), 0.82, 5 } } :: { { any } } do
			local item = tongue(root, entry[1], entry[2], point, radius * entry[3], radius * entry[4])
			if item then
				table.insert(tongues, item)
			end
		end

		local flame = emitter(at)
		flame.Texture = TEXTURES .. style[1]
		flame.Color = ColorSequence.new(inner, outer)
		flame.Size = range(radius * style[3], radius * style[4])
		flame.Transparency = range(0.05, 1)
		flame.Lifetime = NumberRange.new(style[5] * 0.7, style[5])
		flame.Speed = NumberRange.new(style[6] * 0.8, style[6])
		flame.SpreadAngle = Vector2.new(style[7], style[7])
		flame.LightEmission = style[8]
		flame.LightInfluence = 0
		flame.RotSpeed = NumberRange.new(-style[9], style[9])
		flame.Rate = style[2] * budget
		flame.LockedToPart = false
		table.insert(flames, flame)

		if index <= 2 then
			local cloud = emitter(at)
			cloud.Texture = TEXTURES .. "smoke_main.dds"
			cloud.Color = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("DCE4F4"))
			cloud.Size = range(radius * 2.5, 13 * scale)
			cloud.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.6, 0.65), NumberSequenceKeypoint.new(1, 1) })
			cloud.Lifetime = NumberRange.new(1.4, 2.4)
			cloud.Speed = NumberRange.new(12, 30)
			cloud.SpreadAngle = Vector2.new(75, 75)
			cloud.Drag = 1.6
			cloud.LightEmission = 0.2
			cloud.Rate = 24
			table.insert(clouds, cloud)
		end
	end
	local light = Instance.new("PointLight")
	light.Color = outer
	light.Range = 34
	light.Brightness = 0
	light.Shadows = false
	light.Parent = root

	local self = { inner = inner, outer = outer } :: any
	local shown = false
	function self.set(_, power: number)
		local on = power > 0.01
		local amount = if Settings.low() then 0.5 else 1
		for _, flame in flames do
			flame.Enabled = on
			flame.Rate = style[2] * budget * amount * math.clamp(power, 0.4, 2)
		end
		if on ~= shown then
			shown = on
			for i, item in tongues do
				item.part.Transparency = if not on then 1 elseif i % 2 == 1 then 0.4 else 0
			end
		end
		if on then
			-- The flames flicker: longer, shorter, longer.
			local t = os.clock() * 38
			for i, item in tongues do
				local long = item.long * (0.45 + 0.55 * power) * (1 + 0.13 * math.sin(t + i * 2.1) + 0.09 * math.sin(t * 1.7 + i))
				local wide = item.radius * (0.8 + 0.2 * math.min(power, 1.5)) * (1 + 0.05 * math.sin(t * 1.3 + i))
				item.part.Size = Vector3.new(item.wide.X * wide, long, item.wide.Z * wide)
				item.weld.C0 = CFrame.new(item.nozzle - Vector3.new(0, long / 2, 0)) * CFrame.Angles(0, t * 0.05, 0)
			end
		end
		light.Brightness = if on then 2 + power * 3 else 0
	end
	function self.smoke(_, on: boolean)
		for _, cloud in clouds do
			cloud.Enabled = on and Settings.effects()
		end
	end
	function self.burst(_, count: number)
		if Settings.effects() then
			for _, cloud in clouds do
				cloud:Emit(count)
			end
		end
	end
	-- In flight the sparks keep their place behind the rocket: loose ones would fly into the camera.
	function self.hold()
		for _, flame in flames do
			flame.LockedToPart = true
			flame.Speed = NumberRange.new(style[6] * 0.6, style[6] * 0.75)
			flame.Lifetime = NumberRange.new(style[5] * 0.4, style[5] * 0.6)
		end
	end
	return self
end

return Exhaust
