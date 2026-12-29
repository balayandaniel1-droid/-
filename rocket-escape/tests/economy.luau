-- lune run tests/economy : plays the game with a simple bot and prints how long progress takes.
local process = require("@lune/process")
local Loader = require("./loader")
local shared = Loader.tree("src/shared", "Shared")
local ctx = Loader.context()
local req = ctx.require
local Rockets = req(shared.Config.Rockets)
local Upgrades = req(shared.Config.Upgrades)
local Worlds = req(shared.Config.Worlds)
local Rebirth = req(shared.Config.Rebirth)
local Eggs = req(shared.Config.Eggs)
local Pets = req(shared.Config.Pets)
local Enchants = req(shared.Config.Enchants)
local Base = req(shared.Config.Base)
local Tech = req(shared.Config.Tech)
local Stats = req(shared.Stats)
local Model = req(shared.FlightModel)
local Format = req(shared.Format)
local Quests = req(shared.Config.Quests)
local Progress = req(shared.QuestProgress)
local GameConfig = req(shared.Config.GameConfig)

local MENU = 12 -- seconds between flights: open the egg, place the pet, buy something
local rng = ctx.env.Random.new(7)

local function play(quiet)
	local p = req(shared.ProfileTemplate)()
	local seconds, flights, eggsOpened = 0, 0, 0
	local marks = {}
	local stands = {} -- uids of the pets, best first
	local tries = 0
	local best = 1 -- number of the best rocket ever owned
	local function income()
		local sum = 0
		for _, uid in stands do
			sum += Stats.petIncome(p, uid)
		end
		return sum
	end
	local function log(event)
		marks[event] = seconds
		if not quiet then
			print(
				string.format(
					"%-9s %-6d %-26s height %-9s egg %-9s income %-8s/s  coins %-8s rp %-5d gems %d",
					string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60),
					flights,
					event,
					Format.distance(Stats.flight(p).height),
					Eggs.at(Stats.flight(p).height).id,
					Format.number(income()),
					Format.number(p.coins),
					p.rp,
					p.gems
				)
			)
		end
	end
	local function pay(price, currency)
		if p[currency or "coins"] >= price then
			p[currency or "coins"] -= price
			return true
		end
		return false
	end
	local bonus = 0 -- coins of quests and levels
	local addEgg: (any) -> ()
	local function reward(r)
		local coins = (r.coins or 0) + (r.minutes or 0) * 60 * income()
		p.coins += coins
		bonus += coins
		p.gems += r.gems or 0
		p.rp += r.rp or 0
		if r.boost then
			p.coins += r.boost * income()
		end
		for _ = 1, r.eggs or 0 do
			addEgg(Eggs.at(p.stats.bestDistance))
		end
	end
	local function contract(done)
		while #p.quests.contracts < Quests.CONTRACTS do
			local template = Quests.Templates[rng:NextInteger(1, #Quests.Templates)]
			local used = template.id == done
			for _, entry in p.quests.contracts do
				used = used or entry.kind == template.id
			end
			if not used then
				local luck = rng:NextNumber()
				p.quests.nextContract += 1
				table.insert(p.quests.contracts, {
					id = tostring(p.quests.nextContract),
					kind = template.id,
					size = if luck < 0.5 then 1 elseif luck < 0.82 then 2 else 3,
					from = Progress.value(p, template.stat),
				})
			end
		end
	end
	local function quests()
		contract()
		for _, kind in { "Story", "Contracts", "Achievements" } do
			for _, quest in table.clone(Progress.list(p, kind)) do
				local value, claimed = Progress.get(p, kind, quest)
				if value and not claimed and value >= quest.goal then
					if kind == "Story" then
						p.quests.story += 1
					elseif kind == "Contracts" then
						for i, entry in p.quests.contracts do
							if entry.id == quest.id then
								table.remove(p.quests.contracts, i)
								p.stats.contracts += 1
								contract(entry.kind)
								break
							end
						end
					else
						p.quests.achievements[quest.id] = true
					end
					reward(quest.reward)
				end
			end
		end
	end
	function addEgg(egg)
		local value, got = rng:NextNumber() * 100, nil
		for _, entry in Eggs.chances(egg, Stats.luck(p)) do
			value -= entry.chance
			got = got or (if value <= 0 then entry.pet else nil)
		end
		got = got or Pets.ByWorld[egg.world][1]
		eggsOpened += 1
		p.stats.petsHatched += 1
		p.stats.rarePets += if got.rank >= 3 then 1 else 0
		p.stats.legendaryPets += if got.rank >= 5 then 1 else 0
		p.found[got.id] = true
		local uid = tostring(eggsOpened)
		p.pets[uid] = got.id
		if rng:NextNumber() < Enchants.HATCH_CHANCE then
			p.enchants[uid] = Enchants.pick(rng:NextNumber()).id
		end
		table.insert(stands, uid)
		table.sort(stands, function(a, b)
			return Stats.petIncome(p, a) > Stats.petIncome(p, b)
		end)
		if #stands > Stats.places(p) then
			local worst = table.remove(stands) :: any
			if Pets.ById[p.pets[worst]].guardian then -- never sold: the worst other one goes
				table.insert(stands, 1, worst)
				worst = table.remove(stands) :: any
			end
			p.coins += Stats.sellPrice(p, worst)
			p.stats.petsSold += 1
			p.pets[worst], p.enchants[worst] = nil, nil
		end
		p.yard = stands
	end
	while seconds < 3600 * 80 do
		-- the flight
		local flight = Stats.flight(p)
		local height, boosts = Model.draw(flight.height, Stats.boostChance(p), rng, flights == 0)
		local time = 2.4 + Model.LIFTOFF + Model.time(height) + Model.LANDING + MENU
		seconds += time
		flights += 1
		p.coins += income() * time
		local old, egg = Eggs.at(p.stats.bestDistance), Eggs.at(height)
		p.stats.bestDistance = math.max(p.stats.bestDistance, height)
		p.rp += table.find(Worlds.List, Worlds.ById[egg.world])
		if egg.world ~= "Earth" then -- every flight to a planet finds a relic
			table.insert(p.relics, true)
		end
		p.gems += Stats.flightGems(p) + 0.2 -- relics, daily rewards on average
		p.stats.launches += 1
		p.stats.boosts += #boosts
		if egg.index > old.index then
			reward({ gems = (egg.index - old.index) * GameConfig.LEVEL_GEMS, minutes = (egg.index - old.index) * GameConfig.LEVEL_MINUTES })
			if not p.worlds[egg.world] then
				p.worlds[egg.world] = true
				local guardian = Pets.Guardian[egg.world]
				if guardian then
					p.pets[guardian.id] = guardian.id
					table.insert(stands, 1, guardian.id)
				end
				log("WORLD " .. egg.world)
			end
		end
		-- the eggs
		for _ = 1, if rng:NextNumber() < Stats.twin(p) then 2 else 1 do
			addEgg(egg)
		end
		-- the altar: all gems go to the best pet without a good enchantment
		while p.gems >= Enchants.COST do
			local chosen = nil
			for _, uid in stands do
				if Enchants.factor(p.enchants[uid]) < 1.5 and not Pets.ById[p.pets[uid]].guardian then
					chosen = uid
					break
				end
			end
			if not chosen then
				break
			end
			p.gems -= Enchants.COST
			p.enchants[chosen] = Enchants.pick(rng:NextNumber(), p.enchants[chosen]).id
			tries += 1
			p.stats.enchants += 1
		end
		quests()
		if flights == 1 then
			log("first egg")
		end
		-- research
		for _, node in Tech.List do
			if not p.tech[node.id] and (not node.needs or p.tech[node.needs]) and pay(node.cost, "rp") then
				p.tech[node.id] = true
				log("research " .. node.id)
			end
		end
		-- the next rocket
		local index, goal = Rockets.Index[p.rocket], nil
		local needed = Rockets.List[math.min(best + 1, #Rockets.List)].rebirth -- of the first rocket never owned
		for k = index + 1, #Rockets.List do
			local r = Rockets.List[k]
			if r.rebirth <= p.rebirths and (r.currency == "coins" or p.gems >= r.price) then
				if goal and p[r.currency] < r.price then
					break
				end
				goal = r -- the best one there is money for, or the next one
			end
		end
		if goal and pay(goal.price, goal.currency) then
			p.rocket = goal.id
			if Rockets.Index[goal.id] > best then
				best = Rockets.Index[goal.id]
				p.fleet[goal.id] = true
				log("rocket " .. goal.id)
			end
		end
		local price = Rebirth.price(p.rebirths)
		if (not goal or Rockets.Index[goal.id] > best and goal.price > price * 5) and p.rebirths < needed and p.coins >= price then
			p.rebirths += 1
			p.coins, p.upgrades, p.rocket = 0, {}, Rockets.List[1].id
			log("REBIRTH " .. p.rebirths)
		end
		-- the base
		local nextLevel = Base.Levels[p.base.level + 1]
		if nextLevel and #stands >= Stats.places(p) and pay(nextLevel.price) then
			p.base.level += 1
			log("base level " .. p.base.level)
		end
		local place = Base.extraPrice(p.base.extra)
		if p.base.extra < Base.EXTRA and #stands >= Stats.places(p) and p.coins > place * 3 and pay(place) then
			p.base.extra += 1
			log("one more place")
		end
		-- upgrades: whatever is cheap compared with the next goal
		local limit = if goal
				and goal.price > price * 5
				and p.rebirths < needed
			then price * 0.1
			elseif goal and goal.currency == "coins" then goal.price * 0.2
			elseif not goal and p.rebirths < needed then price * 0.1
			else math.huge
		for _ = 1, 60 do
			local best, bestCost
			for _, u in Upgrades.List do
				local level = p.upgrades[u.id] or 0
				local cost = Upgrades.price(u.id, level)
				if level < u.max and cost < limit and cost <= p.coins * 0.6 and (not bestCost or cost < bestCost) then
					best, bestCost = u.id, cost
				end
			end
			if not best or not pay(bestCost) then
				break
			end
			p.upgrades[best] = (p.upgrades[best] or 0) + 1
			p.stats.upgradesBought += 1
		end
		if p.stats.bestDistance >= Worlds.TOP then
			break
		end
	end
	log("END")
	if not quiet then
		local up = {}
		for id, l in p.upgrades do
			table.insert(up, id .. "=" .. l)
		end
		local found = 0
		for _ in p.found do
			found += 1
		end
		print(
			string.format(
				"story %d of %d, %d contracts, coins of quests and levels %s of %s, fleet %d",
				p.quests.story,
				#Quests.Story,
				p.stats.contracts,
				Format.number(bonus),
				Format.number(p.stats.coinsEarned),
				p.stats.launches
			)
		)
		print("upgrades at the end: " .. table.concat(up, " "))
		local names = {}
		for _, uid in stands do
			table.insert(names, Enchants.join(p.pets[uid], p.enchants[uid]))
		end
		print(string.format("%d flights, %d eggs, %d of 180 kinds, %d visits to the altar, stands: %s", flights, eggsOpened, found, tries, table.concat(names, " ")))
	end
	return marks
end

play(false)
-- several players: how much luck decides
local sums = {}
local GAMES = tonumber(process.env.GAMES) or 12
for _ = 1, GAMES do
	for event, at in play(true) do
		if string.find(event, "WORLD") or event == "END" or string.find(event, "REBIRTH") then
			local entry = sums[event] or { n = 0, sum = 0, low = math.huge, high = 0 }
			entry.n += 1
			entry.sum += at
			entry.low, entry.high = math.min(entry.low, at), math.max(entry.high, at)
			sums[event] = entry
		end
	end
end
print("\naverage of " .. GAMES .. " players, minutes:")
local order = { "END" }
for event in sums do
	if event ~= "END" then
		table.insert(order, event)
	end
end
table.sort(order, function(a, b)
	return sums[a].sum / sums[a].n < sums[b].sum / sums[b].n
end)
for _, event in order do
	local entry = sums[event]
	if entry then
		print(string.format("  %-14s %6.0f   (%.0f .. %.0f, %d players)", event, entry.sum / entry.n / 60, entry.low / 60, entry.high / 60, entry.n))
	end
end
