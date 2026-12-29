--!strict
-- Rockets, upgrades and the research tree: buying and equipping.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage.Shared.Config
local Rockets = require(Config.Rockets)
local Upgrades = require(Config.Upgrades)
local Tech = require(Config.Tech)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local BaseService = require(script.Parent.BaseService)
local PetService = require(script.Parent.PetService)

local RocketService = {}

function RocketService.equip(player: Player, data: any, id: string)
	data.rocket = id
	DataService.mark(player, "rocket")
	-- Attributes are visible to everybody: other players see the rocket on the pad and base.
	player:SetAttribute("Rocket", id)
end

local function buyRocket(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local rocket = Rockets.ById[id]
	if not data or not rocket then
		return false, "badRequest"
	elseif data.rockets[id] then
		return false, "owned"
	elseif data.rebirths < rocket.rebirth then
		return false, "needRebirth"
	elseif not EconomyService.spend(player, rocket.currency, rocket.price) then
		return false, if rocket.currency == "gems" then "noGems" else "noCoins"
	end
	data.rockets[id] = true
	data.fleet[id] = true
	DataService.mark(player, "rockets", "fleet")
	RocketService.equip(player, data, id)
	return true
end

local function equipRocket(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or not data.rockets[id] or not Rockets.ById[id] then
		return false, "notOwned"
	elseif player:GetAttribute("Flying") then
		return false, "flying"
	end
	RocketService.equip(player, data, id)
	return true
end

local function buyUpgrade(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local upgrade = Upgrades.ById[id]
	if not data or not upgrade then
		return false, "badRequest"
	end
	local level = data.upgrades[id] or 0
	if level >= upgrade.max then
		return false, "maxLevel"
	elseif not EconomyService.spend(player, "coins", Upgrades.price(id, level)) then
		return false, "noCoins"
	end
	data.upgrades[id] = level + 1
	DataService.mark(player, "upgrades")
	PetService.refresh(player)
	EconomyService.bump(player, "upgradesBought")
	return true, level + 1
end

local function buyTech(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local node = Tech.ById[id]
	if not data or not node then
		return false, "badRequest"
	elseif data.tech[id] then
		return false, "owned"
	elseif node.needs and not data.tech[node.needs] then
		return false, "needPrevious"
	elseif not EconomyService.spend(player, "rp", node.cost) then
		return false, "noResearch"
	end
	data.tech[id] = true
	DataService.mark(player, "tech")
	PetService.refresh(player)
	if node.effect.stand then
		BaseService.rebuild(player)
	end
	return true
end

function RocketService.start()
	DataService.onReady(function(player, data)
		if not data.rockets[data.rocket] or not Rockets.ById[data.rocket] then
			data.rocket = Rockets.List[1].id
		end
		for id in data.rockets do -- profiles from before there was a fleet
			data.fleet[id] = true
		end
		player:SetAttribute("Rocket", data.rocket)
	end)
	Router.on("buyRocket", { "string" }, 0.2, buyRocket)
	Router.on("equipRocket", { "string" }, 0.1, equipRocket)
	Router.on("buyUpgrade", { "string" }, 0.05, buyUpgrade)
	Router.on("buyTech", { "string" }, 0.2, buyTech)
end

return RocketService
