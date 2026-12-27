-- lune run tests/economy : plays the game with a simple bot and prints how long progress takes.
local Loader = require("./loader")
local shared = Loader.tree("src/shared", "Shared")
local ctx = Loader.context()
local req = ctx.require
local Rockets = req(shared.Config.Rockets)
local Upgrades = req(shared.Config.Upgrades)
local Worlds = req(shared.Config.Worlds)
local Rebirth = req(shared.Config.Rebirth)
local Stats = req(shared.Stats)
local Model = req(shared.FlightModel)
local Course = req(shared.FlightCourse)
local Format = req(shared.Format)

-- A player of average skill: touches 55% of what he aims for, hits some rocks.
local SKILL = 0.55
local MENU_TIME = 16 -- seconds between flights

local function fly(profile, world, seed, tutorial)
	local stats = Stats.flight(profile)
	local state = Model.new(stats, 0)
	local rng = ctx.env.Random.new(seed)
	local options = { hazard = world.hazard, tutorial = tutorial }
	local chunk, items = -1, {}
	while not state.done do
		Model.advance(state)
		while state.s > (chunk + 0.3) * Course.CHUNK do
			chunk += 1
			for _, item in Course.chunk(seed, chunk, options) do
				local chance = if item.kind == "rock" then 0.12 else SKILL
				if rng:NextNumber() < chance then
					table.insert(items, item)
				end
			end
		end
		for i = #items, 1, -1 do
			if items[i].s <= state.s then
				Model.apply(state, items[i].kind)
				table.remove(items, i)
			end
		end
	end
	return state
end

local profile = req(shared.ProfileTemplate)()
local seconds, flights, world = 0, 0, Worlds.List[1]
local lastBuy = 0
print(string.format("%-7s %-7s %-28s %-12s %-10s %s", "time", "flights", "event", "distance", "coins/fl", "flight s"))
local function log(event, state, coins)
	print(
		string.format(
			"%-7s %-7d %-28s %-12s %-10s %.0f",
			string.format("%d:%02d", seconds // 3600, seconds // 60 % 60),
			flights,
			event,
			Format.distance(state.m),
			Format.number(coins),
			state.step / 30
		)
	)
end
for i = 1, 4000 do
	local state = fly(profile, world, i, flights == 0)
	local reward = Model.reward(state, world.coins)
	flights += 1
	seconds += state.step / 30 + MENU_TIME
	profile.coins += reward.coins
	profile.gems += reward.gems + 1.2 -- quests, dailies, relics on average
	if flights == 1 then
		log("first flight", state, reward.coins)
	end
	-- worlds
	for _, w in Worlds.List do
		if not profile.worlds[w.id] and state.m >= w.distance and profile.coins >= w.price then
			profile.coins -= w.price
			profile.worlds[w.id] = true
			world = w
			log("WORLD " .. w.id, state, reward.coins)
		end
	end
	-- next rocket
	local index = Rockets.Index[profile.rocket]
	local nextRocket
	for k = index + 1, #Rockets.List do
		local r = Rockets.List[k]
		if r.rebirth <= profile.rebirths and (r.currency == "coins" or profile.gems >= r.price) then
			nextRocket = r
			break
		end
	end
	if nextRocket and profile[nextRocket.currency] >= nextRocket.price then
		profile[nextRocket.currency] -= nextRocket.price
		profile.rocket = nextRocket.id
		log("rocket " .. nextRocket.name, state, reward.coins)
	elseif not nextRocket or index >= 9 then
		if profile.coins >= Rebirth.price(profile.rebirths) and profile.rebirths < 4 and (not nextRocket or nextRocket.price > Rebirth.price(profile.rebirths) * 3) then
			profile.rebirths += 1
			profile.coins, profile.upgrades, profile.rocket = 0, {}, Rockets.List[1].id
			world = Worlds.List[1]
			for _, w in Worlds.List do
				if profile.worlds[w.id] then
					world = w
				end
			end
			log("REBIRTH " .. profile.rebirths, state, reward.coins)
		end
	end
	-- upgrades: buy while cheap compared with the next goal
	local goal = if nextRocket and nextRocket.currency == "coins" then nextRocket.price else math.huge
	for _ = 1, 40 do
		local best, bestPrice
		for _, u in Upgrades.List do
			local level = profile.upgrades[u.id] or 0
			local price = Upgrades.price(u.id, level)
			if u.id ~= "control" and level < u.max and price < goal * 0.12 and price <= profile.coins * 0.5 and (not bestPrice or price < bestPrice) then
				best, bestPrice = u.id, price
			end
		end
		if not best then
			break
		end
		profile.coins -= bestPrice
		profile.upgrades[best] = (profile.upgrades[best] or 0) + 1
	end
	if profile.rocket == "UniverseOne" or seconds > 3600 * 60 then
		break
	end
end
local up = {}
for id, l in profile.upgrades do
	table.insert(up, id .. "=" .. l)
end
print("upgrades at the end: " .. table.concat(up, " "))
