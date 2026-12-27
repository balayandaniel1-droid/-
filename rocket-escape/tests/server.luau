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
local Course = ctx.require(shared.FlightCourse)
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
local function fire(player, ...)
	remotes.Flight.OnServerEvent:Fire(player, ...)
end
local function rootOf(player)
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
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
check("too far from the pad at spawn or allowed distance", ok or err == "tooFar", err)
if not ok then
	Mock.run(1.2)
	check("goToPad", (Mock.request(ann, "goToPad")))
	Mock.run(0.6)
	ok, err = Mock.request(ann, "launch")
end
check("launch accepted", ok, err)
local info = err
check(
	"second launch refused",
	(function()
		Mock.run(0.6)
		local again, why = Mock.request(ann, "launch")
		return not again and why == "flying"
	end)()
)
check("anchored in flight", rootOf(ann).Anchored == true)
check("teleport refused in flight", not (Mock.request(ann, "travel", "Earth")))

-- Honest client: runs the same simulation and touches what it can reach.
local function pilot(player, flight, options)
	options = options or {}
	Mock.run(flight.liftoff - Mock.now() + (options.late or 0))
	fire(player, "timing")
	Mock.run(math.max(0, flight.begin - Mock.now()))
	local quality = Mock.received(player, "timing") or 0
	local state = Model.new(flight.stats, quality)
	local x, y = 0, 0
	local items, chunk = {}, -1
	local taken = 0
	while not state.done do
		Mock.run(Model.DT)
		Model.advance(state)
		while state.s + 400 > (chunk + 1) * Course.CHUNK do
			chunk += 1
			for _, item in Course.chunk(flight.seed, chunk, flight.options) do
				table.insert(items, item)
			end
		end
		local target = nil
		for i = #items, 1, -1 do
			local item = items[i]
			if item.s < state.s - 6 then
				table.remove(items, i)
			elseif item.kind ~= "rock" and (not target or item.s < target.s) then
				target = item
			end
		end
		if target then
			local dx, dy = target.x - x, target.y - y
			local d = math.sqrt(dx * dx + dy * dy)
			local move = math.min(d, flight.stats.control * Model.DT)
			if d > 0 then
				x += dx / d * move
				y += dy / d * move
			end
		end
		for i = #items, 1, -1 do
			local item = items[i]
			local dx, dy = item.x - x, item.y - y
			if math.abs(item.s - state.s) <= 4 and math.sqrt(dx * dx + dy * dy) <= flight.stats.radius + item.r then
				table.remove(items, i)
				Model.apply(state, item.kind)
				taken += 1
				fire(player, "hit", item.id, state.step)
			end
		end
		if options.stopAt and state.step >= options.stopAt then
			return state, taken
		end
	end
	fire(player, "end")
	return state, taken
end
local mine, taken = pilot(ann, info)
Mock.run(3)
local result = Mock.received(ann, "result")
check("result received", result ~= nil)
check("server distance equals client distance", result and math.abs(result.distance - mine.m) < 0.01, result and result.distance .. " vs " .. mine.m)
check("coins were collected", result and result.coins == mine.coins and mine.coins > 10, mine.coins)
check("perfect timing detected", result and result.quality == 1, result and result.quality)
check("money paid once", data.coins == result.reward.coins, data.coins)
check("character released", rootOf(ann).Anchored == false and not ann:GetAttribute("Flying"))
check("launch counted", data.stats.launches == 1 and data.stats.bestDistance > 300, data.stats.bestDistance)
print(string.format("    first flight: %d m, %d items, +%d coins, %.0f s", result.distance, taken, result.reward.coins, result.time))

section("cheating in flight")
Mock.run(3)
Mock.clearInbox(ann)
Mock.request(ann, "goToPad")
Mock.run(1)
local _, cheat = Mock.request(ann, "launch")
Mock.run(cheat.begin - Mock.now() + 0.5)
for id = 0, 3000 do -- everything on the course at once
	fire(ann, "hit", id, 10)
end
fire(ann, "hit", 64, 99999)
fire(ann, "hit", 0 / 0, 5)
fire(ann, "hit", "x", {})
fire(ann, "end")
Mock.run(2)
check("cannot finish early", Mock.received(ann, "result") == nil)
Mock.run(40)
result = Mock.received(ann, "result")
check("flight finishes without the client", result ~= nil)
check("spam gave nothing", result and result.coins == 0 and result.rings == 0, result and result.coins)

section("shop")
data.coins = 0
Data.mark(ann, "coins")
ok, err = Mock.request(ann, "buyRocket", "MiniExplorer")
check("no money, no rocket", not ok and err == "noCoins" and not data.rockets.MiniExplorer)
data.coins = 5000
Mock.run(0.5)
ok, err = Mock.request(ann, "buyRocket", "MiniExplorer")
check("rocket bought", ok and data.rockets.MiniExplorer and data.coins == 5000 - Rockets.ById.MiniExplorer.price, err)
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
	Mock.request(ann, "buyUpgrade", "control")
	Mock.run(0.1)
end
check("upgrade is capped", data.upgrades.control == 20, data.upgrades.control)

