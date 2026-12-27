--!strict
-- Loads in quiet moments what the player will see soon: the way to space, eggs and pets of the next levels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Pets = require(Shared.Config.Pets)
local Worlds = require(Shared.Config.Worlds)
local Assets = require(script.Parent.Assets)
local State = require(script.Parent.State)

local Ahead = {}

local FLIGHT = { "Smoke", "Flame", "FlameTongues", "Coin", "SkyAir", "SkyStars", "CloudPuff", "SpaceRing", "SkySpace1", "SkySpace2" }
local LEVELS = 3 -- eggs of so many levels above the best flight

local function plan()
	local data = State.data
	local best = Eggs.at(data.stats.bestDistance).index
	for i = math.max(1, best - 1), math.min(#Eggs.List, best + LEVELS) do
		Assets.want(Eggs.List[i].model, Assets.FAR)
	end
	for id in data.eggs do
		local egg = Eggs.ById[id]
		if egg then
			for _, pet in Pets.ByWorld[egg.world] do
				Assets.want(pet.model, Assets.LATER)
			end
		end
	end
	local egg = Eggs.List[math.min(#Eggs.List, best + 1)]
	for _, pet in Pets.ByWorld[egg.world] do
		Assets.want(pet.model, Assets.LATER)
	end
	local next = math.ceil(best / Eggs.LEVELS) + 1
	for i = 2, math.min(#Worlds.List, next) do
		Assets.want(Worlds.List[i].planet, Assets.LATER)
	end
end

function Ahead.start()
	for _, name in FLIGHT do
		Assets.want(name, Assets.FAR)
	end
	plan()
	State.changed:connect(function(fields)
		if fields.stats or fields.eggs then
			plan()
		end
	end)
end

return Ahead
