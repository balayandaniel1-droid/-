--!strict
-- How an enchanted pet looks: its glowing parts take the colour of the enchantment, an aura turns around it,
-- sparks and light come out of it. The rules of the enchantments are in Shared/Config/Enchants.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Enchants = require(ReplicatedStorage.Shared.Config.Enchants)
local Models = require(script.Parent.Models)
local Settings = require(script.Parent.Settings)

local Enchanted = {}

local RADIUS = 4.7 -- of the drawn auras
local TURN = 0.7 -- the aura turns by so many radians per second
local PULSE = 0.1 -- seconds between two steps of a changing colour

-- texture, sparks per second, size, life in seconds, speed, acceleration upwards, glow
type Sparks = { texture: string, rate: number, size: number, life: number, speed: number, lift: number, glow: number, colors: { string } }
local SPARKS: { [string]: Sparks } = {
	Wind = { texture = "smoke", rate = 7, size = 1.5, life = 1.6, speed = 3, lift = 5, glow = 0.7, colors = { "E8FFF6", "6BF0BE" } },
	Frost = { texture = "sparkles", rate = 12, size = 0.7, life = 2, speed = 0.6, lift = -2.5, glow = 1, colors = { "FFFFFF", "8FE9FF" } },
	Fire = { texture = "fire", rate = 14, size = 1.7, life = 0.9, speed = 3, lift = 6, glow = 1, colors = { "FFD23D", "FF5A1F" } },
	Storm = { texture = "sparkles", rate = 18, size = 0.9, life = 0.4, speed = 10, lift = 0, glow = 1, colors = { "FFFFFF", "FFE52E" } },
	Shadow = { texture = "smoke", rate = 10, size = 2, life = 1.6, speed = 1.5, lift = 3, glow = 0.1, colors = { "7A2FD0", "1C1236" } },
	Light = { texture = "sparkles", rate = 12, size = 1, life = 1.6, speed = 1, lift = 3, glow = 1, colors = { "FFFFFF", "FFE98F" } },
	Rainbow = { texture = "sparkles", rate = 16, size = 1, life = 1.8, speed = 2, lift = 2, glow = 1, colors = { "FF4D5E", "FF9A2B", "FFE23D", "4DE06A", "3DB8FF", "B061FF" } },
	Cosmos = { texture = "sparkles", rate = 18, size = 1.1, life = 2, speed = 1.2, lift = 1, glow = 1, colors = { "FFFFFF", "FF6BE8", "7DF3FF" } },
}

-- The colour of an enchantment at a moment; Rainbow and Cosmos never stand still.
function Enchanted.color(id: string, t: number): Color3
	local enchant = Enchants.ById[id]
	if not enchant then
		return Color3.new(1, 1, 1)
	elseif id == "Rainbow" then
		return Color3.fromHSV((t * 0.22) % 1, 0.65, 1)
	elseif enchant.second then
		return enchant.color:Lerp(enchant.second, 0.5 + 0.5 * math.sin(t * 1.8))
	end
	return enchant.color
end

function Enchanted.changes(id: string): boolean
	local enchant = Enchants.ById[id]
	return enchant ~= nil and (id == "Rainbow" or enchant.second ~= nil)
end

-- The glowing parts of a pet: eyes, runes, cores.
function Enchanted.glowing(model: Model): { PartOperation }
	local list = {}
	for _, part in model:GetChildren() do
		if part:IsA("PartOperation") and part.Material == Enum.Material.Neon then
			table.insert(list, part)
		end
	end
	return list
end

function Enchanted.paint(parts: { PartOperation }, color: Color3)
	for _, part in parts do
		part.UsePartColor = true
		part.Color = color
	end
end

-- How large the aura of a pet of this size is; room: the largest radius that fits.
function Enchanted.scale(size: Vector3, room: number): number
	return math.min(math.max(size.X, size.Z) * 0.5 + 0.7, room) / RADIUS
end

local function sparks(field: BasePart, style: Sparks): ParticleEmitter
	local keys = {}
	for i, color in style.colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#style.colors - 1), Color3.fromHex(color)))
	end
	local item = Instance.new("ParticleEmitter")
	item.Texture = `rbxasset://textures/particles/{style.texture}_main.dds`
	item.Color = ColorSequence.new(keys)
	item.Rate = style.rate
	item.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, style.size * 0.4), NumberSequenceKeypoint.new(0.3, style.size), NumberSequenceKeypoint.new(1, 0) })
	item.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, if style.texture == "smoke" then 0.55 else 0.1), NumberSequenceKeypoint.new(1, 1) })
	item.Lifetime = NumberRange.new(style.life * 0.7, style.life)
	item.Speed = NumberRange.new(style.speed * 0.5, style.speed)
	item.Acceleration = Vector3.new(0, style.lift, 0)
	item.SpreadAngle = Vector2.new(35, 35)
	item.Rotation = NumberRange.new(0, 360)
	item.RotSpeed = NumberRange.new(-60, 60)
	item.LightEmission = style.glow
	item.LightInfluence = 0
	item.Parent = field
	return item
end

export type Look = {
	move: (feet: CFrame, t: number) -> (), -- feet: the ground under the pet
	destroy: () -> (),
}

-- Dresses a pet that stands or walks in the world. size: of the pet as it is drawn; room: the largest radius of the aura.
function Enchanted.dress(id: string, pet: Model, size: Vector3, room: number, parent: Instance): Look
	local parts: { PartOperation } = {} -- found as soon as the model of the pet is here
	local aura = Models.create("Aura" .. id, CFrame.new(0, -500, 0), { dynamic = true, scale = Enchanted.scale(size, room), shadow = false, parent = parent })
	local field = Instance.new("Part")
	field.Name = "EnchantField"
	field.Size = Vector3.new(size.X * 0.8, size.Y * 0.85, size.Z * 0.8)
	field.Transparency = 1
	field.Anchored = true
	field.CanCollide = false
	field.CanTouch = false
	field.CanQuery = false
	field.CastShadow = false
	field.CFrame = CFrame.new(0, -500, 0)
	field.Parent = parent
	local emitter = sparks(field, SPARKS[id])
	local light = Instance.new("PointLight")
	light.Color = Enchanted.color(id, 0)
	light.Brightness = 1.4
	light.Range = 9 + size.Y * 0.8
	light.Shadows = false
	light.Parent = field
	local changing, painted = Enchanted.changes(id), 0
	return {
		move = function(feet, t)
			Models.move(aura, feet * CFrame.Angles(0, t * TURN, 0))
			field.CFrame = feet * CFrame.new(0, size.Y * 0.45, 0)
			if t - painted > PULSE or t < painted then
				painted = t
				local rich = Settings.effects() and not Settings.low()
				emitter.Enabled, light.Enabled = rich, rich
				local new = #parts == 0
				if new then
					parts = Enchanted.glowing(pet)
				end
				if changing or new then
					local color = Enchanted.color(id, t)
					Enchanted.paint(parts, color)
					light.Color = color
				end
			end
		end,
		destroy = function()
			aura:Destroy()
			field:Destroy()
		end,
	}
end

return Enchanted
