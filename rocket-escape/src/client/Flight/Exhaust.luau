--!strict
-- Engine fire, smoke and trails. Colours and the particle style come from the rocket's config.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshIndex = require(ReplicatedStorage.Shared.MeshIndex)
local Rockets = require(ReplicatedStorage.Shared.Config.Rockets)
local Settings = require(script.Parent.Parent.Core.Settings)

local TEXTURES = "rbxasset://textures/particles/"

export type Exhaust = {
	set: (self: Exhaust, power: number) -> (), -- 0..2, 0 stops the flame
	smoke: (self: Exhaust, on: boolean) -> (),
	burst: (self: Exhaust, count: number) -> (),
	speed: (self: Exhaust, scale: number) -> (),
}

-- texture, rate, size at start/end (in nozzle radii), life, speed, spread, light, spin
local STYLES: { [string]: { any } } = {
	Fire = { "fire_main.dds", 60, 2.6, 0.4, 0.35, 34, 6, 1, 90 },
	Ice = { "sparkles_main.dds", 55, 1.6, 0.3, 0.6, 30, 8, 1, 60 },
	Spark = { "sparkles_main.dds", 80, 1.2, 0.2, 0.45, 48, 14, 1, 220 },
	Star = { "sparkles_main.dds", 60, 2, 0.5, 0.75, 26, 12, 1, 140 },
	Smoke = { "smoke_main.dds", 40, 2.2, 4.4, 0.8, 22, 9, 0.35, 60 },
	Cube = { "", 50, 0.7, 0.2, 0.55, 30, 10, 1, 200 },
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

-- root: the invisible root of a rocket model; scale: scale of that model.
function Exhaust.attach(root: BasePart, rocketId: string, scale: number): Exhaust
	local rocket = Rockets.ById[rocketId] or Rockets.List[1]
	local info = MeshIndex.Assets[rocket.id]
	local style = STYLES[rocket.trail[3]] or STYLES.Fire
	local inner, outer = rocket.trail[1] :: Color3, rocket.trail[2] :: Color3
	local flames: { ParticleEmitter }, cores: { ParticleEmitter }, clouds: { ParticleEmitter } = {}, {}, {}
	local nozzles = info.nozzles
	local budget = 1 / math.sqrt(#nozzles)
	for index, nozzle in nozzles do
		local radius = math.max(nozzle[4] * scale, 0.35)
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(nozzle[1], nozzle[2], nozzle[3]) * scale
		at.Parent = root

		local flame = emitter(at)
		flame.Texture = if style[1] ~= "" then TEXTURES .. style[1] else ""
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

		local core = emitter(at)
		core.Texture = TEXTURES .. "fire_main.dds"
		core.Color = ColorSequence.new(Color3.new(1, 1, 1), inner)
		core.Size = range(radius * 1.7, radius * 0.3)
		core.Transparency = range(0, 1)
		core.Lifetime = NumberRange.new(0.12, 0.2)
		core.Speed = NumberRange.new(24, 34)
		core.SpreadAngle = Vector2.new(3, 3)
		core.LightEmission = 1
		core.LightInfluence = 0
		core.Rate = 45 * budget
		core.LockedToPart = true
		table.insert(cores, core)

		if index <= 2 then
			local cloud = emitter(at)
			cloud.Texture = TEXTURES .. "smoke_main.dds"
			cloud.Color = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("C9D3E8"))
			cloud.Size = range(radius * 2.5, 11 * scale)
			cloud.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
			cloud.Lifetime = NumberRange.new(1.4, 2.4)
			cloud.Speed = NumberRange.new(10, 26)
			cloud.SpreadAngle = Vector2.new(75, 75)
			cloud.Drag = 1.6
			cloud.LightEmission = 0.15
			cloud.Rate = 34
			table.insert(clouds, cloud)
		end
	end
	local light = Instance.new("PointLight")
	light.Color = outer
	light.Range = 26
	light.Brightness = 0
	light.Shadows = false
	light.Parent = root

	local self = {} :: any
	function self.set(_, power: number)
		local on = power > 0.01
		local amount = if Settings.low() then 0.5 else 1
		for _, flame in flames do
			flame.Enabled = on
			flame.Rate = style[2] * budget * amount * math.clamp(power, 0.4, 2)
		end
		for _, core in cores do
			core.Enabled = on
			core.Speed = NumberRange.new(24 * power, 34 * power + 1)
		end
		light.Brightness = if on then 2 + power * 2 else 0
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
	-- In flight the camera moves with the rocket, so the trail must run backwards faster.
	function self.speed(_, factor: number)
		for _, flame in flames do
			flame.Speed = NumberRange.new(style[6] * 0.8 * factor, style[6] * factor)
		end
	end
	return self
end

return Exhaust
