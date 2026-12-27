--!strict
-- Eggs, pets and the yard of a base: opening eggs, pets that walk in the yard and earn every second,
-- guardians of new worlds, enchanting, selling.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local Base = require(Shared.Config.Base)
local Eggs = require(Shared.Config.Eggs)
local Enchants = require(Shared.Config.Enchants)
local Pets = require(Shared.Config.Pets)
local Worlds = require(Shared.Config.Worlds)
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

local function guardian(data: any, uid: string): boolean
	local pet = Pets.ById[data.pets[uid] or ""]
	return pet ~= nil and pet.guardian == true
end

-- Pets that take room in the bag.
local function bag(data: any): number
	local n = 0
	for uid in data.pets do
		n += if guardian(data, uid) then 0 else 1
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
		for _, uid in data.yard do
			pets[uid] = look(data, uid)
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
	DataService.mark(player, "yard", "pets", "enchants", "eggs", "companion")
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

-- Gives the pet an enchantment.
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
	elseif bag(data) >= GameConfig.MAX_PETS then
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
	if not data or not data.pets[uid] or guardian(data, uid) then
		return false, "badRequest"
	elseif not EconomyService.spend(player, "gems", Enchants.COST) then
		return false, "noGems"
	end
	local id = bewitch(player, data, uid)
	EconomyService.bump(player, "enchants")
	changed(player, data)
	return true, id
end

------------------------------------------------------------------ the yard
-- replace = true: the weakest pet makes room when there is none
local function place(player: Player, uid: string, replace: boolean): (boolean, any?)
	local data = DataService.get(player)
	if not data or not data.pets[uid] or Income.inYard(data, uid) then
		return false, "badRequest"
	end
	if Income.room(data) < 1 then
		local weakest, least = Income.weakest(data)
		local index = weakest and table.find(data.yard, weakest)
		if not replace or not index or Stats.petIncome(data, uid) <= least then
			return false, "yardFull"
		end
		table.remove(data.yard, index)
	end
	table.insert(data.yard, uid)
	if data.companion == uid then
		data.companion = ""
	end
	changed(player, data)
	return true, uid
end

local function putAway(player: Player, uid: string): (boolean, any?)
	local data = DataService.get(player)
	local index = data and table.find(data.yard, uid)
	if not data or not index then
		return false, "badRequest"
	end
	table.remove(data.yard, index)
	changed(player, data)
	return true
end

