--!strict
-- Personal bases: Workspace.Map.PersonalBases.Base1..Base8. Spawning, decorations, levels, visitors.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Base = require(Shared.Config.Base)
local MeshIndex = require(Shared.MeshIndex)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local WorldService = require(script.Parent.WorldService)

local BaseService = {}
local owned: { [Player]: Model } = {}
local RESPAWN = 3
local BASE_RADIUS = 66

local bases = Workspace:WaitForChild("Map"):WaitForChild("PersonalBases")

local DecorById: { [string]: Base.Decor } = {}
for _, decor in Base.Decor do
	DecorById[decor.id] = decor
end

-- Bigger levels add buildings of their own around the site.
local LEVEL_PROPS = {
	[2] = { { "FuelTank", 1, -44, 14, 0 }, { "FuelTank", 1, -44, 22, 0 }, { "Lamp", 1, 24, -44, 90 } },
	[3] = { { "Gantry", 0.9, 21, 8, 180 }, { "Dish", 1, 44, 30, 0 }, { "Lamp", 1, -24, -44, 90 } },
	[4] = { { "Obelisk", 0.35, -46, -46, 0 }, { "Obelisk", 0.35, 46, -46, 0 }, { "HoloGlobe", 0.5, 44, 6, 0 } },
}

function BaseService.of(player: Player): Model?
	return owned[player]
end

function BaseService.part(player: Player, name: string): BasePart?
	local base = owned[player]
	local part = base and base:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part else nil
end

-- An invisible marker: clients draw the model (see client/Visuals.luau).
local function marker(parent: Instance, model: string, scale: number, cframe: CFrame)
	local info = MeshIndex.Assets[model]
	if not info then
		return
	end
	local part = Instance.new("Part")
	part.Name = model
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = cframe
	part:SetAttribute("Model", model)
	part:SetAttribute("Scale", scale)
	CollectionService:AddTag(part, "Visual")
	part.Parent = parent
	for _, solid in info.solid or {} do
		local box = Instance.new("Part")
		box.Name = "Hitbox"
		box.Size = Vector3.new(solid[2][1], solid[2][2], solid[2][3]) * scale
		box.CFrame = cframe * CFrame.new(Vector3.new(solid[1][1], solid[1][2], solid[1][3]) * scale)
		box.Transparency = 1
		box.Anchored = true
		box.Parent = part
	end
end

local function rebuild(player: Player)
	local base, data = owned[player], DataService.get(player)
	local center = BaseService.part(player, "Center")
	if not base or not data or not center then
		return
	end
	local old = base:FindFirstChild("Built")
	if old then
		old:Destroy()
	end
	local built = Instance.new("Folder")
	built.Name = "Built"
	for level = 2, data.base.level do
		for _, item in LEVEL_PROPS[level] or {} do
			marker(built, item[1], item[2], center.CFrame * CFrame.new(item[3], 0, item[4]) * CFrame.Angles(0, math.rad(item[5]), 0))
		end
	end
	local slots = base:FindFirstChild("Slots")
	for slot, id in data.base.slots do
		local decor = DecorById[id]
		local part = slots and slots:FindFirstChild(slot)
		if decor and part and part:IsA("BasePart") then
			marker(built, decor.model, decor.scale, part.CFrame)
		end
	end
	built.Parent = base
	base:SetAttribute("Level", data.base.level)
	base:SetAttribute("Visitors", data.base.visitors)
end

local function spawnCharacter(player: Player)
	if not player.Parent then
		return
	end
	local spot = BaseService.part(player, "Spawn")
	if spot and spot:IsA("SpawnLocation") then
		player.RespawnLocation = spot
	end
	local ok, err = pcall(function()
		player:LoadCharacterAsync()
	end)
	if not ok then
		warn(`[Base] {err}`)
	end
	player:SetAttribute("World", "Earth")
end

local function assign(player: Player)
	local list = bases:GetChildren()
	table.sort(list, function(a: any, b: any): boolean
		return a.Name < b.Name
	end)
	for _, base in list do
		if base:IsA("Model") and not base:GetAttribute("Owner") then
			owned[player] = base
			base:SetAttribute("Owner", player.UserId)
			base:SetAttribute("OwnerName", player.DisplayName)
			rebuild(player)
			return
		end
	end
	warn("[Base] no free base for " .. player.Name)
