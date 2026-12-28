--!strict
-- The companion of every player nearby walks behind its owner; each species moves in its own way.
-- The server publishes the attribute Companion on the player: "LunarKnight" or "LunarKnight/Fire".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Pets = require(ReplicatedStorage.Shared.Config.Pets)
local Enchants = require(ReplicatedStorage.Shared.Config.Enchants)
local Core = script.Parent.Parent.Core
local Enchanted = require(Core.Enchanted)
local Models = require(Core.Models)
local PetFollow = {}

-- y: height above the ground, move(t, speed) -> extra offset and tilt
export type Motion = { y: number, move: (number, number) -> CFrame }
-- Heavy ones: they rock from foot to foot.
local function stomp(height: number, rate: number): Motion
	return {
		y = 0,
		move = function(t, speed)
			local power = math.clamp(speed / 12, 0.15, 1)
			local step = math.sin(t * rate)
			return CFrame.new(0, math.abs(step) * height * power, 0) * CFrame.Angles(0, step * 0.12 * power, step * 0.09 * power)
		end,
	}
end
-- On four or more legs.
local function run(height: number, rate: number): Motion
	return {
		y = 0,
		move = function(t, speed)
			local power = math.clamp(speed / 12, 0.12, 1)
			return CFrame.new(0, math.abs(math.sin(t * rate)) * height * power, 0) * CFrame.Angles(math.cos(t * rate * 2) * 0.09 * power, 0, 0)
		end,
	}
end
local function fly(y: number, rate: number, sway: number): Motion
	return {
		y = y,
		move = function(t, speed)
			return CFrame.new(math.sin(t * rate * 0.5) * sway, math.sin(t * rate) * 0.4, 0) * CFrame.Angles(-math.min(speed / 60, 0.3), 0, math.sin(t * rate * 0.5) * 0.1)
		end,
	}
end
local MOTION: { [string]: Motion } = {
	StoneGolem = stomp(0.5, 4),
	Thornback = run(0.5, 7),
	Treant = stomp(0.4, 3),
	Stormhorn = run(0.8, 7),
	SkyGriffin = fly(1.2, 3, 0.4),
	EmeraldDragon = fly(1.4, 2.4, 0.5),
	MoonBeetle = run(0.2, 14),
	LunarKnight = stomp(0.5, 5),
	MoonFang = run(1, 8),
	EclipseReaper = fly(0.9, 1.8, 0.5),
	MoonColossus = stomp(0.5, 3),
	StarLeviathan = fly(1.4, 1.6, 0.6),
	MagmaScorpion = run(0.25, 12),
	WarMech = stomp(0.6, 4),
	LavaGolem = stomp(0.5, 3.6),
	Cerberus = run(0.9, 7),
	Ifrit = fly(1, 2, 0.5),
	SolarPhoenix = fly(2.2, 3.6, 0.6),
	CrystalMantis = run(0.3, 11),
	PrismSpirit = fly(1, 1.6, 0.4),
	CrystalRhino = run(0.6, 6),
	AmethystKnight = stomp(0.5, 4.4),
	CrystalHydra = stomp(0.4, 3),
	CrystalDragon = fly(1.4, 2.4, 0.5),
	IceFang = run(0.9, 8),
	IceGolem = stomp(0.5, 3.8),
	YetiChief = stomp(0.7, 4),
	WarMammoth = run(0.4, 4.5),
	FrostKing = stomp(0.4, 3.4),
	FrostDragon = fly(1.4, 2.4, 0.5),
	GoldCobra = {
		y = 0,
		move = function(t, speed)
			return CFrame.new(math.sin(t * 3) * 0.3 * math.min(speed / 8, 1), 0, 0) * CFrame.Angles(0, math.sin(t * 1.6) * 0.16, 0)
		end,
	},
	AnubisGuard = stomp(0.4, 4.4),
	SunLion = run(1, 7),
	GoldMinotaur = stomp(0.6, 4.2),
	PharaohTitan = stomp(0.4, 3),
	GalaxyDragon = fly(1.8, 2.2, 0.6),
	SlimeOverlord = stomp(1.1, 3.4),
	GummyGiant = stomp(0.7, 3.4),
	Kraken = fly(0.8, 1.8, 0.4),
	MagmaDemon = stomp(0.5, 3.2),
	FeatherSerpent = fly(1.4, 2, 0.6),
	TitanMech = stomp(0.6, 3.4),
	StormTitan = stomp(0.5, 3),
	SkullKing = stomp(0.4, 3.2),
	Seraph = fly(1.6, 1.8, 0.6),
	RubySphinx = run(0.4, 4.5),
	NeonSamurai = stomp(0.6, 5),
	DragonEmperor = fly(1.4, 2, 0.5),
	ChronoTitan = stomp(0.4, 3),
	VoidGod = fly(1.2, 1.4, 0.5),
	BlossomOni = stomp(0.6, 3.6),
	CaptainBones = stomp(0.6, 4.6),
	SporeKing = stomp(0.6, 2.8),
	NutcrackerTitan = stomp(0.7, 4.4),
	LanternWraith = fly(1, 1.6, 0.5),
	GorgonQueen = fly(0.2, 1.6, 0.1),
	MadJester = stomp(1.6, 4),
	AuroraElk = run(1, 6),
	StarEater = fly(1.6, 1.6, 0.8),
	Genesis = fly(1.8, 1.5, 0.6),
}
local DEFAULT = run(0.8, 7)

