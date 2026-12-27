--!strict
-- Equipped pets of every player nearby follow their owner; each species moves in its own way.
-- The server publishes the attribute Pets on the player: a JSON list of pet ids.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Models = require(script.Parent.Parent.Core.Models)
local PetFollow = {}

-- y: height above the ground, move(t, speed) -> extra offset and tilt
type Motion = { y: number, move: (number, number) -> CFrame }
local function hop(height: number, rate: number): Motion
	return {
		y = 0,
		move = function(t, speed)
			local beat = math.abs(math.sin(t * rate)) * height * math.clamp(speed / 12, 0.12, 1)
			return CFrame.new(0, beat, 0) * CFrame.Angles(math.cos(t * rate * 2) * 0.12 * math.min(speed / 12, 1), 0, 0)
		end,
	}
end
local function fly(y: number, rate: number, sway: number): Motion
	return {
		y = y,
		move = function(t, speed)
			return CFrame.new(math.sin(t * rate * 0.5) * sway, math.sin(t * rate) * 0.45, 0) * CFrame.Angles(-math.min(speed / 60, 0.35), 0, math.sin(t * rate * 0.5) * 0.18)
		end,
	}
end
local MOTION: { [string]: Motion } = {
	BabyAlien = hop(1.1, 7),
	SpaceCat = hop(0.7, 10),
	MoonBunny = hop(2.4, 5),
	CometPup = hop(0.9, 11),
	GalaxyFox = hop(1.2, 8),
	AsteroidTurtle = fly(0.4, 1.6, 0.2),
	CrystalAxolotl = fly(1.6, 2.6, 0.7),
	MiniAstronaut = {
		y = 1.8,
		move = function(t)
			return CFrame.new(0, math.sin(t * 1.4) * 0.5, 0) * CFrame.Angles(math.sin(t * 0.9) * 0.25, 0, math.cos(t * 0.7) * 0.3)
		end,
	},
	StarRobot = {
		y = 1.4,
		move = function(t, speed)
			return CFrame.new(0, math.sin(t * 5) * 0.12, 0) * CFrame.Angles(-math.min(speed / 50, 0.4), math.sin(t * 1.3) * 0.3, 0)
		end,
	},
	SolarPhoenix = fly(3.4, 4.5, 1),
	CosmicDragon = fly(3, 2.8, 1.5),
	NebulaMonster = {
		y = 1.2,
		move = function(t)
			return CFrame.new(math.sin(t * 1.1) * 0.6, math.sin(t * 2.2) * 0.5, 0) * CFrame.Angles(0, math.sin(t * 0.8) * 0.5, math.sin(t * 3) * 0.08)
		end,
	},
}
local DEFAULT = hop(1, 8)

-- Places behind the owner.
local SPOTS = { Vector3.new(4.5, 0, 4), Vector3.new(-4.5, 0, 4), Vector3.new(0, 0, 7), Vector3.new(7, 0, 8), Vector3.new(-7, 0, 8) }

type Pet = { id: string, model: Model, position: Vector3, heading: number }
local owners: { [Player]: { Pet } } = {}
local container = Instance.new("Folder")
container.Name = "Pets"

local function clear(owner: Player)
	for _, pet in owners[owner] or {} do
		pet.model:Destroy()
	end
	owners[owner] = nil
end

local function rebuild(owner: Player)
	clear(owner)
	local text = owner:GetAttribute("Pets")
	local ok, list = pcall(function()
		return HttpService:JSONDecode(if type(text) == "string" and text ~= "" then text else "[]")
	end)
	local pets = {}
	for _, id in if ok and type(list) == "table" then list else {} do
		if type(id) == "string" and Models.exists(id) then
			local model = Models.create(id, CFrame.new(0, -500, 0), { dynamic = true, parent = container })
			table.insert(pets, { id = id, model = model, position = Vector3.new(0, -500, 0), heading = 0 })
		end
	end
	owners[owner] = pets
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
	for owner, pets in owners do
		local character = owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local visible = root and root:IsA("BasePart") and not owner:GetAttribute("Flying") and (root.Position - camera.CFrame.Position).Magnitude < 250
		for i, pet in pets do
			if visible and root and root:IsA("BasePart") then
				local _, turn = root.CFrame:ToOrientation()
				local target = root.Position + CFrame.Angles(0, turn, 0):VectorToWorldSpace(SPOTS[i] or SPOTS[1])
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
				local motion = MOTION[pet.id] or DEFAULT
				Models.move(pet.model, CFrame.new(pet.position + Vector3.new(0, motion.y, 0)) * CFrame.Angles(0, pet.heading, 0) * motion.move(now + i * 1.7, speed))
			elseif pet.position.Y > -400 then
				pet.position = Vector3.new(0, -500, 0)
				Models.move(pet.model, CFrame.new(pet.position))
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
		owner:GetAttributeChangedSignal("Pets"):Connect(function()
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