end

local function upgradeBase(player: Player): (boolean, any?)
	local data = DataService.get(player)
	local nextLevel = data and Base.Levels[data.base.level + 1]
	if not data or not nextLevel then
		return false, "maxLevel"
	elseif not EconomyService.spend(player, "coins", nextLevel.price) then
		return false, "noCoins"
	end
	data.base.level += 1
	DataService.mark(player, "base")
	rebuild(player)
	return true
end

local function buyDecor(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local decor = DecorById[id]
	if not data or not decor then
		return false, "badRequest"
	elseif data.base.owned[id] then
		return false, "owned"
	elseif data.base.level < decor.level then
		return false, "needBaseLevel"
	elseif not EconomyService.spend(player, decor.currency, decor.price) then
		return false, if decor.currency == "gems" then "noGems" else "noCoins"
	end
	data.base.owned[id] = true
	DataService.mark(player, "base")
	return true
end

-- id = "" clears the slot.
local function placeDecor(player: Player, slot: string, id: string): (boolean, any?)
	local data = DataService.get(player)
	local index = tonumber(slot)
	if not data or not index or index % 1 ~= 0 or index < 1 or index > Base.Levels[data.base.level].slots then
		return false, "badRequest"
	elseif id ~= "" and not data.base.owned[id] then
		return false, "notOwned"
	end
	data.base.slots[tostring(index)] = if id == "" then nil else id
	DataService.mark(player, "base")
	rebuild(player)
	return true
end

local function visitors(player: Player, allowed: boolean): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "error"
	end
	data.base.visitors = allowed
	DataService.mark(player, "base")
	rebuild(player)
	return true
end

local function visit(player: Player, userId: number): (boolean, any?)
	local owner = Players:GetPlayerByUserId(userId)
	local base = owner and owned[owner]
	if not owner or not base then
		return false, "error"
	elseif owner ~= player and not base:GetAttribute("Visitors") then
		return false, "baseClosed"
	end
	local gate = BaseService.part(owner, "Spawn")
	if gate and WorldService.teleport(player, gate.CFrame) then
		player:SetAttribute("World", "Earth")
		return true
	end
	return false, "error"
end

function BaseService.start()
	DataService.onReady(function(player, data)
		local leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		local best = Instance.new("NumberValue")
		best.Name = "Best, m"
		best.Value = math.floor(data.stats.bestDistance)
		best.Parent = leaderstats
		leaderstats.Parent = player

		assign(player)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Once(function()
					task.wait(RESPAWN)
					spawnCharacter(player)
				end)
			end
			-- Reset in the middle of a flight.
			if player:GetAttribute("Flying") then
				local root = character:WaitForChild("HumanoidRootPart", 10)
				if root and root:IsA("BasePart") and player:GetAttribute("Flying") then
					root.Anchored = true
				end
			end
		end)
		task.spawn(spawnCharacter, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local base = owned[player]
		owned[player] = nil
		if base then
			for _, name in { "Owner", "OwnerName", "Level", "Visitors" } do
				base:SetAttribute(name, nil)
			end
			local built = base:FindFirstChild("Built")
			if built then
				built:Destroy()
			end
		end
	end)
	Router.on("upgradeBase", {}, 0.5, upgradeBase)
	Router.on("buyDecor", { "string" }, 0.3, buyDecor)
	Router.on("placeDecor", { "string", "string" }, 0.1, placeDecor)
	Router.on("visitors", { "boolean" }, 0.3, visitors)
	Router.on("visit", { "number" }, 1, visit)

	-- Closed bases: guests are returned to the spaceport.
	task.spawn(function()
		while true do
			task.wait(0.75)
			for owner, base in table.clone(owned) do
				local center = base:FindFirstChild("Center")
				if base:GetAttribute("Visitors") == false and center and center:IsA("BasePart") then
					for _, guest in Players:GetPlayers() do
						if guest ~= owner and not guest:GetAttribute("Flying") and WorldService.near(guest, center.Position, BASE_RADIUS) then
							WorldService.enter(guest, "Earth")
							Router.push(guest, "notice", "baseClosed")
						end
					end
				end
			end
		end
	end)
end

return BaseService
