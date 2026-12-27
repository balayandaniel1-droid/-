--!strict
-- Eggs, pets and the yard of a base: opening eggs, putting pets on the stands, collecting what they earn,
-- enchanting, selling.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local Eggs = require(Shared.Config.Eggs)
local Enchants = require(Shared.Config.Enchants)
local Pets = require(Shared.Config.Pets)
local Stats = require(Shared.Stats)
local Income = require(Shared.Income)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local BaseService = require(script.Parent.BaseService)

local PetService = {}
local rng = Random.new()
local RARE, LEGENDARY = 3, 5 -- ranks, see Config/Pets
local NEST = 5 -- eggs that lie in the nest for everybody to see
local AWAY_LEAST = 120 -- seconds of absence worth telling about
local STRONG = 2.5 -- factor of an enchantment that counts for the achievement

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

local function look(data: any, uid: string): string?
	local id = data.pets[uid]
	return if id then Enchants.join(id, data.enchants[uid]) else nil
end

-- Everybody sees the pets and the eggs of a base: the clients draw them from its attributes (client/World/Yard).
local function publish(player: Player, data: any)
	local base = BaseService.of(player)
	if base then
		local pets = {}
		for slot, stand in data.stands do
			pets[slot] = look(data, stand.pet)
		end
		local eggs = {}
		for i = #Eggs.List, 1, -1 do
			for _ = 1, data.eggs[Eggs.List[i].id] or 0 do
				if #eggs < NEST then
					table.insert(eggs, Eggs.List[i].id)
				end
			end
		end
		base:SetAttribute("Pets", HttpService:JSONEncode(pets))
		base:SetAttribute("Eggs", HttpService:JSONEncode(eggs))
		base:SetAttribute("Income", math.floor(Income.perSecond(data)))
	end
	player:SetAttribute("Companion", look(data, data.companion))
end

local function changed(player: Player, data: any)
	publish(player, data)
	DataService.mark(player, "stands", "pets", "enchants", "eggs", "companion")
end

-- Writes down what the pets have earned. Call it before anything changes their income.
function PetService.settle(player: Player, event: number?)
	local data = DataService.get(player)
	if not data then
		return
	end
	local now = Income.now()
	for _, stand in data.stands do
		stand.saved = Income.saved(data, stand, now, event)
		stand.since = now
	end
	DataService.mark(player, "stands")
end

function PetService.settleAll(event: number)
	for _, player in Players:GetPlayers() do
		PetService.settle(player, event)
	end
end

-- The income has changed: the signs of the base show the new one.
function PetService.refresh(player: Player)
	local data = DataService.get(player)
	if data then
		publish(player, data)
	end
end

function PetService.addEggs(player: Player, id: string, amount: number)
	local data = DataService.get(player)
	if data and Eggs.ById[id] then
		data.eggs[id] = (data.eggs[id] or 0) + amount
		EconomyService.bump(player, "eggs", amount)
		changed(player, data)
	end
end

local function roll(egg: Eggs.Egg, luck: number): Pets.Pet
	local chances = Eggs.chances(egg, luck)
	local value = rng:NextNumber() * 100
	for _, entry in chances do
		value -= entry.chance
		if value <= 0 then
			return entry.pet
		end
	end
	return chances[1].pet
end

-- Gives the pet an enchantment; the caller has settled its income.
local function bewitch(player: Player, data: any, uid: string): string
	local enchant = Enchants.pick(rng:NextNumber(), data.enchants[uid])
	data.enchants[uid] = enchant.id
	if enchant.factor >= STRONG then
		EconomyService.bump(player, "strongEnchants")
	end
	return enchant.id
end