section("worlds, relics, trials")
ok, err = Mock.request(ann, "travel", "Moon")
check("locked planet", not ok and err == "worldLocked")
data.stats.bestDistance = 100
ok, err = Mock.request(ann, "openWorld", "Moon")
check("distance requirement", not ok and err == "needDistance", err)
data.stats.bestDistance = 1e7
for _, world in Worlds.List do
	if world.id ~= "Earth" then
		Mock.run(1.1)
		ok, err = Mock.request(ann, "openWorld", world.id)
		check("open " .. world.id, ok, err)
		Mock.run(1.1)
		ok, err = Mock.request(ann, "travel", world.id)
		check("travel to " .. world.id, ok and ann:GetAttribute("World") == world.id, err)
		check("arrived at " .. world.id, (rootOf(ann).Position - world.center).Magnitude < 120)
		Mock.run(1.1)
		check("pad on " .. world.id, (Mock.request(ann, "goToPad")))
	end
end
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
check("30 relics collected", relicCount == 30, relicCount)
Mock.run(0.4)
ok, err = Mock.request(ann, "relic", "Moon_1")
check("relic only once", not ok and err == "owned")
for _, id in { "Mars", "Crystal", "Ice", "Golden" } do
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

section("pets")
data.coins = 1e13
check("travel to Earth ends on the own base", (Mock.request(ann, "travel", "Earth")) and (rootOf(ann).Position - base.Spawn.Position).Magnitude < 10)
local seen = {}
for i = 1, 70 do
	Mock.run(0.9)
	ok, err = Mock.request(ann, "hatch", "Golden")
	if ok then
		seen[err] = (seen[err] or 0) + 1
	end
end
local total = 0
for _ in data.pets do
	total += 1
end
check("pet storage limit", total == 60 and err == "petsFull", total)
check("auto equip fills free slots", #data.equipped == Stats.petSlots(data), #data.equipped)
local spare
for uid in data.pets do
	if not table.find(data.equipped, uid) then
		spare = uid
	end
end
ok, err = Mock.request(ann, "equipPet", spare, true)
check("no extra pets", not ok and err == "slotsFull")
Mock.run(1)
check("equip best", (Mock.request(ann, "equipBest")))
Mock.run(0.2)
ok, err = Mock.request(ann, "releasePet", data.equipped[1])
check("equipped pet is safe", not ok and err == "petEquipped")

section("quests and daily reward")
local gems = data.gems
ok, err = Mock.request(ann, "claimQuest", "Story", "s1")
check("first story quest", ok, err)
Mock.run(0.3)
ok, err = Mock.request(ann, "claimQuest", "Story", "s1")
check("not twice", not ok)
Mock.run(0.3)
ok, err = Mock.request(ann, "claimQuest", "Story", "s3")
check("story order", not ok)
Mock.run(0.3)
ok, err = Mock.request(ann, "claimQuest", "Achievements", "a7")
check("achievement: all relics", ok, err)
check("three daily quests", #data.quests.daily == Quests.DAILY_COUNT)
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
for _ = 1, 3 do
	Mock.run(0.6)
	Mock.request(ann, "upgradeBase")
end
check("base level 4", data.base.level == 4)
Mock.run(0.6)
check("decor bought", (Mock.request(ann, "buyDecor", "planter")))
Mock.run(0.6)
check("decor placed", (Mock.request(ann, "placeDecor", "8", "planter")) and base.Built:FindFirstChild("Planter") ~= nil)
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

section("leaving in flight, saving, rejoining")
Mock.run(12)
local coins = Data.get(bob).coins
Mock.removePlayer(bob)
Mock.run(3)
local HttpDecode = Mock.services.HttpService
local saved = HttpDecode:JSONDecode(Mock.stores.Profiles_v1.u_202)
check("saved on leave", saved and saved.data.stats.launches == 1 and saved.data.coins > coins, saved and saved.data.coins)
check("lock released", saved.lock == nil)
Mock.run(70)
Mock.clearInbox(ann)
bob = Mock.addPlayer(202, "Bob")
Mock.run(2)
check("progress is back", Data.get(bob) and Data.get(bob).stats.launches == 1)

section("rebirth")
data.coins = 10
ok, err = Mock.request(ann, "rebirth")
check("rebirth costs", not ok and err == "noCoins", err)
data.coins = 1e12
data.rockets.CosmicBeast = true
local multiplier = Stats.coinMultiplier(data)
Mock.run(2.1)
ok, err = Mock.request(ann, "rebirth")
check("rebirth", ok and data.rebirths == 1 and data.coins == 0, err)
check("coin rockets reset, gem rockets stay", not data.rockets.MiniExplorer and data.rockets.CosmicBeast and data.rocket == "StarterRocket")
check("worlds and pets stay", data.worlds.Golden and next(data.pets) ~= nil)
check("upgrades reset", next(data.upgrades) == nil)
check("permanent multiplier", Stats.coinMultiplier(data) > multiplier * 0.99)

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
			check("double coins", Event.coinMultiplier() == 2)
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
check("five boards", boards and boards.Distance and boards.Launches and boards.Coins and boards.Rebirths and boards.RareRockets)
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
