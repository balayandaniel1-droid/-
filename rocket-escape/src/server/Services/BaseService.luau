--!strict
-- Personal bases: Workspace.Map.PersonalBases.Base1..Base8. Spawning, stands for pets, decorations, levels, visitors.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local Base = require(Shared.Config.Base)
local Stats = require(Shared.Stats)
local ModelLibrary = require(Shared.ModelLibrary)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local WorldService = require(script.Parent.WorldService)

local BaseService = {}
local owned: { [Player]: Model } = {}
local RESPAWN = 3
local BASE_RADIUS = 66
local COIN_PAD = CFrame.new(0, 0, -5.4) -- in front of a stand

local bases = Workspace:WaitForChild("Map"):WaitForChild("PersonalBases")

local DecorById: { [string]: Base.Decor } = {}
for _, decor in Base.Decor do
	DecorById[decor.id] = decor
end

-- Bigger levels add buildings of their own around the site: model, scale, x, y, z, turn.
local LEVEL_PROPS: { [number]: { { any } } } = {
	[2] = { { "Dish", 1.3, -54, 0, -36, 20 }, { "SolarPanel", 1.1, 56, 0, 30, 60 }, { "SolarPanel", 1.1, 56, 0, 43, 60 } },
	[3] = { { "ControlTower", 0.4, -56, 0, 28, 0 }, { "FuelTank", 1.4, 56, 0, -36, 0 }, { "FuelTankGrey", 1.4, 66, 0, -36, 0 } },
	[4] = { { "PinkCruiser", 0.6, -44, 52, -6, 60 }, { "Obelisk", 0.45, -25, 0, -46, 0 }, { "Obelisk", 0.45, 25, 0, -46, 0 } },
	[5] = { { "GoldGate", 0.85, 0, 0, -54, 0 }, { "GoldTree", 0.8, -24, 0, -57, 0 }, { "GoldTree", 0.8, 24, 0, -57, 0 } },
}

function BaseService.of(player: Player): Model?
	return owned[player]
end

function BaseService.part(player: Player, name: string): BasePart?
	local base = owned[player]
	local part = base and base:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part else nil
end

local function put(parent: Instance, name: string, scale: number, cframe: CFrame)
	local model = ModelLibrary.clone(name, cframe, scale)
	if model then
		ModelLibrary.addHitboxes(model, name, cframe, scale)
		model.Parent = parent
	end
end

function BaseService.rebuild(player: Player)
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
			put(built, item[1], item[2], center.CFrame * CFrame.new(item[3], item[4], item[5]) * CFrame.Angles(0, math.rad(item[6]), 0))
		end
	end
	local slots = base:FindFirstChild("Slots")
	for slot, id in data.base.slots do
		local decor = DecorById[id]
		local part = slots and slots:FindFirstChild(slot)
		if decor and part and part:IsA("BasePart") then
			put(built, decor.model, decor.scale, part.CFrame)
		end
	end
	-- Open places of the yard get a stand and a plate for the coins, the others a lock.
	local stands, open = base:FindFirstChild("Stands"), Stats.stands(data)
	for i = 1, GameConfig.STANDS do
		local part = stands and stands:FindFirstChild(tostring(i))
		if part and part:IsA("BasePart") then
			put(built, if i <= open then "PetStand" else "StandLocked", 1, part.CFrame)
			if i <= open then
				put(built, "CoinPad", 1, part.CFrame * COIN_PAD)
			end
		end
	end
	built.Parent = base
	base:SetAttribute("Open", open)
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
	if not spot then
		WorldService.enter(player, "Earth") -- more players than bases: this one lives in the spaceport
	end
end

local function assign(player: Player)
	local list = bases:GetChildren()
	table.sort(list, function(a: any, b: any): boolean
		return a.Name < b.Name
	end)
	for _, base in list do
		if base:IsA("Model") and not base:GetAttribute("Owner") then
			owned[player] = base
			WorldService.homes[player] = BaseService.part(player, "Spawn") :: BasePart
			base:SetAttribute("Owner", player.UserId)
			base:SetAttribute("OwnerName", player.DisplayName)
			BaseService.rebuild(player)
			return
		end
	end
	warn("[Base] no free base")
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
	BaseService.rebuild(player)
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
	BaseService.rebuild(player)
	return true
end

local function visitors(player: Player, allowed: boolean): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "error"
	end
	data.base.visitors = allowed
	DataService.mark(player, "base")
	BaseService.rebuild(player)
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
		WorldService.homes[player] = nil
		if base then
			for _, name in { "Owner", "OwnerName", "Level", "Visitors", "Open", "Pets", "Eggs", "Income" } do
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