local function hatch(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local egg = Eggs.ById[id]
	if not data or not egg then
		return false, "badRequest"
	elseif (data.eggs[id] or 0) < 1 then
		return false, "noEgg"
	elseif count(data.pets) >= GameConfig.MAX_PETS then
		return false, "petsFull"
	end
	data.eggs[id] = if data.eggs[id] > 1 then data.eggs[id] - 1 else nil
	local pet = roll(egg, Stats.luck(data))
	local uid = tostring(data.nextPet)
	data.nextPet += 1
	data.pets[uid] = pet.id
	local enchant: string? = nil
	if rng:NextNumber() < Enchants.HATCH_CHANCE then
		enchant = bewitch(player, data, uid)
	end
	local new = not data.found[pet.id]
	if new then
		PetService.settle(player) -- the collection raises the income
		data.found[pet.id] = true
		DataService.mark(player, "found")
	end
	EconomyService.bump(player, "petsHatched")
	if pet.rank >= RARE then
		EconomyService.bump(player, "rarePets")
	end
	if pet.rank >= LEGENDARY then
		EconomyService.bump(player, "legendaryPets")
	end
	changed(player, data)
	return true, { pet = pet.id, uid = uid, new = new, enchant = enchant }
end

-- The altar: always another enchantment than the pet has now.
local function enchant(player: Player, uid: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or not data.pets[uid] then
		return false, "badRequest"
	elseif not EconomyService.spend(player, "gems", Enchants.COST) then
		return false, "noGems"
	end
	PetService.settle(player) -- what was earned before counts with the old income
	local id = bewitch(player, data, uid)
	EconomyService.bump(player, "enchants")
	changed(player, data)
	return true, id
end

------------------------------------------------------------------ stands
-- Empties the coins of a stand, the caller pays them out.
local function empty(data: any, slot: string): number
	local stand = data.stands[slot]
	if not stand then
		return 0
	end
	local now = Income.now()
	local coins = math.floor(Income.saved(data, stand, now))
	stand.saved, stand.since = 0, now
	return coins
end

local function put(data: any, slot: string, uid: string)
	data.stands[slot] = { pet = uid, saved = 0, since = Income.now() }
	if data.companion == uid then
		data.companion = ""
	end
end

-- slot "" = all stands
local function collect(player: Player, slot: string): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "badRequest"
	end
	local coins = 0
	if slot == "" then
		for name in data.stands do
			coins += empty(data, name)
		end
	else
		coins = empty(data, slot)
	end
	if coins < 1 then
		return false, "noIncome"
	end
	EconomyService.add(player, "coins", coins)
	EconomyService.bump(player, "collects")
	DataService.mark(player, "stands")
	return true, coins
end

-- slot "" = a free stand, or the one of the weakest pet when the new one earns more
local function place(player: Player, uid: string, slot: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or not data.pets[uid] then
		return false, "badRequest"
	end
	if slot == "" then
		local free = Income.freeSlot(data)
		if not free then
			local weakest, least = Income.weakest(data)
			if not weakest or Stats.petIncome(data, uid) <= least then
				return false, "standsFull"
			end
			free = weakest
		end
		slot = free :: string
	end
	local index = tonumber(slot)
	if not index or index % 1 ~= 0 or index < 1 or index > Stats.stands(data) then
		return false, "standLocked"
	end
	slot = tostring(index)
	local from, other = Income.slotOf(data, uid), data.stands[slot]
	if from == slot then
		return true, slot
	end
	local coins = empty(data, slot)
	if from then
		-- Two pets change places.
		coins += empty(data, from)
		data.stands[from] = nil
		if other then
			put(data, from, other.pet)
		end
	end
	put(data, slot, uid)
	EconomyService.add(player, "coins", coins)
	changed(player, data)
	return true, slot
end

local function putAway(player: Player, uid: string): (boolean, any?)
	local data = DataService.get(player)
	local slot = data and Income.slotOf(data, uid)
	if not data or not slot then
		return false, "badRequest"
	end
	EconomyService.add(player, "coins", empty(data, slot))
	data.stands[slot] = nil
	changed(player, data)
	return true
end

-- The pets that earn most go to the stands; those that already stand there stay where they are.
local function placeBest(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "badRequest"
	end
	local order: { string } = {}
	for uid in data.pets do
		table.insert(order, uid)
	end
	table.sort(order, function(a: string, b: string): boolean
		local x, y = Stats.petIncome(data, a), Stats.petIncome(data, b)
		return if x == y then (tonumber(a) or 0) < (tonumber(b) or 0) else x > y
	end)
	local best = {}
	for i = 1, math.min(#order, Stats.stands(data)) do
		best[order[i]] = true
	end
	local coins = 0
	for slot, stand in table.clone(data.stands) do
		if best[stand.pet] then
			best[stand.pet] = nil
		else
			coins += empty(data, slot)
			data.stands[slot] = nil
		end
	end
	for _, uid in order do
		local free = if best[uid] then Income.freeSlot(data) else nil
		if free then
			put(data, free, uid)
		end
	end
	EconomyService.add(player, "coins", coins)
	changed(player, data)
	return true
end

------------------------------------------------------------------ the bag
local function drop(data: any, uid: string): number
	local coins = Stats.sellPrice(data, uid)
	data.pets[uid], data.enchants[uid] = nil, nil
	if data.companion == uid then
		data.companion = ""
	end
	return coins
end

local function sell(player: Player, uid: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or not data.pets[uid] then
		return false, "badRequest"
	elseif Income.slotOf(data, uid) then
		return false, "petPlaced"
	end
	local coins = drop(data, uid)
	EconomyService.add(player, "coins", coins)
	EconomyService.bump(player, "petsSold")
	changed(player, data)
	return true, coins
end

-- Sells every pet of the bag that is weaker than all pets on the stands.
local function sellSpare(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data or Income.freeSlot(data) then
		return false, "standsFree"
	end
	local _, least = Income.weakest(data)
	local coins, sold = 0, 0
	for uid in table.clone(data.pets) do
		if uid ~= data.companion and not Income.slotOf(data, uid) and Stats.petIncome(data, uid) <= least then
			coins += drop(data, uid)
			sold += 1
		end
	end
	if sold == 0 then
		return false, "noSpare"
	end
	EconomyService.add(player, "coins", coins)
	EconomyService.bump(player, "petsSold", sold)
	changed(player, data)
	return true, { coins = coins, count = sold }
end

-- The pet that walks with the player; "" = nobody. It is only for beauty, so it cannot stand on the base.
local function companion(player: Player, uid: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or (uid ~= "" and not data.pets[uid]) then
		return false, "badRequest"
	elseif uid ~= "" and Income.slotOf(data, uid) then
		return false, "petPlaced"
	end
	data.companion = uid
	changed(player, data)
	return true
end

function PetService.start()
	DataService.onReady(function(player, data)
		-- Drop anything that no longer exists in the config.
		for uid, id in table.clone(data.pets) do
			if Pets.ById[id] then
				data.found[id] = true
			else
				data.pets[uid] = nil
			end
		end
		for id in table.clone(data.found) do
			if not Pets.ById[id] then
				data.found[id] = nil
			end
		end
		for uid, id in table.clone(data.enchants) do
			if not data.pets[uid] or not Enchants.ById[id] then
				data.enchants[uid] = nil
			end
		end
		local before, now, away = 0, Income.now(), 0
		for slot, stand in table.clone(data.stands) do
			if not data.pets[stand.pet] or (tonumber(slot) or math.huge) > Stats.stands(data) then
				data.stands[slot] = nil
			else
				before += stand.saved
				away = math.max(away, now - stand.since)
			end
		end
		-- The pets worked while the owner was away; an event of this server does not count for that time.
		PetService.settle(player, 1)
		local earned = -before
		for _, stand in data.stands do
			earned += stand.saved
		end
		if away >= AWAY_LEAST and earned >= 1 then
			player:SetAttribute("AwayTime", math.floor(math.min(away, Stats.awayTime(data))))
			player:SetAttribute("AwayCoins", math.floor(earned))
		end
		if not data.pets[data.companion] then
			data.companion = ""
		end
		publish(player, data)
	end)
	Router.on("hatch", { "string" }, 0.5, hatch)
	Router.on("enchant", { "string" }, 0.5, enchant)
	Router.on("collect", { "string" }, 0, collect)
	Router.on("placePet", { "string", "string" }, 0.1, place)
	Router.on("putAway", { "string" }, 0.1, putAway)
	Router.on("placeBest", {}, 0.5, placeBest)
	Router.on("sellPet", { "string" }, 0.05, sell)
	Router.on("sellSpare", {}, 0.5, sellSpare)
	Router.on("companion", { "string" }, 0.1, companion)
end

return PetService
