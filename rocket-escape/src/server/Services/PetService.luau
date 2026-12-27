--!strict
-- Capsules, pet inventory and equipping.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local Pets = require(Shared.Config.Pets)
local Rarity = require(Shared.Config.Rarity)
local Stats = require(Shared.Stats)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local PetService = {}
local rng = Random.new()
local RARE = table.find(Rarity.Order, "Rare") :: number

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

-- Everybody sees the equipped pets of everybody.
local function publish(player: Player, data: any)
	local ids = {}
	for _, uid in data.equipped do
		table.insert(ids, data.pets[uid])
	end
	player:SetAttribute("Pets", HttpService:JSONEncode(ids))
	DataService.mark(player, "equipped")
end

local function roll(capsule: any): string
	local total = 0
	for _, entry in capsule.pets do
		total += entry[2]
	end
	local value = rng:NextNumber() * total
	for _, entry in capsule.pets do
		value -= entry[2]
		if value <= 0 then
			return entry[1]
		end
	end
	return capsule.pets[1][1]
end

local function hatch(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local capsule = Pets.CapsuleById[id]
	if not data or not capsule then
		return false, "badRequest"
	elseif not data.worlds[capsule.world] then
		return false, "worldLocked"
	elseif count(data.pets) >= GameConfig.MAX_PETS then
		return false, "petsFull"
	elseif not EconomyService.spend(player, "coins", capsule.price) then
		return false, "noCoins"
	end
	local petId = roll(capsule)
	local uid = tostring(data.nextPet)
	data.nextPet += 1
	data.pets[uid] = petId
	if #data.equipped < Stats.petSlots(data) then
		table.insert(data.equipped, uid)
		publish(player, data)
	end
	DataService.mark(player, "pets")
	EconomyService.bump(player, "petsHatched")
	if (table.find(Rarity.Order, Pets.ById[petId].rarity) or 0) >= RARE then
		EconomyService.bump(player, "rarePets")
	end
	return true, petId
end

local function equip(player: Player, uid: string, on: boolean): (boolean, any?)
	local data = DataService.get(player)
	if not data or not data.pets[uid] then
		return false, "badRequest"
	end
	local index = table.find(data.equipped, uid)
	if on and not index then
		if #data.equipped >= Stats.petSlots(data) then
			return false, "slotsFull"
		end
		table.insert(data.equipped, uid)
	elseif not on and index then
		table.remove(data.equipped, index)
	end
	publish(player, data)
	return true
end

local function score(petId: string): number
	local pet = Pets.ById[petId]
	local total = 0
	for kind, value in pet.bonus do
		total += value * (if kind == "coins" then 1 elseif kind == "speed" then 1.6 elseif kind == "fuel" then 1.6 else 0.4)
	end
	return total
end

local function equipBest(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "badRequest"
	end
	local uids = {}
	for uid in data.pets do
		table.insert(uids, uid)
	end
	table.sort(uids, function(a: any, b: any): boolean
		local x, y = score(data.pets[a]), score(data.pets[b])
		return if x == y then a < b else x > y
	end)
	data.equipped = {}
	for i = 1, math.min(#uids, Stats.petSlots(data)) do
		data.equipped[i] = uids[i]
	end
	publish(player, data)
	return true
end

local function release(player: Player, uid: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or not data.pets[uid] then
		return false, "badRequest"
	elseif table.find(data.equipped, uid) then
		return false, "petEquipped"
	end
	data.pets[uid] = nil
	DataService.mark(player, "pets")
	EconomyService.add(player, "gems", Pets.RELEASE_GEMS)
	return true
end

function PetService.start()
	DataService.onReady(function(player, data)
		-- Drop anything that no longer exists in the config.
		for uid, id in table.clone(data.pets) do
			if not Pets.ById[id] then
				data.pets[uid] = nil
			end
		end
		local equipped = {}
		for _, uid in data.equipped do
			if data.pets[uid] and #equipped < Stats.petSlots(data) then
				table.insert(equipped, uid)
			end
		end
		data.equipped = equipped
		publish(player, data)
	end)
	Router.on("hatch", { "string" }, 0.8, hatch)
	Router.on("equipPet", { "string", "boolean" }, 0.05, equip)
	Router.on("equipBest", {}, 0.5, equipBest)
	Router.on("releasePet", { "string" }, 0.05, release)
end

return PetService