function PetFollow.motion(id: string): Motion
	local pet = Pets.ById[id]
	return MOTION[if pet then pet.like else id] or DEFAULT
end

local SPOT = Vector3.new(5.5, 0, 4.5) -- behind the owner, on the right
local TALL, WIDE = 5, 6 -- a companion is made smaller until it fits into this

type Pet = { id: string, model: Model, look: Enchanted.Look?, position: Vector3, heading: number }
local pets: { [Player]: Pet } = {}
local container = Instance.new("Folder")
container.Name = "Companions"

local function clear(owner: Player)
	local pet = pets[owner]
	if pet then
		if pet.look then
			pet.look.destroy()
		end
		pet.model:Destroy()
		pets[owner] = nil
	end
end

local function rebuild(owner: Player)
	clear(owner)
	local value = owner:GetAttribute("Companion")
	if type(value) ~= "string" then
		return
	end
	local id, enchant = Enchants.split(value)
	local pet = Pets.ById[id]
	local info = pet and Models.info(pet.model)
	if pet and info then
		local scale = math.min(1, TALL / info.size.Y, WIDE / math.max(info.size.X, info.size.Z))
		local model = Models.create(pet.model, CFrame.new(0, -500, 0), { dynamic = true, scale = scale, parent = container })
		pets[owner] = {
			id = pet.model,
			model = model,
			look = if enchant then Enchanted.dress(enchant, model, info.size * scale, 3, container) else nil,
			position = Vector3.new(0, -500, 0),
			heading = 0,
		}
	end
end

local params = RaycastParams.new()
local function ground(position: Vector3, below: number): number
	local hit = Workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
	return if hit then hit.Position.Y else below
end

local function update(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	for owner, pet in pets do
		local character = owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and not owner:GetAttribute("Flying") and (root.Position - camera.CFrame.Position).Magnitude < 250 then
			local _, turn = root.CFrame:ToOrientation()
			local target = root.Position + CFrame.Angles(0, turn, 0):VectorToWorldSpace(SPOT)
			target = Vector3.new(target.X, ground(target, root.Position.Y - 3), target.Z)
			if (target - pet.position).Magnitude > 60 then
				pet.position = target
			end
			local before = pet.position
			pet.position = before:Lerp(target, 1 - math.exp(-6 * dt))
			local delta = pet.position - before
			local speed = Vector3.new(delta.X, 0, delta.Z).Magnitude / math.max(dt, 1e-3)
			local goal = if speed > 2 then math.atan2(-delta.X, -delta.Z) else turn
			local difference = (goal - pet.heading + math.pi) % (2 * math.pi) - math.pi
			pet.heading += difference * (1 - math.exp(-9 * dt))
			local motion = PetFollow.motion(pet.id)
			Models.move(pet.model, CFrame.new(pet.position + Vector3.new(0, motion.y, 0)) * CFrame.Angles(0, pet.heading, 0) * motion.move(now, speed))
			if pet.look then
				pet.look.move(CFrame.new(pet.position), now)
			end
		elseif pet.position.Y > -400 then
			pet.position = Vector3.new(0, -500, 0)
			Models.move(pet.model, CFrame.new(pet.position))
			if pet.look then
				pet.look.move(CFrame.new(pet.position), now)
			end
		end
	end
end

function PetFollow.start()
	container.Parent = Workspace
	local map = Workspace:FindFirstChild("Map")
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = if map then { map } else {}
	local function add(owner: Player)
		owner:GetAttributeChangedSignal("Companion"):Connect(function()
			rebuild(owner)
		end)
		rebuild(owner)
	end
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(clear)
	for _, owner in Players:GetPlayers() do
		add(owner)
	end
	RunService.PreRender:Connect(update)
end

return PetFollow
