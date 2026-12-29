--!strict
-- Buying, choosing, painting and tuning cars; settings of the player.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Cars = require(Shared.Config.Cars)
local GameConfig = require(Shared.Config.GameConfig)
local Stats = require(Shared.Stats)
local CarService = require(script.Parent.CarService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local Router = require(script.Parent.Router)
local StoryService = require(script.Parent.StoryService)

local GarageService = {}

local FIRST: { [string]: string } = { Breeze = "2FA7A0", Whirl = "F2B632", Gust = "E4572E" }

local function select(player: Player, data: any, id: string)
	data.car = id
	DataService.mark(player, "car", "cars")
	CarService.look(player)
end

function GarageService.start()
	Router.on("buyCar", { "string" }, 0.4, function(player, id)
		local data, car = DataService.get(player), Cars.ById[id]
		if not data or not car or data.cars[id] then
			return false, "badRequest"
		end
		if not EconomyService.spend(player, car.price) then
			return false, "money"
		end
		data.cars[id] = { engine = 0, grip = 0, cabin = 0, paint = FIRST[id] }
		select(player, data, id)
		StoryService.progress(player, "car")
		return true
	end)
	Router.on("useCar", { "string" }, 0.3, function(player, id)
		local data = DataService.get(player)
		if not data or not data.cars[id] then
			return false, "badRequest"
		end
		select(player, data, id)
		return true
	end)
	Router.on("upgrade", { "string" }, 0.2, function(player, part)
		local data = DataService.get(player)
		local price = data and Stats.upgradePrice(data, data.car, part)
		if not data or not price then
			return false, "badRequest"
		end
		if not EconomyService.spend(player, price) then
			return false, "money"
		end
		data.cars[data.car][part] += 1
		DataService.mark(player, "cars")
		StoryService.progress(player, "upgrade")
		return true
	end)
	Router.on("paint", { "string" }, 0.3, function(player, color)
		local data = DataService.get(player)
		if not data or not table.find(GameConfig.PAINTS, color) or data.cars[data.car].paint == color then
			return false, "badRequest"
		end
		if not EconomyService.spend(player, GameConfig.PAINT_PRICE) then
			return false, "money"
		end
		data.cars[data.car].paint = color
		select(player, data, data.car)
		return true
	end)
	Router.on("setting", { "string" }, 0, function(player, name, value)
		local data = DataService.get(player)
		if not data then
			return false, "busy"
		end
		if name == "sounds" or name == "music" then
			if not Router.valid(value, "number") then
				return false, "badRequest"
			end
			data.settings[name] = math.clamp(value, 0, 1)
		elseif (name == "lang" and (value == "auto" or value == "en" or value == "ru")) or (name == "quality" and (value == "auto" or value == "low" or value == "high")) then
			data.settings[name] = value
		else
			return false, "badRequest"
		end
		return true
	end)
end

return GarageService
