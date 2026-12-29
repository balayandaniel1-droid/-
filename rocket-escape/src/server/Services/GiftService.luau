--!strict
-- Gifts for the time in the game, see Config/Gifts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Gifts = require(Shared.Config.Gifts)
local Income = require(Shared.Income)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local RewardService = require(script.Parent.RewardService)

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
	return true, RewardService.pay(player, gift :: any)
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
