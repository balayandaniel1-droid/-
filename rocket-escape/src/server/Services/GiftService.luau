--!strict
-- Gifts for the time in the game, see Config/Gifts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Gifts = require(Shared.Config.Gifts)
local Income = require(Shared.Income)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local PetService = require(script.Parent.PetService)

local GiftService = {}

local function today(): number
	return os.time() // 86400
end

local function claim(player: Player, index: number): (boolean, any?)
	local data = DataService.get(player)
	local gift = Gifts.List[index]
	if not data or not gift then
		return false, "badRequest"
	elseif Gifts.taken(data, index) then
		return false, "owned"
	elseif Gifts.time(data, Income.now()) < gift.time then
		return false, "tooEarly"
	end
	data.gifts.taken[tostring(index)] = true
	DataService.mark(player, "gifts")
	EconomyService.bump(player, "gifts")
	local reward = { gems = gift.gems, rp = gift.rp } :: { [string]: any }
	if gift.minutes then
		reward.coins = EconomyService.earnings(player, gift.minutes * 60)
	end
	EconomyService.give(player, reward)
	if gift.eggs then
		reward.egg, reward.eggs = Eggs.at(data.stats.bestDistance).id, gift.eggs
		PetService.addEggs(player, reward.egg, gift.eggs)
	end
	if gift.boost then
		reward.boost = gift.boost
		data.boost = math.max(Income.now(), data.boost) + gift.boost
		DataService.mark(player, "boost")
	end
	return true, reward
end

local function begin(data: any)
	if data.gifts.day ~= today() then
		data.gifts = { day = today(), time = 0, since = 0, taken = {} }
	end
	data.gifts.since = Income.now()
end

function GiftService.start()
	DataService.onReady(function(_, data)
		begin(data)
	end)
	DataService.onLeave(function(_, data)
		data.gifts.time = Gifts.time(data, Income.now())
		data.gifts.since = Income.now()
	end)
	Router.on("claimGift", { "number" }, 0.3, claim)
	-- A new day while somebody is playing.
	task.spawn(function()
		while true do
			task.wait(20)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data and data.gifts.day ~= today() then
					begin(data)
					DataService.mark(player, "gifts")
				end
			end
		end
	end)
end

return GiftService
