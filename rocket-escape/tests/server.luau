-- lune run tests/server : integration tests of the real server code on the real map.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Loader = require("./loader")

Mock.boot()
Mock.loadMap()
Mock.loadModels()
local server = Loader.tree("src/server", "Server")
local ctx = Loader.context(Mock.globals)
Mock.task.spawn(function()
	ctx.require(server.Main)
end)
Mock.run(1)
local Data = ctx.require(server.Services.DataService)
local shared = Mock.shared
local Model = ctx.require(shared.FlightModel)
local GameConfig = ctx.require(shared.Config.GameConfig)
local Enchants = ctx.require(shared.Config.Enchants)
local Eggs = ctx.require(shared.Config.Eggs)
local Pets = ctx.require(shared.Config.Pets)
local Income = ctx.require(shared.Income)
local Base = ctx.require(shared.Config.Base)
local Gifts = ctx.require(shared.Config.Gifts)
local Worlds = ctx.require(shared.Config.Worlds)
local Rockets = ctx.require(shared.Config.Rockets)
local Stats = ctx.require(shared.Stats)
local Quests = ctx.require(shared.Config.Quests)

local passed, failed = 0, 0
local function check(name, ok, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("  FAIL  " .. name .. (if detail ~= nil then " -> " .. tostring(detail) else ""))
	end
end
local function section(name)
	print("• " .. name)
end
local remotes = Mock.services.ReplicatedStorage.Remotes
local function count(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end
-- Presses the button and watches the flight to its end; returns the plan and the result.
local function fly(player, skip)
	Mock.run(1.1)
	Mock.clearInbox(player)
	local started, flight = Mock.request(player, "launch")
	if not started then
		return nil, flight
	end
	if skip then
		Mock.run(flight.liftoff - Mock.now() + 0.1)
		Mock.request(player, "skip")
		Mock.run(0.1)
	else
		Mock.run(flight.liftoff - Mock.now() + Model.LIFTOFF + Model.time(flight.plan.height) + 0.2)
	end
	return flight, Mock.received(player, "result")
end
local function rootOf(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

section("everything in the configs is drawn")
do
	local ModelInfo = ctx.require(shared.ModelInfo)
	local function drawn(name, what)
		if not ModelInfo[name] or not Mock.services.ServerStorage.Models:FindFirstChild(name) then
			check(`model {name} of {what}`, false)
		end
	end
	for _, world in Worlds.List do
		if world.id ~= "Earth" then
			drawn("Planet" .. world.id, world.id)
		end
		for _, thing in world.things or {} do
			drawn(thing, world.id)
		end
	end
	for _, list in { Eggs.List, Pets.List } do
		for _, item in list do
			drawn(item.model, item.id)
		end
	end
	for _, pet in Pets.Guardian do
		drawn(pet.model, pet.id)
	end
	for _, rocket in Rockets.List do
		drawn(rocket.id, "the shop")
	end
end

section("join, profile and base")
local ann = Mock.addPlayer(101, "Ann")
Mock.run(2)
local data = Data.get(ann)
check("profile is loaded", data ~= nil)
if not data then
	print(table.concat(Mock.errors, "\n"), table.concat(Mock.warnings, "\n"))
	process.exit(1)
end
check("profile was pushed", Mock.received(ann, "profile") ~= nil)
check("character spawned", rootOf(ann) ~= nil)
check("starter rocket", data.rockets.StarterRocket and ann:GetAttribute("Rocket") == "StarterRocket")
local base = nil
for _, b in Mock.services.Workspace.Map.PersonalBases:GetChildren() do
	if b:GetAttribute("Owner") == 101 then
		base = b
	end
end
check("base assigned", base ~= nil)
check("spawned on the own base", (rootOf(ann).Position - base.Spawn.Position).Magnitude < 10)

section("launch")
local ok, err = Mock.request(ann, "launch")
check("launch accepted from any place", ok, err)
local info = err
check("the first flight has no surprises", math.abs(info.plan.height - Stats.flight(data).height) < 0.01 and #info.plan.boosts == 0 and info.plan.egg == "Earth1")
check("starts from the own pad", (info.pad.Position - base.Pad.Position).Magnitude < 0.01)
check("stands in front of the rocket", (rootOf(ann).Position - base.Pad.Position).Magnitude < 32, (rootOf(ann).Position - base.Pad.Position).Magnitude)
Mock.run(0.6)
check("second launch refused", select(2, Mock.request(ann, "launch")) == "flying")
check("anchored in flight", rootOf(ann).Anchored == true)
check("teleport refused in flight", not (Mock.request(ann, "travel", "Earth")))
check("no skipping before the lift-off", not (Mock.request(ann, "skip")))
Mock.run(info.liftoff - Mock.now() + Model.LIFTOFF + Model.time(info.plan.height) - 0.3)
check("the flight takes its time", Mock.received(ann, "result") == nil)
Mock.run(0.6)
local result = Mock.received(ann, "result")
check("result received", result ~= nil and result.height == info.plan.height and result.record == true)
check("one egg in the nest", data.eggs.Earth1 == 1 and count(data.eggs) == 1)
check("everybody sees the egg", base:GetAttribute("Eggs") == '["Earth1"]', base:GetAttribute("Eggs"))
check("research points, no coins", data.rp == 1 and data.coins == 0, data.rp)
check("character released", rootOf(ann).Anchored == false and not ann:GetAttribute("Flying"))
check("launch counted", data.stats.launches == 1 and data.stats.bestDistance > 300 and ann.leaderstats["Best, m"].Value == math.floor(data.stats.bestDistance))
print(string.format("    first flight: %d m, %.1f s, %s", result.height, Model.time(result.height), result.egg))

section("flights and what they bring")
local flight = nil
flight, result = fly(ann, true)
check("skipping brings the same egg", result and result.egg == flight.plan.egg and data.stats.launches == 2)
Mock.run(20)
check("a skipped flight does not end twice", data.stats.launches == 2)
check("skipping without a flight", not (Mock.request(ann, "skip")))
local lowest, highest, boosted, twins = math.huge, 0, 0, 0
local usual = Stats.flight(data).height
data.upgrades.twin = 20
for _ = 1, 150 do
	flight, result = fly(ann, true)
	lowest, highest = math.min(lowest, flight.plan.height), math.max(highest, flight.plan.height)
	boosted += if #flight.plan.boosts > 0 then 1 else 0
	twins += if flight.plan.eggs == 2 then 1 else 0
end
data.upgrades.twin = nil
check("heights stay in their limits", lowest >= usual * 0.92 and highest <= usual * 1.08 * 1.25 ^ 2, lowest / usual .. " .. " .. highest / usual)
check("boosts as often as promised", math.abs(boosted / 150 - GameConfig.BOOSTS[1]) < 0.12, boosted / 150)
check("second eggs as often as promised", math.abs(twins / 150 - 0.4) < 0.12, twins / 150)
check("eggs of a flight are counted", data.stats.eggs == 152 + twins and data.stats.boosts >= boosted, data.stats.eggs)
data.eggs = { Earth1 = 1 }

section("the way of every flight")
do
	-- Every plan gives a way that only leads upwards and ends at the drawn height.
	local rng = ctx.env.Random.new(5)
	local bad = 0
	for i = 1, 3000 do
		local height = 10 ^ rng:NextNumber(2, 7.6)
		local curve = Model.curve({ height = height, boosts = if i % 3 == 0 then { 0.3, 0.62 } else {}, egg = "Earth1", eggs = 1, seed = i })
		local last = -1
		for _, point in curve.points do
			if not (point.s > last and point.speed > 0 and point.levels >= 0) then
				bad += 1
				break
			end
			last = point.s
		end
		if math.abs(Model.height(curve.points[#curve.points].levels) / height - 1) > 1e-6 then
			bad += 1
		end
	end
	check("3000 flights without a gap", bad == 0, bad)
end

section("shop")
data.coins = 0
Data.mark(ann, "coins")
ok, err = Mock.request(ann, "buyRocket", "MiniExplorer")
check("no money, no rocket", not ok and err == "noCoins" and not data.rockets.MiniExplorer)
data.coins = 9000
Mock.run(0.5)
ok, err = Mock.request(ann, "buyRocket", "MiniExplorer")
check("rocket bought", ok and data.rockets.MiniExplorer and data.coins == 9000 - Rockets.ById.MiniExplorer.price, err)
check("equipped after purchase", data.rocket == "MiniExplorer")
Mock.run(0.5)
ok, err = Mock.request(ann, "buyRocket", "MiniExplorer")
check("cannot buy twice", not ok and err == "owned")
Mock.run(0.5)
check("unknown rocket", not (Mock.request(ann, "buyRocket", "Hack")))
Mock.run(0.5)
check("wrong argument types", not (Mock.request(ann, "buyRocket", { 1 })) and not (Mock.request(ann, "buyRocket")))
data.coins = 1e13
Mock.run(0.5)
ok, err = Mock.request(ann, "buyRocket", "DarkMatter")
check("rebirth requirement", not ok and err == "needRebirth")
local before = Stats.flight(data)
Mock.run(0.2)
check("upgrade bought", (Mock.request(ann, "buyUpgrade", "speed")))
check("upgrade changes the flight", Stats.flight(data).speed > before.speed)
Mock.run(0.2)
for _ = 1, 60 do
	Mock.request(ann, "buyUpgrade", "luck")
	Mock.run(0.1)
end
check("upgrade is capped", data.upgrades.luck == 20, data.upgrades.luck)
data.upgrades.luck = nil

section("worlds, relics, trials")
ok, err = Mock.request(ann, "travel", "Moon")
check("locked planet", not ok and err == "worldLocked")
data.stats.bestDistance = 350
local gemsBefore = data.gems
data.rockets.ThunderX, data.rocket = true, "ThunderX"
flight, result = fly(ann)
check("a flight opens the Moon", data.worlds.Moon and not data.worlds.Mars and #result.worlds == 1 and result.worlds[1] == "Moon", result and #result.worlds)
check("gems for every new level", data.gems - gemsBefore == (Eggs.ById[result.egg].index - 1) * GameConfig.LEVEL_GEMS and result.newLevel, data.gems - gemsBefore)
check("and coins", result.reward.coins >= 10 and not result.final, result.reward.coins)
check("the egg of the highest level", Eggs.at(flight.plan.height).id == result.egg and Eggs.ById[result.egg].world == "Moon", result.egg)
check("research points grow with the worlds", result.reward.rp == 2, result.reward.rp)
data.rockets.Creator, data.rocket = true, "Creator"
flight, result = fly(ann)
check("one flight can open many worlds", count(data.worlds) == #Worlds.List and #result.worlds == #Worlds.List - 2, count(data.worlds))
check("the last level is the end of the story", result.final == true)
check(
	"no gems for old levels",
	(function()
		gemsBefore = data.gems
		data.stats.bestDistance = 1e26
		local _, again = fly(ann, true)
		return again and again.reward.gems == 0 and data.gems == gemsBefore and not again.newLevel and not again.record and not again.final
	end)()
)
for _, world in Worlds.List do
	if world.id ~= "Earth" then
		Mock.run(1.1)
		ok, err = Mock.request(ann, "travel", world.id)
		check("travel to " .. world.id, ok and ann:GetAttribute("World") == world.id, err)
		check("arrived at " .. world.id, (rootOf(ann).Position - world.center).Magnitude < 120)
		Mock.run(1.1)
		check("home from " .. world.id, (Mock.request(ann, "goToPad")) and ann:GetAttribute("World") == "Earth" and (rootOf(ann).Position - base.Pad.Position).Magnitude < 32)
	end
end
Mock.run(1.1)
Mock.request(ann, "travel", "Mars")
flight = fly(ann, true)
check("the button brings home from a planet", flight and (flight.pad.Position - base.Pad.Position).Magnitude < 0.01 and ann:GetAttribute("World") == "Earth")
local port = Mock.services.Workspace.Map.SharedSpaceport
rootOf(ann).CFrame = port.Pads.Pad3.CFrame * roblox.CFrame.new(0, 0, -25)
flight = fly(ann, true)
check("a pad of the spaceport works too", flight and (flight.pad.Position - port.Pads.Pad3.Position).Magnitude < 0.01)
local relicCount = 0
for _, world in Worlds.List do
	local folder = if world.id == "Earth" then Mock.services.Workspace.Map.SharedSpaceport else Mock.services.Workspace.Map.Worlds[world.id]
	for i = 1, Worlds.RELICS_PER_WORLD do
		local relic = folder.Relics:FindFirstChild(tostring(i))
		check("relic exists " .. world.id .. i, relic ~= nil)
		rootOf(ann).CFrame = relic.CFrame
		Mock.run(0.4)
		if Mock.request(ann, "relic", world.id .. "_" .. i) then
			relicCount += 1
		end
	end
end
check("all relics collected", relicCount == #Worlds.List * 5, relicCount)
Mock.run(0.4)
ok, err = Mock.request(ann, "relic", "Moon_1")
check("relic only once", not ok and err == "owned")
for _, world in Worlds.List do
	local id = world.id
	if not world.trial then
		continue
	end
	local trial = Mock.services.Workspace.Map.Worlds[id].Trial
	rootOf(ann).CFrame = trial["0"].CFrame
	Mock.run(1.2)
	Mock.clearInbox(ann)
	ok, err = Mock.request(ann, "trial", id)
	check("trial starts " .. id, ok, err)
	local length, last = 0, trial["0"].Position
	for i = 1, #trial:GetChildren() - 1 do
		local segment = (trial[tostring(i)].Position - last).Magnitude
		length += segment
		last = trial[tostring(i)].Position
		rootOf(ann).CFrame = trial[tostring(i)].CFrame
		if id == "Mars" and i == 1 then
			Mock.run(0.3)
			check("teleporting through a trial does not count", Mock.received(ann, "trialPoint") == nil)
		end
		Mock.run(segment / 24)
	end
	local reward = Mock.received(ann, "trialEnd")
	check("trial reward " .. id, reward and reward.gems == Worlds.ById[id].trial.gems)
	print(string.format("    trial %s: %d studs, needs %.0f s at speed 24, limit %d s", id, length, length / 24, Worlds.ById[id].trial.time))
	Mock.run(0.5)
	check("trial cooldown " .. id, select(2, Mock.request(ann, "trial", id)) == "cooldown")
	Mock.run(61)
	check("trial is possible " .. id, length / 24 < Worlds.ById[id].trial.time * 0.9)
end

section("eggs")
data.eggs, data.pets, data.found, data.coins, data.rocket = {}, {}, {}, 0, "StarterRocket"
check("travel to Earth ends on the own base", (Mock.request(ann, "travel", "Earth")) and (rootOf(ann).Position - base.Spawn.Position).Magnitude < 10)
check("no egg, no pet", select(2, Mock.request(ann, "hatch", "Earth1")) == "noEgg")
Mock.run(0.6)
check("unknown egg", select(2, Mock.request(ann, "hatch", "Sun9")) == "badRequest")
data.eggs.Earth3, data.stats.petsHatched = 2, 0
Mock.run(0.6)
ok, err = Mock.request(ann, "hatch", "Earth3")
check("an egg becomes a pet", ok and Pets.ById[err.pet].world == "Earth" and data.pets[err.uid] == err.pet and err.new and data.found[err.pet] and data.eggs.Earth3 == 1, err)
check("too fast", select(2, Mock.request(ann, "hatch", "Earth3")) == "busy")
Mock.run(0.6)
Mock.request(ann, "hatch", "Earth3")
check("the nest is empty", data.eggs.Earth3 == nil and data.stats.petsHatched == 2 and base:GetAttribute("Eggs") == "[]")
-- the chances that the player is shown are the real ones
local seen, tries = {}, 1500
local charmed, kinds, matching = 0, {}, true
data.eggs.Moon5 = tries
for _ = 1, tries do
	Mock.run(0.5)
	local opened, answer = Mock.request(ann, "hatch", "Moon5")
	if opened then
		seen[answer.pet] = (seen[answer.pet] or 0) + 1
		if answer.enchant then
			charmed += 1
			kinds[answer.enchant] = (kinds[answer.enchant] or 0) + 1
			matching = matching and data.enchants[answer.uid] == answer.enchant
		end
		data.pets, data.enchants = {}, {}
	end
end
local function fair(name, times, total, chance)
	local share = times / total * 100
	check(name, math.abs(share - chance) < 4.5 * math.sqrt(chance * (100 - chance) / total) + 0.1, string.format("%.1f %% instead of %.1f %%", share, chance))
end
fair("every fifth pet is enchanted", charmed, tries, Enchants.HATCH_CHANCE * 100)
check("the enchantment belongs to the pet", matching and data.stats.enchants == 0)
for _, entry in Eggs.chances(Eggs.ById.Moon5, Stats.luck(data)) do
	fair("chance of " .. entry.pet.id, seen[entry.pet.id] or 0, tries, entry.chance)
end
data.eggs.Earth1, data.pets, data.enchants = 5, {}, {}
for i = 1, GameConfig.MAX_PETS do
	data.pets["x" .. i] = "StoneGolem"
end
Mock.run(0.6)
check("the bag has a limit", select(2, Mock.request(ann, "hatch", "Earth1")) == "petsFull" and data.eggs.Earth1 == 5)

section("pets in the yard")
data.eggs, data.coins, data.found, data.yard = {}, 0, { StoneGolem = true, MoonBeetle = true, Stormhorn = true }, {}
data.enchants, data.guardians, data.boost = {}, {}, 0
for id in data.worlds do
	data.guardians[id] = true
end
data.pets = { a = "StoneGolem", b = "MoonBeetle", c = "Stormhorn", d = "StoneGolem", e = "StoneGolem", f = "StoneGolem", g = "MoonBeetle" }
local function near(a, b)
	return math.abs(a - b) <= 1 + b * 0.01
end
local function inYard(uid)
	return Income.inYard(data, uid)
end
local HttpDecode = Mock.services.HttpService
-- What the balance grows by in this time; the event with double income is taken out.
local function earned(seconds)
	local before = data.coins
	local usual = 0
	for _ = 1, seconds do
		usual += Income.perSecond(data)
		Mock.run(1)
	end
	return data.coins - before, usual
end
check("four places at first", Stats.places(data) == 4)
ok, err = Mock.request(ann, "placePet", "a", false)
check("a pet moves into the yard", ok and data.yard[1] == "a" and #data.yard == 1, err)
check("everybody sees the pet", base:GetAttribute("Pets") == '{"a":"StoneGolem"}', base:GetAttribute("Pets"))
Mock.run(0.2)
check("no pet of others", not (Mock.request(ann, "placePet", "zzz", false)))
Mock.run(0.2)
check("not twice", not (Mock.request(ann, "placePet", "a", true)) and #data.yard == 1)
data.coins = 0
local got, usual = earned(20)
check("coins come to the balance every second", got > 0 and near(got, usual), `{got} instead of {usual}`)
Mock.run(1)
check("nobody has to collect", data.coins > got and not (Mock.request(ann, "collect", "")))
for uid in { b = 1, c = 1, d = 1 } do
	Mock.run(0.2)
	Mock.request(ann, "placePet", uid, false)
end
check("the yard is full", #data.yard == 4 and Income.room(data) == 0)
Mock.run(0.2)
check("no room without asking", select(2, Mock.request(ann, "placePet", "g", false)) == "yardFull" and not inYard("g"))
Mock.run(0.2)
check("a weaker pet does not push out others", select(2, Mock.request(ann, "placePet", "e", true)) == "yardFull")
Mock.run(0.2)
ok, err = Mock.request(ann, "placePet", "g", true)
check("a better pet takes the place of the weakest one", ok and inYard("g") and inYard("b") and #data.yard == 4 and not (inYard("a") and inYard("d")), err)
Mock.run(0.3)
check("a pet in the yard is not sold", select(2, Mock.request(ann, "sellPet", "b")) == "petPlaced")
data.yard = {}
Mock.run(0.2)
had = data.coins
local worth = Stats.sellPrice(data, "e")
data.enchants.e = "Shadow"
check("an enchanted pet costs more", math.abs(Stats.sellPrice(data, "e") - worth * 2) <= 1, Stats.sellPrice(data, "e"))
worth = Stats.sellPrice(data, "e")
ok, err = Mock.request(ann, "sellPet", "e")
check("a pet is sold with its enchantment", ok and data.coins == had + worth and data.pets.e == nil and data.enchants.e == nil and err == worth, err)
Mock.run(0.2)
check("and not twice", not (Mock.request(ann, "sellPet", "e")))
data.yard = { "b", "c", "d", "g" }
Mock.run(0.2)
check("a pet follows", (Mock.request(ann, "companion", "f")) and ann:GetAttribute("Companion") == "StoneGolem")
Mock.run(0.6)
ok, err = Mock.request(ann, "sellSpare")
check("spare pets are sold, not the one that follows", ok and err.count == 1 and data.pets.f ~= nil and count(data.pets) == 5, ok and err.count or err)
Mock.run(0.2)
check("back to the bag", (Mock.request(ann, "putAway", "b")) and not inYard("b") and #data.yard == 3)
Mock.run(0.6)
check("with a free place nothing is spare", select(2, Mock.request(ann, "sellSpare")) == "yardFree")
Mock.run(0.6)
data.pets.h, data.pets.i = "EmeraldDragon", "EmeraldDragon"
check("the best ones go to the yard", (Mock.request(ann, "placeBest")) and inYard("h") and inYard("i") and inYard("c") and #data.yard == 4)
-- one more place for coins
data.coins = Base.extraPrice(0) - 1
data.yard = {}
Mock.run(0.3)
check("a place costs coins", select(2, Mock.request(ann, "buyPlace")) == "noCoins" and Stats.places(data) == 4)
data.coins = Base.extraPrice(0) + 7
Mock.run(0.3)
check("one more place", (Mock.request(ann, "buyPlace")) and Stats.places(data) == 5 and data.coins == 7, data.coins)
data.coins = 1e13
for _ = 1, Base.EXTRA do
	Mock.run(0.3)
	Mock.request(ann, "buyPlace")
end
check("up to ten of them", data.base.extra == Base.EXTRA and select(2, Mock.request(ann, "buyPlace")) ~= nil and Stats.places(data) == 14)
data.base.extra = 0
data.yard = { "h", "i", "c", "b" }

section("guardians")
do
	local before = count(data.pets)
	data.guardians.Moon = nil
	local flown, landed
	local worlds = data.worlds
	data.stats.bestDistance, data.worlds, data.rocket = 100, { Earth = true }, "SpaceRunner"
	flown, landed = fly(ann)
	local uid = landed and landed.guardians and landed.guardians[1]
	check("a new world gives its guardian", flown and uid and data.pets[uid] == "MoonGuardian" and count(data.pets) == before + 1, uid)
	check("it goes to work at once", uid and inYard(uid) and #data.yard == 4)
	local best = 0
	for other, id in data.pets do
		if not Pets.ById[id].guardian then
			best = math.max(best, Stats.petIncome(data, other))
		end
	end
	check("150 % more than the best other pet", uid and near(Stats.petIncome(data, uid), best * 2.5), Stats.petIncome(data, uid) / best)
	data.pets.z, data.enchants.z = "GalaxyDragon", "Cosmos"
	check("also when a better one comes", near(Stats.petIncome(data, uid), Stats.petIncome(data, "z") * 2.5))
	data.pets.z, data.enchants.z = nil, nil
	Mock.run(0.6)
	Mock.request(ann, "putAway", uid)
	Mock.run(0.6)
	check("it is never sold or enchanted", not (Mock.request(ann, "sellPet", uid)) and not (Mock.request(ann, "enchant", uid)) and data.pets[uid] ~= nil)
	check("it is not in the collection", data.found.MoonGuardian == nil)
	local _, again = fly(ann)
	check("only once", again and (again.guardians == nil or #again.guardians == 0) and count(data.pets) == before + 1)
	data.pets[uid], data.rocket, data.worlds = nil, "StarterRocket", worlds
	data.yard = { "h", "i", "c", "b" }
	data.eggs = {}
end

section("gifts")
do
	local now = Income.now()
	data.gifts.time, data.gifts.since, data.gifts.taken = 0, now, {}
	Mock.run(0.4)
	check("a gift needs time", select(2, Mock.request(ann, "claimGift", 1)) == "tooEarly")
	Mock.run(61)
	data.coins = 0
	local fair_ = Income.usual(data) * 4 * 60
	ok, err = Mock.request(ann, "claimGift", 1)
	check("the first one after a minute", ok and near(err.coins, fair_) and data.gifts.taken["1"] and data.stats.gifts == 1, ok and err.coins or err)
	Mock.run(0.4)
	check("only once", not (Mock.request(ann, "claimGift", 1)) and not (Mock.request(ann, "claimGift", 99)) and not (Mock.request(ann, "claimGift", 0 / 0)))
	data.gifts.time = 5400
	for i = 2, #Gifts.List do
		Mock.run(0.4)
		check("gift " .. i, (Mock.request(ann, "claimGift", i)))
	end
	check("gems, eggs and a boost", next(data.eggs) ~= nil and Income.boost(data) > 600 and near(Income.perSecond(data), Income.usual(data) * 2 * Income.event()))
	check("nothing is left", select(1, Gifts.state(data, Income.now())) == 0 and select(2, Gifts.state(data, Income.now())) == nil)
	data.gifts.day -= 1
	Mock.run(21)
	check("new ones tomorrow", next(data.gifts.taken) == nil and data.gifts.time == 0)
	data.boost, data.eggs = 0, {}
end

section("enchantments")
do
	local plain = Stats.petIncome(data, "h")
	data.gems = Enchants.COST - 1
	Mock.run(0.6)
	check("costs gems", select(2, Mock.request(ann, "enchant", "h")) == "noGems" and data.enchants.h == nil and data.gems == Enchants.COST - 1)
	data.gems = 25
	Mock.run(0.6)
	check("only own pets", not (Mock.request(ann, "enchant", "zzz")) and not (Mock.request(ann, "enchant", 5)) and data.gems == 25)
	Mock.run(0.6)
	ok, err = Mock.request(ann, "enchant", "h")
	local gift = Enchants.ById[err]
	check("a pet is enchanted", ok and gift ~= nil and data.enchants.h == err and data.gems == 15 and data.stats.enchants == 1, err)
	check("it earns more now", near(Stats.petIncome(data, "h"), plain * gift.factor))
	Mock.run(0.2)
	local public = Mock.services.HttpService:JSONDecode(base:GetAttribute("Pets"))
	check("everybody sees the enchantment", public.h == "EmeraldDragon/" .. err, public.h)
	local pet, id = Enchants.split(public.h)
	check(
		"and can read it",
		pet == "EmeraldDragon" and id == err and select("#", Enchants.split("StoneGolem/Nonsense")) == 2 and select(2, Enchants.split("StoneGolem/Nonsense")) == nil
	)
	check("too fast", select(2, Mock.request(ann, "enchant", "h")) == "busy" and data.gems == 15)
	-- the chances of the altar are the real ones, and it always gives something else
	local tries, times, same = 2400, {}, 0
	data.gems, data.enchants.h = tries * Enchants.COST, "Wind"
	for _ = 1, tries do
		Mock.run(0.6)
		data.enchants.h = "Wind"
		local _, got = Mock.request(ann, "enchant", "h")
		times[got] = (times[got] or 0) + 1
		same += if got == "Wind" then 1 else 0
	end
	check("always another one", same == 0 and data.gems < Enchants.COST, `{same} {data.gems}`)
	local total = 0
	for _, entry in Enchants.chances("Wind") do
		total += entry.chance
		if entry.enchant.id ~= "Wind" then
			fair("chance of " .. entry.enchant.id, times[entry.enchant.id] or 0, tries, entry.chance)
		end
	end
	check("the chances make 100 %", math.abs(total - 100) < 0.001, total)
	check(
		"strong ones count for the achievement",
		data.stats.strongEnchants >= (times.Light or 0) + (times.Rainbow or 0) + (times.Cosmos or 0) and data.stats.enchants == tries + 1
	)
	Mock.run(0.3)
	data.pets.f, data.enchants.f = "Stormhorn", "Cosmos"
	Mock.request(ann, "companion", "")
	Mock.run(0.3)
	check("the companion shows it", (Mock.request(ann, "companion", "f")) and ann:GetAttribute("Companion") == "Stormhorn/Cosmos", ann:GetAttribute("Companion"))
	-- The best ones are chosen by what they really earn.
	Mock.run(0.6)
	check("an enchanted pet can be the better one", (Mock.request(ann, "placeBest")) and inYard("f"))
	data.enchants.h, data.enchants.f = nil, nil
end
data.coins = 1e13
local perSecond = Income.perSecond(data)
Mock.run(0.6)
Mock.request(ann, "buyUpgrade", "income")
check("an upgrade raises the income", Income.perSecond(data) > perSecond)
check("the sign shows the income", base:GetAttribute("Income") == math.floor(Income.perSecond(data)))
data.stats.bestDistance = 1e7

section("quests and daily reward")
local gems = data.gems
ok, err = Mock.request(ann, "claimQuest", "Story", "s1")
check("first story quest", ok, err)
Mock.run(0.3)
ok, err = Mock.request(ann, "claimQuest", "Story", "s1")
check("not twice", not ok)
Mock.run(0.3)
ok, err = Mock.request(ann, "claimQuest", "Story", "s4")
check("story order", not ok)
Mock.run(0.3)
ok, err = Mock.request(ann, "claimQuest", "Achievements", "a7")
check("achievement: all relics", ok, err)
check("five daily quests", #data.quests.daily == 5 and Quests.DAILY_COUNT == 5)
do
	local Progress = ctx.require(shared.QuestProgress)
	local quests = data.quests
	local function claim(kind, id)
		Mock.run(0.3)
		return Mock.request(ann, "claimQuest", kind, id)
	end
	-- Contracts: always three different ones, a new one for every one that is done.
	check("three contracts", #quests.contracts == 3 and count({ [quests.contracts[1].kind] = 1, [quests.contracts[2].kind] = 1, [quests.contracts[3].kind] = 1 }) == 3)
	local first = quests.contracts[1]
	first.from = Progress.value(data, Quests.contract(first).stat)
	check("a contract counts from its beginning", select(1, Progress.get(data, "Contracts", Quests.contract(first))) == 0 and not (claim("Contracts", first.id)))
	local paid = 0
	for _ = 1, 40 do
		local entry = quests.contracts[1]
		local quest = Quests.contract(entry)
		data.stats[quest.stat] += quest.goal
		local gemsNow, coinsNow = data.gems, data.coins
		local good, reward = claim("Contracts", entry.id)
		local kinds = {}
		for _, other in quests.contracts do
			kinds[other.kind] = true
		end
		if good and data.gems - gemsNow == quest.reward.gems and data.coins > coinsNow and reward.coins > 0 and count(kinds) == 3 and not kinds[entry.kind] then
			paid += 1
		end
	end
	check("contracts never end", paid == 40 and quests.stats == nil and data.stats.contracts == 40, paid)
	check("a contract is paid once", not (claim("Contracts", first.id)))
	-- The chest of the day.
	check("the chest is closed", not (claim("Daily", "chest")))
	local taken = 0
	for _, entry in table.clone(quests.daily) do
		local quest = Progress.find(data, "Daily", entry.id)
		data.stats[quest.stat] += quest.goal
		taken += if claim("Daily", entry.id) then 1 else 0
	end
	check("quests of the day", taken == 5, taken)
	local egg = Eggs.at(data.stats.bestDistance).id
	local eggs = data.eggs[egg] or 0
	local good, reward = claim("Daily", "chest")
	check("the chest of the day", good and reward.egg == egg and data.eggs[egg] == eggs + Quests.Chest.reward.eggs and quests.chest and not (claim("Daily", "chest")))
	-- The whole story can be played to its end, every reward arrives.
	local ids, steps = {}, 0
	local boost = data.boost
	for _, quest in Quests.Story do
		check("quest is unique " .. quest.id, not ids[quest.id])
		ids[quest.id] = true
	end
	local saved = table.clone(data.stats)
	local worlds, rockets, found, rebirths, yard = data.worlds, data.fleet, data.found, data.rebirths, data.yard
	data.worlds, data.fleet, data.found, data.rebirths, data.yard = {}, {}, {}, 20, table.create(12, "none")
	for i = 1, 100 do
		data.worlds[i], data.fleet[i], data.found[i] = true, true, true
	end
	for stat in { launches = 1, petsHatched = 1, upgradesBought = 1, enchants = 1, contracts = 1, legendaryPets = 1 } do
		data.stats[stat] = 1000
	end
	data.stats.bestDistance = 1e26
	while Quests.Story[quests.story] and steps < 200 do
		steps += 1
		if not (claim("Story", Quests.Story[quests.story].id)) then
			break
		end
	end
	check("the story has an end", quests.story == #Quests.Story + 1 and #Progress.list(data, "Story") == 0, quests.story)
	check("double income as a reward", data.boost > boost + 1000)
	data.worlds, data.fleet, data.found, data.rebirths, data.yard = worlds, rockets, found, rebirths, yard
	for stat, value in saved do
		data.stats[stat] = value
	end
	data.boost = 0
end
check("the opening scene is remembered", not data.intro and (Mock.request(ann, "intro")) and data.intro)
Mock.run(0.6)
ok, err = Mock.request(ann, "claimDaily")
check("daily reward", ok and data.daily.streak == 1, err)
Mock.run(0.6)
check("daily once a day", not (Mock.request(ann, "claimDaily")))
Mock.run(86400 / 60, 1) -- keep the virtual day moving a little
data.daily.day -= 1 -- as if claimed yesterday
Mock.run(0.6)
ok = Mock.request(ann, "claimDaily")
check("streak grows", ok and data.daily.streak == 2, data.daily.streak)

section("base")
data.coins = 1e13
Mock.run(0.6)
ok, err = Mock.request(ann, "buyDecor", "globe")
check("decor needs a base level", not ok and err == "needBaseLevel", err)
for _ = 1, 4 do
	Mock.run(0.6)
	Mock.request(ann, "upgradeBase")
end
check("base level 5", data.base.level == 5 and base:GetAttribute("Level") == 5)
check("eleven places, one more with the research", Stats.places(data) == 11 and (function()
	data.tech.luck2, data.rp = true, 1000
	Mock.run(0.3)
	return (Mock.request(ann, "buyTech", "slot")) and Stats.places(data) == 12
end)())
Mock.run(0.6)
check("decor bought", (Mock.request(ann, "buyDecor", "planter")))
Mock.run(0.6)
check("decor placed", (Mock.request(ann, "placeDecor", "8", "planter")) and base:GetAttribute("Decor") == '{"8":"planter"}', base:GetAttribute("Decor"))
Mock.run(0.6)
check("bad slot", not (Mock.request(ann, "placeDecor", "9", "planter")) and not (Mock.request(ann, "placeDecor", "0", "planter")))

section("second player")
local bob = Mock.addPlayer(202, "Bob")
Mock.run(2)
check("own base", (rootOf(bob).Position - rootOf(ann).Position).Magnitude > 50)
Mock.request(ann, "visitors", false)
Mock.run(1.1)
ok, err = Mock.request(bob, "visit", 101)
check("closed base", not ok and err == "baseClosed", err)
rootOf(bob).CFrame = base.Center.CFrame
Mock.run(2)
check("guest is moved out", (rootOf(bob).Position - base.Center.Position).Magnitude > 100)
Mock.run(0.5)
Mock.request(ann, "visitors", true)
Mock.run(1.1)
check("open base", (Mock.request(bob, "visit", 101)))
-- group launch
local console = Mock.services.Workspace.Map.SharedSpaceport.GroupConsole
rootOf(ann).CFrame = console.CFrame
rootOf(bob).CFrame = console.CFrame
Mock.clearInbox(ann)
Mock.clearInbox(bob)
Mock.run(1.1)
check("join group", (Mock.request(ann, "joinGroup")) and (Mock.request(bob, "joinGroup")))
Mock.run(12.5)
check("both started", Mock.received(ann, "groupStart") ~= nil and Mock.received(bob, "groupStart") ~= nil)
check("different pads", Mock.received(ann, "groupStart").pad ~= Mock.received(bob, "groupStart").pad)
check("higher together", math.abs(Mock.received(bob, "groupStart").plan.height / Stats.flight(Data.get(bob)).height - 1.2) < 0.01)

section("leaving in flight, saving, rejoining")
Mock.run(4)
Data.get(bob).pets.p = "Stormhorn"
Mock.request(bob, "placePet", "p", false)
Mock.removePlayer(bob)
Mock.run(3)
local saved = HttpDecode:JSONDecode(Mock.stores.Profiles_v1.u_202)
check("the egg of the flight is saved", saved and saved.data.stats.launches == 1 and saved.data.eggs.Earth2 == 1, saved and Mock.stores.Profiles_v1.u_202)
check("lock released", saved.lock == nil)
Mock.run(600, 1)
bob = Mock.addPlayer(202, "Bob")
Mock.run(2)
local his = Data.get(bob)
check("progress is back", his and his.stats.launches == 1 and his.eggs.Earth2 == 1)
check("pets worked while he was away", near(bob:GetAttribute("AwayCoins"), Stats.petIncome(his, "p") * 603) and bob:GetAttribute("AwayTime") > 590, bob:GetAttribute("AwayCoins"))

section("a save of the first version")
Mock.stores.Profiles_v1.u_606 = HttpDecode:JSONEncode({
	data = {
		version = 1,
		coins = 124,
		gems = 10,
		rp = 0,
		rockets = { StarterRocket = true },
		rocket = "StarterRocket",
		upgrades = { fuel = 2, power = 4, speed = 2, control = 2, launch = 2, coins = 2 },
		tech = { aero1 = true },
		pets = {},
		nextPet = 1,
		equipped = {},
		worlds = { Earth = true },
		relics = {},
		trials = {},
		rebirths = 0,
		stats = {
			launches = 5,
			bestDistance = 832.9,
			totalDistance = 3000,
			coinsEarned = 3804,
			flightCoins = 700,
			rings = 12,
			upgradesBought = 14,
			petsHatched = 0,
			raceWins = 0,
			meteors = 0,
		},
		quests = { story = 4, day = 1, daily = { { id = "d9", from = 1, claimed = false } }, achievements = { a1 = true } },
		daily = { day = 1, streak = 1 },
		base = { level = 1, slots = {}, owned = {}, visitors = true },
		settings = { music = 0.6, sounds = 0.8, effects = true, shake = true, quality = "auto", lang = "ru" },
	},
})
local old = Mock.addPlayer(606, "Old")
Mock.run(2)
local kept = Data.get(old)
check("coins, gems and records stay", kept and kept.coins == 124 and kept.gems == 10 and kept.stats.bestDistance == 832.9 and kept.stats.launches == 5)
check(
	"levels of the upgrades move over",
	kept.upgrades.fuel == 2
		and kept.upgrades.power == 4
		and kept.upgrades.speed == 2
		and kept.upgrades.luck == 2
		and kept.upgrades.twin == 2
		and kept.upgrades.income == 2
		and count(kept.upgrades) == 6
)
check(
	"new parts are filled in",
	kept.version == 3 and type(kept.eggs) == "table" and type(kept.yard) == "table" and kept.stands == nil and kept.stats.boosts == 0 and kept.companion == ""
)
check("quests start with the egg", kept.quests.story == 2 and #kept.quests.daily == Quests.DAILY_COUNT and kept.quests.daily[1].id ~= "d9")
flight, result = fly(old)
check("and it flies", result and kept.eggs[result.egg] == flight.plan.eggs and Eggs.ById[result.egg].world == "Earth", result and result.egg)
print(string.format("    height of an old player: %d m", Stats.flight(kept).height))
Mock.removePlayer(old)
Mock.run(2)

section("a save of the second version")
do
	local HttpService = Mock.services.HttpService
	local second = HttpService:JSONDecode(HttpService:JSONEncode(Data.get(ann)))
	second.version, second.yard, second.guardians, second.boost, second.gifts, second.seen = 2, nil, nil, nil, nil, nil
	second.base.extra, second.stats.gifts, second.settings.bright = nil, nil, nil
	second.coins, second.rocket, second.worlds, second.companion = 2477, "BlueComet", { Earth = true, Moon = true }, ""
	second.pets, second.enchants = { ["1"] = "StoneGolem", ["2"] = "Thornback", ["3"] = "MoonBeetle", ["4"] = "Treant", ["5"] = "Stormhorn" }, { ["2"] = "Wind", ["5"] = "Frost" }
	second.nextPet = 6
	second.rockets.BlueComet, second.stats.bestDistance = true, 4852
	local at = Income.now()
	second.stands = {
		["1"] = { pet = "5", since = at - 3600, saved = 100 },
		["2"] = { pet = "3", since = at - 3600, saved = 20.5 },
		["4"] = { pet = "2", since = at - 3600, saved = 0 },
	}
	Mock.stores.Profiles_v1.u_707 = HttpService:JSONEncode({ data = second })
	local cat = Mock.addPlayer(707, "Cat")
	Mock.run(2)
	local now = Data.get(cat)
	check("version 3", now and now.version == 3 and now.stands == nil and now.settings.bright == 0.5 and now.base.extra == 0 and now.stats.gifts == 0)
	check("rocket, worlds and enchantments stay", now.rocket == "BlueComet" and now.worlds.Moon and now.enchants["5"] == "Frost" and now.enchants["2"] == "Wind")
	check("the pets of the stands walk in the yard", Income.inYard(now, "5") and Income.inYard(now, "3") and Income.inYard(now, "2"), #now.yard)
	local usual = (Stats.petIncome(now, "5") + Stats.petIncome(now, "3") + Stats.petIncome(now, "2")) * 3600
	check("what the stands had saved is paid", now.coins >= 2477 + 120 + usual * 0.99 and now.coins < 2477 + 120 + usual * 1.1, `{now.coins} {usual}`)
	check(
		"the guardian of the Moon comes",
		now.guardians.Moon and now.pets["6"] == "MoonGuardian" and #now.yard == 4 and cat:GetAttribute("Guardian") == "6",
		cat:GetAttribute("Guardian")
	)
	Mock.removePlayer(cat)
	Mock.run(2)
	-- The profile of a player of the version with 20 worlds, in the middle of the day.
	local third = HttpService:JSONDecode(HttpService:JSONEncode(now))
	third.fleet, third.intro, third.stats.contracts = nil, nil, nil
	third.rockets = { StarterRocket = true, BlueComet = true, ThunderX = true }
	third.quests = {
		story = 10,
		day = math.floor(at / 86400),
		achievements = { a14 = true },
		daily = { { id = "d6", claimed = true, from = 15 }, { id = "d7", claimed = true, from = 0 }, { id = "d5", claimed = false, from = 0 } },
	}
	Mock.stores.Profiles_v1.u_808 = HttpService:JSONEncode({ data = third })
	local dan = Mock.addPlayer(808, "Dan")
	Mock.run(2)
	local later = Data.get(dan)
	check("the fleet knows the rockets from before", later and count(later.fleet) == 3 and later.fleet.ThunderX)
	check(
		"new quests come at once, the story goes on",
		later.quests.story == 10 and #later.quests.daily == 5 and not later.quests.chest and #later.quests.contracts == 3 and later.quests.achievements.a14
	)
	check("the opening scene is shown once", later.intro == false and (Mock.request(dan, "intro")) and later.intro == true)
	Mock.removePlayer(dan)
	Mock.run(2)
end

section("rebirth")
data.coins = 10
ok, err = Mock.request(ann, "rebirth")
check("rebirth costs", not ok and err == "noCoins", err)
data.coins = 1e12
data.rockets.CosmicBeast = true
local income = Stats.incomeFactor(data)
local eggs = count(data.eggs)
Mock.run(2.1)
ok, err = Mock.request(ann, "rebirth")
check("rebirth", ok and data.rebirths == 1 and data.coins == 0, err)
check("coin rockets reset, gem rockets stay", not data.rockets.MiniExplorer and data.rockets.CosmicBeast and data.rocket == "StarterRocket")
check("worlds and pets stay", data.worlds.Golden and next(data.pets) ~= nil)
check("upgrades reset", next(data.upgrades) == nil)
check("eggs and the yard stay", count(data.eggs) == eggs and #data.yard > 0)
check("permanent multiplier", Stats.incomeFactor(data) > income * 0.99, Stats.incomeFactor(data) / income)

section("events")
local seenEvents = {}
local Event = ctx.require(server.Services.EventService)
local meteors = 0
for _ = 1, 900 do
	-- The bag may be half empty at the start, so all four can take almost two rounds.
	if seenEvents.MeteorShower and seenEvents.DoubleCoins and seenEvents.GalaxyPortal and seenEvents.SpaceRace then
		break
	end
	Mock.run(5, 0.5)
	local id = Mock.services.Workspace:GetAttribute("EventId")
	if id and not seenEvents[id] then
		seenEvents[id] = true
		if id == "DoubleCoins" then
			check("double income", Income.event() == 2 and Income.rate(data, "h") == Stats.petIncome(data, "h") * 2)
			data.coins = 0
			local paid, right = earned(10)
			check("paid at once", paid > 0 and near(paid, right), `{paid} {right}`)
			Mock.run(Mock.services.Workspace:GetAttribute("EventEnds") - Mock.now() + 1, 0.5)
			check("over after its end", Income.event() == 1 and Income.perSecond(data) == Income.usual(data))
		elseif id == "MeteorShower" then
			Mock.run(10)
			local objects = Mock.services.Workspace.EventObjects:GetChildren()
			check("meteors fall", #objects > 2, #objects)
			rootOf(ann).CFrame = objects[1].CFrame
			local rp = data.rp
			check("meteor taken", (Mock.request(ann, "pickup", objects[1].Name)) and data.rp > rp)
			check("meteor is gone", not (Mock.request(ann, "pickup", objects[1].Name)))
			ok, err = Mock.request(bob, "pickup", objects[2].Name)
			check("meteor needs distance", ok or err == "tooFar", err)
			meteors += 1
		elseif id == "GalaxyPortal" then
			rootOf(ann).CFrame = Mock.services.Workspace.Map.SharedSpaceport.Portal.CFrame
			Mock.run(1.1)
			ok, err = Mock.request(ann, "enterPortal")
			check("portal works", ok and ann:GetAttribute("World") == "Galaxy", err)
			local orb = Mock.services.Workspace.EventObjects:GetChildren()[3]
			rootOf(ann).CFrame = orb.CFrame
			check("orb for everybody", (Mock.request(ann, "pickup", orb.Name)) and orb.Parent ~= nil)
			check("orb once", not (Mock.request(ann, "pickup", orb.Name)))
		elseif id == "SpaceRace" then
			Event.submitRace(ann, 1.2)
			Event.submitRace(bob, 0.9)
			local wins = data.stats.raceWins
			Mock.run(181, 0.5)
			check("race winner", data.stats.raceWins == wins + 1)
			check("podium", Mock.received(bob, "raceEnd")[1].name == "Ann")
		end
	end
end
-- The portal may be the last event of the loop: wait until it closes.
if ann:GetAttribute("World") == "Galaxy" then
	Mock.run(105, 0.5)
end
check("returned from the portal", ann:GetAttribute("World") == "Earth", ann:GetAttribute("World"))
local n = 0
for _ in seenEvents do
	n += 1
end
check("all four events happened", n == 4, n)

section("leaderboards")
Mock.clearInbox(ann)
Mock.run(130, 1)
local boards = Mock.received(ann, "boards")
check("five boards", boards and boards.Distance and boards.Launches and boards.Coins and boards.Rebirths and boards.Income)
check("sorted, with names", boards.Distance[1].value >= boards.Distance[2].value and boards.Distance[1].name == "Ann")

section("DataStore failures")
Mock.storeFailures = 3
local cat = Mock.addPlayer(303, "Cat")
Mock.run(20)
check("load survives failures", Data.get(cat) ~= nil and Mock.kicked == nil)
Data.get(cat).coins = 777
Mock.storeFailures = 2
Mock.removePlayer(cat)
Mock.run(20)
check("save survives failures", HttpDecode:JSONDecode(Mock.stores.Profiles_v1.u_303).data.coins == 777)
Mock.storeFailures = 100
cat = Mock.addPlayer(303, "Cat")
Mock.run(60)
check("no empty profile when the store is down", Data.get(cat) == nil and Mock.kicked ~= nil)
Mock.storeFailures = 0
check("old save untouched", HttpDecode:JSONDecode(Mock.stores.Profiles_v1.u_303).data.coins == 777)
-- another live server owns the profile
local raw = HttpDecode:JSONDecode(Mock.stores.Profiles_v1.u_303)
raw.lock = { id = "other-server", at = math.floor(1_800_000_000 + Mock.now()) }
Mock.stores.Profiles_v1.u_303 = HttpDecode:JSONEncode(raw)
cat = Mock.addPlayer(303, "Cat")
Mock.run(3)
check("waits for the other server", Data.get(cat) == nil)
raw.lock = nil
raw.data.coins = 888
Mock.stores.Profiles_v1.u_303 = HttpDecode:JSONEncode(raw)
Mock.run(15)
check("gets the fresh data", Data.get(cat) and Data.get(cat).coins == 888)

section("reports of the clients")
local dot = Mock.addPlayer(404, "Dot")
Mock.run(2)
Mock.services.LogService.MessageOut:Fire("Players.Dot.PlayerGui is lost", roblox.Enum.MessageType.MessageError)
check("report is taken", (Mock.request(dot, "report", {
	screen = { 874, 402, "x", 0 / 0 },
	touch = true,
	memory = 900.4,
	fps = { base = { 58.2, 31, 60 }, other = { 1 } },
	steps = { "1 loaded", "3 ready", 5, "9 lost" },
	errors = { string.rep("я", 300), "\255\254" },
	coins = 1e9,
})))
check("only a table", not (Mock.request(dot, "report", "text")))
Mock.removePlayer(dot)
Mock.run(2)
local entry = nil
for _, text in Mock.stores.Reports_v1 or {} do
	entry = HttpDecode:JSONDecode(text)
end
check("report is stored", entry ~= nil)
if entry then
	check("numbers are cleaned", entry.screen[1] == 874 and entry.screen[3] == 0 and entry.screen[4] == 0 and #entry.screen == 5 and entry.memory == 900 and entry.base[1] == 58)
	check("texts are cleaned", #entry.steps == 2 and #entry.errors == 1 and #entry.errors[1] <= 200 and utf8.len(entry.errors[1]) ~= nil, #entry.errors)
	check("nothing else", entry.coins == nil and entry.other == nil)
	check("errors of the server without names", entry.server[1] == "Players.<player>.PlayerGui is lost", entry.server[1])
end

section("more players than bases")
do
	local map, crowd, homeless = Mock.services.Workspace.Map, {}, nil
	for i = 1, #map.PersonalBases:GetChildren() + 1 do
		table.insert(crowd, Mock.addPlayer(900 + i, "Crowd" .. i))
	end
	Mock.run(4)
	for _, someone in crowd do
		local own = false
		for _, b in map.PersonalBases:GetChildren() do
			own = own or b:GetAttribute("Owner") == someone.UserId
		end
		homeless = if own then homeless else someone
	end
	check("somebody has no base", homeless ~= nil)
	check("stands in the spaceport", (rootOf(homeless).Position - map.SharedSpaceport.Arrival.Position).Magnitude < 12)
	check("walks to a pad", (Mock.request(homeless, "goToPad")))
	Mock.run(0.6)
	check("and starts", (Mock.request(homeless, "launch")))
	Mock.run(1)
	for _, someone in crowd do
		Mock.removePlayer(someone)
	end
	Mock.run(3)
end

section("rate limit and shutdown")
local refused = 0
for _ = 1, 100 do
	local answered = { remotes.Request.OnServerInvoke(bob, "refreshQuests") }
	if not answered[1] then
		refused += 1
	end
end
check("spam is refused", refused > 90, refused)
check("unknown action", not (Mock.request(ann, "giveMeMoney", 1e9)))
data.gems = 4242
Mock.task.spawn(Mock.onClose)
Mock.run(10)
check("shutdown saves", HttpDecode:JSONDecode(Mock.stores.Profiles_v1.u_101).data.gems == 4242)

for _, e in Mock.errors do
	failed += 1
	print("  ERROR " .. e)
end
for _, w in Mock.warnings do
	if not string.find(w, "HTTP 500") and not string.find(w, "no free base") then
		print("  warn: " .. w)
	end
end
print(string.format("\n%d passed, %d failed", passed, failed))
process.exit(if failed > 0 then 1 else 0)
