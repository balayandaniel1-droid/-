--!strict
-- Rebirth: coins, upgrades and coin rockets are reset; planets, pets, eggs, gems and research stay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local Rebirth = require(Shared.Config.Rebirth)
local Rockets = require(Shared.Config.Rockets)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local RocketService = require(script.Parent.RocketService)
local PetService = require(script.Parent.PetService)

local RebirthService = {}

local function rebirth(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "badRequest"
	elseif player:GetAttribute("Flying") then
		return false, "flying"
	elseif data.rebirths >= Rebirth.MAX then
		return false, "maxLevel"
	elseif data.coins < Rebirth.price(data.rebirths) then
		return false, "noCoins"
	end
	PetService.settle(player)
	local gems = Rebirth.gems(data.rebirths)
	data.rebirths += 1
	data.coins = GameConfig.START_COINS
	data.upgrades = {}
	local kept = { [GameConfig.START_ROCKET] = true }
	for id in data.rockets do
		local rocket = Rockets.ById[id]
		if rocket and rocket.currency == "gems" then
			kept[id] = true
		end
	end
	data.rockets = kept
	DataService.mark(player, "rebirths", "coins", "upgrades", "rockets")
	RocketService.equip(player, data, GameConfig.START_ROCKET)
	EconomyService.add(player, "gems", gems)
	player:SetAttribute("Rebirths", data.rebirths)
	PetService.refresh(player)
	return true, { gems = gems, count = data.rebirths }
end

function RebirthService.start()
	DataService.onReady(function(player, data)
		player:SetAttribute("Rebirths", data.rebirths)
	end)
	Router.on("rebirth", {}, 2, rebirth)
end

return RebirthService