-- The pets that earn most go to the yard.
local function placeBest(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "badRequest"
	end
	local order: { string } = {}
	local income: { [string]: number } = {}
	for uid in data.pets do
		income[uid] = Stats.petIncome(data, uid)
		table.insert(order, uid)
	end
	table.sort(order, function(a: string, b: string): boolean
		return if income[a] == income[b] then (tonumber(a) or 0) < (tonumber(b) or 0) else income[a] > income[b]
	end)
	data.yard = table.move(order, 1, math.min(#order, Stats.places(data)), 1, {})
	if table.find(data.yard, data.companion) then
		data.companion = ""
	end
	changed(player, data)
	return true
end

-- One more place for coins.
local function buyPlace(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data or data.base.extra >= Base.EXTRA or Stats.places(data) >= GameConfig.PLACES then
		return false, "maxLevel"
	elseif not EconomyService.spend(player, "coins", Base.extraPrice(data.base.extra)) then
		return false, "noCoins"
	end
	data.base.extra += 1
	DataService.mark(player, "base")
	return true
end

-- Every new world gives its guardian. Returns their uids.
function PetService.welcome(player: Player): { string }
	local data = DataService.get(player)
	local new = {}
	for _, world in Worlds.List do
		local pet = Pets.Guardian[world.id]
		if data and pet and data.worlds[world.id] and not data.guardians[world.id] then
			data.guardians[world.id] = true
			local uid = tostring(data.nextPet)
			data.nextPet += 1
			data.pets[uid] = pet.id
			table.insert(new, uid)
			-- It goes straight to work: into a free place or instead of the weakest pet.
			if not (place(player, uid, true)) then
				changed(player, data)
			end
		end
	end
	if #new > 0 then
		DataService.mark(player, "guardians")
	end
	return new
end

local rest: { [Player]: number } = {} -- parts of coins that are not paid yet
local function pay(player: Player, data: any, seconds: number)
	local total = Income.perSecond(data) * seconds + (rest[player] or 0)
	local coins = math.floor(total)
	rest[player] = total - coins
	EconomyService.add(player, "coins", coins)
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
	elseif Income.inYard(data, uid) or guardian(data, uid) then
		return false, "petPlaced"
	end
	local coins = drop(data, uid)
	EconomyService.add(player, "coins", coins)
	EconomyService.bump(player, "petsSold")
	changed(player, data)
	return true, coins
end

-- Sells every pet of the bag that is weaker than all pets in the yard.
local function sellSpare(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data or Income.room(data) > 0 then
		return false, "yardFree"
	end
	local _, least = Income.weakest(data)
	local coins, sold = 0, 0
	for uid in table.clone(data.pets) do
		if uid ~= data.companion and not Income.inYard(data, uid) and not guardian(data, uid) and Stats.petIncome(data, uid) <= least then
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

-- The pet that walks with the player; "" = nobody. It is only for beauty, so it does not earn.
local function companion(player: Player, uid: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or (uid ~= "" and not data.pets[uid]) then
		return false, "badRequest"
	elseif uid ~= "" and Income.inYard(data, uid) then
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
			local pet = Pets.ById[id]
			if pet and not pet.guardian then
				data.found[id] = true
			elseif not pet then
				data.pets[uid] = nil
			end
		end
		for id in table.clone(data.found) do
			if not Pets.ById[id] or Pets.ById[id].guardian then
				data.found[id] = nil
			end
		end
		for uid, id in table.clone(data.enchants) do
			if not data.pets[uid] or not Enchants.ById[id] then
				data.enchants[uid] = nil
			end
		end
		for i = #data.yard, 1, -1 do
			if not data.pets[data.yard[i]] or i > Stats.places(data) or table.find(data.yard, data.yard[i]) ~= i then
				table.remove(data.yard, i)
			end
		end
		-- The pets worked while the owner was away; events and boosts do not count for that time.
		local away = if data.seen > 0 then math.min(Income.now() - data.seen, Stats.awayTime(data)) else 0
		local earned = math.floor(Income.usual(data) * away)
		if away >= AWAY_LEAST and earned >= 1 then
			EconomyService.add(player, "coins", earned)
			player:SetAttribute("AwayTime", math.floor(away))
			player:SetAttribute("AwayCoins", earned)
		end
		-- Also for the worlds that were opened before there were guardians.
		local new = PetService.welcome(player)
		if #new > 0 then
			player:SetAttribute("Guardian", new[#new])
		end
		if not data.pets[data.companion] then
			data.companion = ""
		end
		publish(player, data)
	end)
	Router.on("hatch", { "string" }, 0.5, hatch)
	Router.on("enchant", { "string" }, 0.5, enchant)
	Router.on("placePet", { "string", "boolean" }, 0.1, place)
	Router.on("buyPlace", {}, 0.2, buyPlace)
	Router.on("putAway", { "string" }, 0.1, putAway)
	Router.on("placeBest", {}, 0.5, placeBest)
	Router.on("sellPet", { "string" }, 0.05, sell)
	Router.on("sellSpare", {}, 0.5, sellSpare)
	Router.on("companion", { "string" }, 0.1, companion)
	Players.PlayerRemoving:Connect(function(player)
		rest[player] = nil
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local now = os.clock()
			local seconds = math.min(now - last, 5)
			last = now
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data then
					pay(player, data, seconds)
				end
			end
		end
	end)
end

return PetService
