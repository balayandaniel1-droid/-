-- lune run tests/client : the real client together with the real server, no engine.
-- RE_SHOTS=<dir> also writes the interface trees that tests/ui/shoot.mjs turns into pictures.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Mock = require("./mock")
local Loader = require("./loader")

local passed, failed = 0, 0
local function check(name, ok, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print("  FAIL  " .. name .. (if detail ~= nil then " -> " .. tostring(detail) else ""))
	end
end
local reported, warned = 0, 0
local function section(name)
	for i = warned + 1, #Mock.warnings do
		check("no warnings", false, Mock.warnings[i])
	end
	warned = #Mock.warnings
	for i = reported + 1, #Mock.errors do
		check("no errors", false, Mock.errors[i])
	end
	reported = #Mock.errors
	print("• " .. name)
end

---------------------------------------------------------------- start
Mock.realTime = true
Mock.boot()
Mock.loadMap()
Mock.loadModels()
local server = Loader.tree("src/server", "Server")
local serverContext = Loader.context(Mock.globals)
Mock.task.spawn(function()
	serverContext.require(server.Main)
end)
Mock.run(1)
local services = Mock.services
local player = Mock.addPlayer(101, "Nova")
local gui = player.PlayerGui
Mock.localPlayer = player
services.Players.LocalPlayer = player
-- width, height, safe area (left, top, right, bottom), touch screen
local PC, TABLET = { 1280, 720, { 0, 0, 0, 0 }, false }, { 1180, 820, { 0, 0, 0, 0 }, true }
local PHONE, SMALL = { 874, 402, { 62, 0, 62, 0 }, true }, { 667, 375, { 0, 0, 0, 0 }, true }
local device = PC
local function screen(size)
	device = size
	Mock.screen = { width = size[1], height = size[2], safe = size[3] }
	-- Buttons of Roblox in the left upper corner.
	services.GuiService.TopbarInset = roblox.Rect.new(size[3][1] + 162, 0, size[1] - size[3][3], 58)
	services.Workspace.CurrentCamera.ViewportSize = roblox.Vector2.new(size[1], size[2])
	for _, item in gui:GetChildren() do
		local changed = rawget(item, "_changed").AbsoluteSize
		if changed then
			changed:Fire()
		end
	end
end
screen(PC)
services.Lighting.Extra = {}
Mock.missing["rbxassetid://12222253"] = true -- one sound that does not load
Mock.side = "client"
Mock.strict = true

local LANGUAGE = process.env.RE_LANG or "ru"
services.LocalizationService.RobloxLocaleId = if LANGUAGE == "ru" then "ru-ru" else "en-us"
local client = Loader.tree("src/client", "Client")
local context = Loader.context(Mock.globals)
Mock.task.spawn(function()
	context.require(client.Main)
end)
section("start")
Mock.run(3)
local loading = 3
while gui:FindFirstChild("Loading") and loading < 25 do
	loading += 0.5
	Mock.run(0.5)
end
check("loading is short", loading < 6, loading)
local Kit = context.require(client.UI.Kit)
local State = context.require(client.Core.State)
local Flight = context.require(client.Flight.Flight)
local Data = serverContext.require(server.Services.DataService)
local data = Data.get(player)
check("profile arrived", State.data ~= nil and State.data.coins == data.coins)
check("loading screen is gone", gui:FindFirstChild("Loading") == nil)
check("a missing sound is noticed", #Mock.warnings == 1 and string.find(Mock.warnings[1], "sound rare did not load") ~= nil, Mock.warnings[1])
table.clear(Mock.warnings)

---------------------------------------------------------------- helpers
local function find(root, name)
	local item = root:FindFirstChild(name, true)
	assert(item, "no element " .. name)
	return item
end
local function shown(item)
	while item and item ~= gui do
		if item:IsA("GuiObject") and item.Visible == false then
			return false
		end
		item = item.Parent
	end
	return item ~= nil
end
local function click(root, name, wait)
	local item = if type(root) == "string" then find(gui:FindFirstChild(root), name) else find(root, name)
	local button = if item:IsA("GuiButton") then item else item:FindFirstChild("Face")
	assert(button, name .. " is not a button")
	button.Activated:Fire()
	Mock.run(wait or 0.4)
end
local function window(name)
	local item = gui.Windows.Root:FindFirstChild(name)
	assert(item, "no window " .. name)
	return item
end
local function mark(...)
	Data.mark(player, ...)
	Mock.run(0.3)
end

local folder = process.env.RE_SHOTS
local plain
function plain(value)
	local kind = typeof(value)
	if kind == "UDim2" then
		return { value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset }
	elseif kind == "UDim" then
		return { value.Scale, value.Offset }
	elseif kind == "Vector2" then
		return { value.X, value.Y }
	elseif kind == "Color3" then
		return { math.round(value.R * 255), math.round(value.G * 255), math.round(value.B * 255) }
	elseif kind == "EnumItem" then
		return value.Name
	elseif kind == "Font" then
		return { family = value.Family, weight = value.Weight.Name, style = value.Style.Name }
	elseif kind == "ColorSequence" or kind == "NumberSequence" then
		local keys = {}
		for i, key in value.Keypoints do
			keys[i] = { key.Time, plain(key.Value) }
		end
		return keys
	elseif kind == "string" or kind == "number" or kind == "boolean" then
		return value
	end
	return nil
end
local pointed -- the element that the hand of the tutorial points at
local function tree(item)
	local node = { class = item.ClassName, props = {}, children = {}, point = item == pointed or nil }
	for key, value in rawget(item, "_props") do
		if key ~= "Parent" then
			node.props[key] = plain(value)
		end
	end
	node.model = item:GetAttribute("Model")
	node.look = item:GetAttribute("Look")
	if item:IsA("ViewportFrame") then
		for _, child in item:GetChildren() do
			if not child:IsA("Model") and not child:IsA("Camera") then
				table.insert(node.children, tree(child))
			end
		end
	else
		for _, child in item:GetChildren() do
			table.insert(node.children, tree(child))
		end
	end
	if #node.children == 0 then
		node.children = nil
	end
	return node
end
-- Every picture in the interface has a thick outline: it is a sticker or stands before its outline plate.
local outlined: { [string]: boolean } = {}
local function pictures(name)
	for _, item in gui:GetDescendants() do
		if item:IsA("ViewportFrame") and item:GetAttribute("Look") ~= "spin" then
			local model = tostring(item:GetAttribute("Model"))
			if outlined[model] == nil then
				outlined[model] = string.sub(model, 1, 7) == "Sticker" or item:FindFirstChild("Edge" .. model) ~= nil
				check(`outline of {item.Name} in {name}`, outlined[model], model)
			end
		end
	end
end
-- Nothing that is missing may be written on the screen.
local function words(name)
	for _, item in gui:GetDescendants() do
		if item:IsA("TextLabel") and (string.find(item.Text, "%f[%w]nil%f[%W]") or string.find(item.Text, "%f[%w]nan%f[%W]") or string.find(item.Text, "{%d}")) then
			check(`text in {name}`, false, `{item.Parent.Parent.Name}.{item.Parent.Name}.{item.Name}: {item.Text}`)
		end
	end
end
local count = 0
local function shot(name, back, target)
	count += 1
	pointed = target and Kit.targets[target]
	pictures(name)
	words(name)
	if folder then
		local screens, blur = {}, 0
		for _, item in services.Lighting:GetChildren() do
			if item:IsA("BlurEffect") then
				blur = item.Size
			end
		end
		for _, item in gui:GetChildren() do
			if item:IsA("ScreenGui") then
				table.insert(screens, tree(item))
			end
		end
		local scene = {
			width = device[1],
			height = device[2],
			safe = device[3],
			topbar = { device[3][1] + 162, 58 },
			jump = device[4] and not player:GetAttribute("Flying"),
			back = back or "earth",
			blur = blur,
			screens = screens,
		}
		fs.writeFile(`{folder}/{string.format("%02d", count)}_{name}.json`, serde.encode("json", scene))
	end
end
---------------------------------------------------------------- first minutes
section("the story begins")
local Cinema = context.require(client.Story.Cinema)
screen(PHONE)
Mock.run(2)
check("the opening scene", Cinema.playing and gui.Cinema:FindFirstChild("Skip", true) ~= nil and not gui.Hud:FindFirstChild("Launch", true).Visible or Cinema.playing)
check("the camera belongs to it", services.Workspace.CurrentCamera.CameraType.Name == "Scriptable" and services.Workspace:FindFirstChild("Cinema") ~= nil)
-- Lets a scene run to its end or skips it.
local function scene(name, pictures, skip)
	local seconds = 0
	while Cinema.playing and seconds < 60 do
		if skip and gui.Cinema:FindFirstChild("Skip", true) then
			click("Cinema", "Skip", 0.2)
		end
		Mock.run(0.5)
		seconds += 0.5
		if pictures and pictures[seconds] then
			shot("phone_scene_" .. pictures[seconds])
		end
	end
	check(`the scene {name} ends`, not Cinema.playing and services.Workspace:FindFirstChild("Cinema") == nil, seconds)
	Mock.run(0.6)
	return seconds
end
local seconds = scene("intro", { [3] = "intro" })
check("the opening scene is short", seconds > 8 and seconds < 35, seconds)
check("and comes only once", data.intro == true and services.Workspace.CurrentCamera.CameraType.Name == "Custom")
section("tutorial and first flight")
Mock.run(0.5)
local Model = context.require(Mock.shared.FlightModel)
local Income = context.require(Mock.shared.Income)
local tutorial = gui:FindFirstChild("Tutorial")
local function bubble()
	return tutorial.Root:FindFirstChild("Tutorial")
end
local function pointer()
	return find(tutorial, "Pointer").Visible
end
local function hud(name)
	return shown(find(gui.Hud, name))
end
check("greeting", bubble() ~= nil)
check("a newcomer sees only LAUNCH", hud("Launch") and not hud("Gifts") and not hud("Egg") and not hud("Pets") and not hud("Upgrades"))
shot("phone_tutorial")
click(tutorial, "Button")
check("hand on the launch button", pointer() and bubble() ~= nil)
shot("phone_tutorial_launch", nil, "Launch")
-- The terminals in front of the rocket disappear for the time of the flight.
local function terminalsHidden()
	local count = 0
	for _, model in services.Workspace.Map.PersonalBases:GetDescendants() do
		if model:IsA("Model") and string.sub(model.Name, 1, 8) == "Terminal" then
			local part = model:FindFirstChildWhichIsA("BasePart")
			count += if rawget(part, "_props").LocalTransparencyModifier == 1 then 1 else 0
		end
	end
	return count
end
click("Hud", "Launch", 1.6)
check("countdown", Flight.phase == "countdown", Flight.phase)
section("countdown")
check("free view of the rocket", terminalsHidden() > 0, terminalsHidden())
check("menu is hidden", not hud("Launch") and bubble() == nil)
shot("phone_countdown", "pad")
local function untilPhase(phase, seconds)
	local limit = os.clock() + seconds
	while Flight.phase ~= phase and os.clock() < limit do
		Mock.run(0.1)
	end
	return Flight.phase == phase
end
check("lift-off", untilPhase("liftoff", 5))
Mock.run(0.5)
shot("phone_liftoff", "pad")
local reached = {}
Flight.reached:connect(function(egg)
	table.insert(reached, egg.id)
end)
check("flight has begun", untilPhase("flight", 5) and Flight.curve ~= nil, Flight.phase)
local function buttons()
	local names = {}
	for _, item in gui:GetDescendants() do
		if item:IsA("GuiButton") and shown(item) then
			table.insert(names, item.Parent.Name)
		end
	end
	return table.concat(names, " ")
end
check("nothing to press at first", buttons() == "", buttons())
do
	-- The height only grows, the camera sees the rocket, the numbers are those of the server.
	local last, rising, seen = -1, true, 0
	local goal = Flight.info.plan.height
	Mock.run(1.5)
	shot("phone_flight", "flight")
	Mock.run(2)
	check("later only Skip", buttons() == "Skip", buttons())
	while Flight.phase == "flight" do
		local point = Flight.point
		if point then
			local height = Model.height(point.levels)
			rising = rising and height >= last - 0.01
			last = height
			seen += 1
		end
		Mock.run(0.1)
	end
	check("only upwards", rising and seen > 20, seen)
	check("height of the plan", math.abs(last - goal) < goal * 0.05, `{last} {goal}`)
end
check("an egg on the way", #reached >= 1, #reached)
check("landing", Flight.phase == "landing", Flight.phase)
Mock.run(1.2)
shot("phone_landing", "land")
check("landed", untilPhase("idle", 6) and data.stats.launches == 1, Flight.phase)
check("the first flight brings an egg", next(data.eggs) ~= nil)
Mock.run(0.3)
check("terminals are back", terminalsHidden() == 0)
check("the camera is free", services.Workspace.CurrentCamera.CameraType.Name == "Custom")
check("results are shown", find(gui.Flight, "Results") ~= nil and not hud("Launch"))
check("hand on the egg", pointer() and bubble() == nil)
Mock.run(1.5)
shot("phone_results", nil, "OpenEgg")

section("first egg")
do
	local egg = next(data.eggs)
	click("Flight", "Open", 0.6)
	check("results are closed", gui.Flight:FindFirstChild("Results", true) == nil)
	check("the egg is being opened", gui.Overlay:FindFirstChild("Hatch", true) ~= nil and not hud("Launch"))
	shot("phone_egg")
	for _ = 1, 3 do
		find(gui.Overlay, "Hatch").Activated:Fire()
		Mock.run(0.1)
	end
	Mock.run(1.6)
	check("the pet is here", next(data.pets) ~= nil and data.eggs[egg] == nil and data.stats.petsHatched == 1)
	check("hand on the base", pointer())
	shot("phone_pet", nil, "PlacePet")
	click("Overlay", "Place", 0.6)
	check("the pet is in the yard", #data.yard == 1 and gui.Overlay:FindFirstChild("Hatch", true) == nil)
	check("the camera shows it", services.Workspace.CurrentCamera.CameraType.Name == "Scriptable")
	Mock.run(4)
	check("the camera comes back", services.Workspace.CurrentCamera.CameraType.Name == "Custom")
end
local base = services.Workspace.Map.PersonalBases:FindFirstChildWhichIsA("Folder")
for _, item in services.Workspace.Map.PersonalBases:GetChildren() do
	if item:GetAttribute("Owner") == player.UserId then
		base = item
	end
end
local cheapest = context.require(Mock.shared.Config.Upgrades).price("power", 0)
if data.coins < cheapest then
	check("the pet earns for the first upgrade", bubble() ~= nil)
	shot("phone_tutorial_earn", nil, "Launch")
end
do
	local before, seconds = data.coins, 6
	Mock.run(seconds)
	check("coins come by themselves", data.coins - before >= math.floor(Income.usual(data) * (seconds - 1)) and data.coins > before, data.coins - before)
	check("same coins as on the server", State.data.coins == data.coins, `{State.data.coins} {data.coins}`)
	check("no button for collecting", gui.Hud:FindFirstChild("Collect", true) == nil)
end
local limit = 0
while data.coins < cheapest and limit < 60 do
	limit += 1
	Mock.run(3)
end
check("next step: upgrade", pointer() and bubble() ~= nil and hud("Upgrades"))
shot("phone_hud", nil, "Upgrades")

section("upgrade")
click("Hud", "Upgrades")
check("window is open", Kit.openWindow() == "Upgrades")
check("hand on the first upgrade", pointer())
shot("phone_tutorial_buy", nil, "BuyUpgrade")
local before = data.coins
click(find(gui.Windows, "power"), "Button", 0.6)
check("bought", data.upgrades.power == 1 and data.coins < before)
check("hand is gone", not pointer())
shot("phone_upgrades")
click("Windows", "Close")
check("last step: fly again", bubble() ~= nil and pointer())
shot("phone_tutorial_again", nil, "Launch")
data.stats.launches = 2
mark("stats")
check("tutorial is over", bubble() == nil and not pointer())

section("the yard")
do
	-- The pets are free: they walk around inside the fence and everybody sees them.
	local Interact = context.require(client.World.Interact)
	local Yard = context.require(client.World.Yard)
	data.pets["400"], data.enchants["400"] = "MoonFang", "Fire"
	mark("pets", "enchants")
	check("a second pet moves in", (Mock.request(player, "placePet", "400", false)) and #data.yard == 2)
	Mock.run(1.5)
	local middle = base.Yard.CFrame
	local function pets()
		local list = {}
		for _, model in services.Workspace.Yards:GetChildren() do
			if model:IsA("Model") and model:GetAttribute("Pet") then
				list[model:GetAttribute("Pet")] = model.PrimaryPart.Position
			end
		end
		return list
	end
	local from, far, inside = pets(), {}, true
	for _ = 1, 40 do
		Mock.run(0.5)
		for uid, position in pets() do
			local at = middle:PointToObjectSpace(position)
			inside = inside and math.abs(at.X) < 22 and math.abs(at.Z) < 22
			far[uid] = math.max(far[uid] or 0, from[uid] and (position - from[uid]).Magnitude or 0)
		end
	end
	local walked = 0
	for _, distance in far do
		walked += if distance > 3 then 1 else 0
	end
	check("both walk around", walked == 2, walked)
	check("and stay in the yard", inside)
	check("the player is at home", not Yard.away())
	data.eggs = { Earth1 = 1 }
	mark("eggs")
	Interact.eggs:fire()
	Mock.run(0.5)
	check("the nest opens an egg", gui.Overlay:FindFirstChild("Hatch", true) ~= nil)
	Mock.run(3)
	local sellable = data.coins
	click("Overlay", "Sell", 0.6)
	check("a pet is sold at once", data.coins > sellable and gui.Overlay:FindFirstChild("Hatch", true) == nil and next(data.eggs) == nil)
end

---------------------------------------------------------------- a rich player sees everything
section("windows on every screen")
data.coins, data.gems, data.rp = 48_600_000, 730, 64
data.stats.bestDistance = 21_000
data.stats.launches = 64
data.stats.totalDistance = 312_000
data.worlds.Moon, data.worlds.Mars = true, true
for _, id in { "MiniExplorer", "BlueComet" } do
	data.rockets[id] = true
end
for id, level in { power = 14, fuel = 9, speed = 20, luck = 5, income = 11 } do
	data.upgrades[id] = level
end
local Tech = context.require(Mock.shared.Config.Tech)
for i, node in Tech.List do
	if node.column <= 2 and i % 3 ~= 0 and (not node.needs or data.tech[node.needs]) then
		data.tech[node.id] = true
	end
end
local PetConfig = context.require(Mock.shared.Config.Pets)
local Enchants = context.require(Mock.shared.Config.Enchants)
data.pets, data.yard, data.found, data.enchants = {}, {}, {}, {}
for i, pet in PetConfig.List do
	if i <= 14 then
		data.pets[tostring(500 + i)] = pet.id
		data.found[pet.id] = true
	end
end
for i, id in { "Fire", "Cosmos", "Storm", "Frost", "Shadow", "Rainbow" } do
	data.enchants[tostring(502 + i * 2)] = id
end
data.yard = { "514", "513", "512", "511" }
data.companion = "507"
data.eggs = { Earth1 = 3, Moon2 = 1, Mars1 = 2 }
data.base.level = 2
mark("coins", "gems", "rp", "stats", "worlds", "rockets", "upgrades", "tech", "pets", "enchants", "yard", "found", "companion", "eggs", "base")
local bob = Mock.addPlayer(202, "Bob")
Mock.run(2)
local Board = context.require(client.UI.Windows.Leaderboard)
local boards = {}
for i, board in Board.list do
	boards[board.id] = {}
	for place = 1, 10 do
		boards[board.id][place] =
			{ user = if place == 4 then 101 else 900 + place, name = if place == 4 then "Nova" else "Player" .. place * 37, value = math.floor(9e6 / place ^ (1 + i / 5)) }
	end
end
services.ReplicatedStorage.Remotes.Push:FireClient(player, "boards", boards)

local WINDOWS = {
	{ "Rockets", { "Shop", "Hangar" } },
	{ "Upgrades", { "Upgrades", "Research", "Rebirth" } },
	{ "Pets", { "Pets", "Eggs", "Enchant", "Found" } },
	{ "Quests", { "Story", "Contracts", "Daily", "Achievements" } },
	{ "Worlds", { "Worlds" } },
	{ "Daily", { "Gifts", "Daily" } },
	{ "Events", { "Events" } },
	{ "Leaderboard", { "Leaderboard" } },
	{ "Base", { "Base", "Guests" } },
	{ "Settings", { "Settings" } },
}
for _, entry in { { "pc", PC }, { "phone", PHONE }, { "small", SMALL }, { "tablet", TABLET } } do
	local kind = entry[1]
	screen(entry[2])
	Mock.run(0.5)
	shot(kind .. "_menu")
	for _, entry in WINDOWS do
		for _, tab in entry[2] do
			Kit.open(entry[1], tab)
			Mock.run(0.5)
			check(`{kind} {entry[1]}/{tab}`, shown(find(window(entry[1]).Body, tab)))
			shot(`{kind}_{entry[1]}_{tab}`)
		end
	end
	Kit.close()
	Mock.run(0.4)
end

---------------------------------------------------------------- purchases through the interface
section("pets and purchases through the interface")
screen(PC)
Mock.run(0.5)
Kit.open("Worlds")
Mock.run(0.3)
click(find(window("Worlds"), "Mars"), "Button", 1)
check("travel to Mars", player:GetAttribute("World") == "Mars" and Kit.openWindow() == nil, player:GetAttribute("World"))
shot("pc_mars", "mars")
local function size(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end
do
	Kit.open("Pets", "Pets")
	Mock.run(0.5)
	local page = find(window("Pets").Body, "Pets")
	local places = context.require(Mock.shared.Stats).places(data)
	click(page, "placeBest", 0.6)
	check("all places are taken by the best", #data.yard == places, `{#data.yard} {places}`)
	-- A pet of the yard cannot be sold; the one in the bag can.
	local uid = data.yard[1]
	click(page, uid)
	click(page, "Sell", 0.5)
	check("a working pet is not sold", data.pets[uid] ~= nil)
	click(page, "Place", 0.6)
	check("back to the bag", not Income.inYard(data, uid))
	click(page, "Walk", 0.6)
	check("walks with the player", data.companion == uid and player:GetAttribute("Companion") == Enchants.join(data.pets[uid], data.enchants[uid]))
	click(page, "Place", 0.6)
	check("in the yard again", Income.inYard(data, uid) and data.companion ~= uid)
	-- Cheap pets are sold at once, a dear one only after a question.
	local cheap, dear = nil, nil
	for id, pet in data.pets do
		local info = PetConfig.ById[pet]
		if not Income.inYard(data, id) then
			if info.rank >= 4 then
				dear = id
			elseif not data.enchants[id] then
				cheap = id
			end
		end
	end
	local coins = data.coins
	click(page, cheap)
	click(page, "Sell", 0.6)
	check("sold", data.pets[cheap] == nil and data.coins > coins)
	if dear then
		click(page, dear)
		click(page, "Sell", 0.6)
		check("asks about a dear pet", gui.Overlay:FindFirstChild("Confirm", true) ~= nil and data.pets[dear] ~= nil)
		shot("pc_sell")
		for _, item in find(gui.Overlay, "Box").Body:GetChildren() do
			if item.Name == "Button" and item.Position.X.Scale > 0 then
				item.Face.Activated:Fire()
			end
		end
		Mock.run(0.6)
		check("sold after the answer", data.pets[dear] == nil)
	end
	-- The altar: the wand of the bag leads there with this pet.
	uid = data.yard[1]
	data.enchants[uid], data.gems = nil, 25
	mark("enchants", "gems")
	Mock.run(0.4)
	click(page, uid)
	click(page, "Enchant", 0.5)
	local altar = find(window("Pets").Body, "Enchant")
	check("the page of the altar opens", shown(altar) and altar:FindFirstChild("Cosmos") ~= nil)
	click(find(altar, "Detail"), "Enchant", 0.6)
	check("the light runs", gui.Overlay:FindFirstChild("Roulette", true) ~= nil and data.enchants[uid] ~= nil and data.gems == 15)
	shot("pc_enchant")
	Mock.run(6)
	check("the result is shown", gui.Overlay:FindFirstChild("Roulette", true) == nil and gui.Overlay:FindFirstChild("Again", true) ~= nil)
	shot("pc_enchanted")
	data.enchants[uid] = "Rainbow"
	mark("enchants")
	click("Overlay", "Again", 0.6)
	check("a strong enchantment is replaced only after a question", gui.Overlay:FindFirstChild("Confirm", true) ~= nil and data.enchants[uid] == "Rainbow" and data.gems == 15)
	shot("pc_enchant_ask")
	for _, item in find(gui.Overlay, "Box").Body:GetChildren() do
		if item.Name == "Button" and item.Position.X.Scale == 0 then
			item.Face.Activated:Fire()
		end
	end
	Mock.run(0.6)
	check("nothing happened after no", data.enchants[uid] == "Rainbow" and data.gems == 15 and gui.Overlay:FindFirstChild("Confirm", true) == nil)
	data.enchants[uid], data.gems = nil, 5
	mark("enchants", "gems")
	click(find(altar, "Detail"), "Enchant", 0.6)
	check("too few gems", data.enchants[uid] == nil and data.gems == 5 and gui.Overlay:FindFirstChild("Enchant", true) == nil)
	data.gems = 730
	mark("gems")
	Kit.open("Pets", "Pets")
	Mock.run(0.4)
	for i = 1, 5 do
		data.pets[tostring(600 + i)] = "StoneGolem"
	end
	mark("pets")
	Mock.run(0.5)
	click(page, "sellSpare", 0.6)
	check("spare pets are sold", data.pets["605"] == nil and data.pets["604"] == nil)
	-- Eggs.
	Kit.open("Pets", "Eggs")
	Mock.run(0.5)
	local eggs = find(window("Pets").Body, "Eggs")
	click(eggs, "Moon2")
	click(eggs, "Open", 0.8)
	check("the chosen egg is opened", data.eggs.Moon2 == nil and gui.Overlay:FindFirstChild("Hatch", true) ~= nil and Kit.openWindow() == nil)
	Mock.run(3)
	shot("pc_pet")
	click("Overlay", "More", 1)
	check("the next egg follows", gui.Overlay:FindFirstChild("Hatch", true) ~= nil and (data.eggs.Mars1 or 0) == 1)
	Mock.run(3)
	click("Overlay", "Keep", 0.6)
	check("the pet is in the bag", gui.Overlay:FindFirstChild("Hatch", true) == nil and hud("Launch"))
	click("Hud", "Egg", 1)
	check("the button of the menu opens the best egg", data.eggs.Mars1 == nil and gui.Overlay:FindFirstChild("Hatch", true) ~= nil)
	Mock.run(3)
	click("Overlay", "Keep", 0.6)
	-- Something rare has its own scene; taps make it shorter.
	local ServerEggs = serverContext.require(Mock.shared.Config.Eggs)
	local chances = ServerEggs.chances
	for turn, id in { "EmeraldDragon", "DragonEmperor" } do
		ServerEggs.chances = function()
			return { { pet = PetConfig.ById[id], chance = 100 } }
		end
		data.eggs = { Earth5 = 1 }
		mark("eggs")
		click("Hud", "Egg", 1)
		check("a rare pet has a scene " .. id, Cinema.playing and gui.Overlay:FindFirstChild("Hatch", true) == nil and not hud("Launch"))
		local time = 0
		while not gui.Overlay:FindFirstChild("Hatch", true) and time < 30 do
			if turn == 2 then
				click("Cinema", "Tap", 0)
			end
			Mock.run(0.25)
			time += 0.25
		end
		check(
			"then its card is shown " .. id,
			Cinema.playing and gui.Overlay:FindFirstChild("Hatch", true) ~= nil and (turn == 1 and time > 3 and time < 14 or turn == 2 and time < 3),
			time
		)
		Mock.run(1)
		shot("pc_drop" .. turn, "space")
		click("Overlay", "Keep", 1.5)
		check("and the game goes on " .. id, not Cinema.playing and hud("Launch") and services.Workspace.CurrentCamera.CameraType.Name == "Custom")
	end
	ServerEggs.chances = chances
	-- A quest that is done is announced, a contract brings a new one.
	Kit.open("Quests", "Contracts")
	Mock.run(0.4)
	local list = find(window("Quests").Body, "Contracts")
	local entry = data.quests.contracts[2]
	local quest = context.require(Mock.shared.Config.Quests).contract(entry)
	data.stats[quest.stat] = entry.from + quest.goal
	mark("stats")
	shot("pc_contract")
	local gems = data.gems
	click(find(list, entry.id), "Button", 0.6)
	check("a contract is paid", data.stats.contracts == 1 and data.gems == gems + quest.reward.gems, data.stats.contracts)
	check("and the next one is there", list:FindFirstChild(entry.id, true) == nil and list:FindFirstChild(data.quests.contracts[3].id, true) ~= nil)
	-- A new rocket lands before the player.
	data.coins = 1e9
	mark("coins")
	Kit.open("Rockets", "Shop")
	Mock.run(0.4)
	local shop = find(window("Rockets").Body, "Shop")
	click(shop, "ThunderX", 0.3)
	click(window("Rockets"), "Action", 1)
	check("a new rocket has a scene", data.rockets.ThunderX and Cinema.playing and Kit.openWindow() == nil)
	local time = scene("rocket")
	check("it is short and the shop comes back", time < 14 and Kit.openWindow() == "Rockets", time)
	Kit.close()
	Mock.run(0.4)
end
Kit.open("Upgrades", "Research")
Mock.run(0.3)
do
	-- The first research that is not known yet.
	local node = nil
	for _, item in Tech.List do
		if not data.tech[item.id] and (not item.needs or data.tech[item.needs]) then
			node = item
			break
		end
	end
	data.rp = 500
	mark("rp")
	click(window("Upgrades"), node.id)
	click(find(window("Upgrades"), "Detail"), "Button")
	check("research is bought", data.tech[node.id] == true and data.rp < 500, data.rp)
end
Kit.open("Daily")
Mock.run(0.3)
click(window("Daily"), "Button", 0.6)
check("daily reward", data.daily.streak == 1, data.daily.streak)
check("the reward is told over the window", gui.Toasts:FindFirstChild("Toast", true) ~= nil)
shot("pc_toasts")
Kit.open("Rockets", "Shop")
Mock.run(0.4)
Kit.open("Settings")
Mock.run(0.3)
local row = find(window("Settings"), "lang")
for _, button in row:GetDescendants() do
	if button.Name == "Button" and button.LayoutOrder == 2 then
		button.Face.Activated:Fire()
	end
end
Mock.run(1)
check("language is saved", data.settings.lang == "en", data.settings.lang)
check("language is changed", context.require(client.Core.Locale).language() == "en")
Kit.close()
Mock.run(0.5)
shot("pc_english", "mars")
Mock.task.spawn(State.request, "travel", "Earth")
Mock.run(3)

section("rebirth")
data.coins = context.require(Mock.shared.Config.Rebirth).price(0) + 1000
mark("coins")
Kit.open("Upgrades", "Rebirth")
Mock.run(0.4)
local rebirthPage = window("Upgrades").Body:FindFirstChild("Rebirth")
rebirthPage:FindFirstChild("Button", true).Face.Activated:Fire()
Mock.run(0.5)
check("asks first", gui.Overlay:FindFirstChild("Confirm", true) ~= nil and data.rebirths == 0)
shot("pc_confirm")
for _, item in find(gui.Overlay, "Box").Body:GetChildren() do
	if item.Name == "Button" and item.Position.X.Scale > 0 then
		item.Face.Activated:Fire()
	end
end
Mock.run(2.4)
check("rebirth is done", data.rebirths == 1, data.rebirths)
check("the rebirth is a scene", Cinema.playing)
Mock.run(1.4)
shot("pc_rebirth", "space")
scene("rebirth")

---------------------------------------------------------------- every launch scene
section("launch scenes of all rockets")
local Rockets = context.require(Mock.shared.Config.Rockets)
local Eggs = context.require(Mock.shared.Config.Eggs)
screen(PHONE)
Mock.run(0.5)
local WorldList = context.require(Mock.shared.Config.Worlds)
local function amount(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end
local guardians, ending = 0, nil
for i, rocket in Rockets.List do
	data.rockets[rocket.id] = true
	data.eggs = {}
	mark("rockets", "eggs")
	Mock.run(1)
	Mock.task.spawn(function()
		State.request("equipRocket", rocket.id)
	end)
	Mock.run(1)
	local launches, below, opened = data.stats.launches, data.stats.bestDistance < WorldList.TOP, amount(data.worlds)
	click("Hud", "Launch", 1.8)
	check(rocket.id .. " starts", Flight.phase == "countdown", Flight.phase)
	check(rocket.id .. " flies", untilPhase("flight", 7), Flight.phase)
	if i % 5 == 0 then
		Mock.run(4)
		shot("phone_flight" .. i, "space")
		untilPhase("landing", 30)
	else
		Mock.run(3.2)
		click("Flight", "Skip", 0.6)
	end
	check(rocket.id .. " lands", untilPhase("idle", 6) and data.stats.launches == launches + 1, Flight.phase)
	local egg = Eggs.ById[(next(data.eggs) :: any) or ""]
	check(rocket.id .. " brings an egg", egg ~= nil)
	Mock.run(1.5)
	if i % 5 == 0 then
		shot("phone_results" .. i)
	end
	click("Flight", "Close", 0.8)
	-- A new world: its story, then the guardian over it. The end of the universe: the last scene.
	local story = 0
	if below and data.stats.bestDistance >= WorldList.TOP and gui.Overlay:FindFirstChild("Take", true) == nil and amount(data.worlds) == opened then
		ending = scene("final", { [6] = "final" })
	end
	while Cinema.playing and not gui.Overlay:FindFirstChild("Take", true) and story < 60 do
		if guardians > 0 and gui.Cinema:FindFirstChild("Skip", true) then
			click("Cinema", "Skip", 0.2)
		end
		Mock.run(0.5)
		story += 0.5
		if guardians == 0 and story == 5 then
			shot("phone_scene_world", "space")
		end
	end
	if gui.Overlay:FindFirstChild("Take", true) then
		guardians += 1
		if guardians == 1 then
			shot("phone_guardian")
		end
		click("Overlay", "Take", 1.5)
		if Cinema.playing then
			ending = scene("final", { [6] = "final" })
		end
	end
	check(rocket.id .. " is back on the pad", hud("Launch") and gui.Overlay:FindFirstChild("Take", true) == nil)
end
check("guardians of the new worlds were shown", guardians > 0 and data.guardians.Origin == true, guardians)
check("the last level ends the story with a scene", ending ~= nil and ending > 8 and ending < 40, ending)

section("sounds")
do
	local Sound = context.require(client.Core.Sound)
	local Sounds = context.require(Mock.shared.Config.Sounds)
	local SoundService = services.SoundService
	local function playing(name)
		return SoundService:FindFirstChild(name)
	end
	Mock.run(9)
	Sound.play("buy", 1.5)
	check("sound of the library", playing("buy") and playing("buy").SoundId == "rbxassetid://" .. Sounds.buy.id and playing("buy").PlaybackSpeed == 1.5)
	Sound.play("rare")
	check("spare sound", playing("rare") and playing("rare").SoundId == Sounds.rare.spare)
	Mock.run(9)
	for _ = 1, 3 do
		if playing("buy") or playing("rare") then
			Mock.run(9) -- an event may have played one of them again just now
		end
	end
	check("sounds are removed", playing("buy") == nil and playing("rare") == nil)
	local first = playing("music")
	check("music of the base", first ~= nil and playing("flightMusic") == nil)
	first.Ended:Fire()
	Mock.run(2)
	check("next track", playing("music") and playing("music").SoundId ~= first.SoundId and playing("music").Volume == Sounds.music.volume)
	local used = {}
	local function read(path)
		if fs.isDir(path) then
			for _, name in fs.readDir(path) do
				read(path .. "/" .. name)
			end
			return
		end
		for name in string.gmatch(fs.readFile(path), 'Sound%.%a+%("(%a+)"') do
			used[name] = true
		end
	end
	read(Loader.root .. "src/client")
	for name in used do
		check("sound " .. name .. " is known", Sounds[name] ~= nil)
	end
	check("sounds are used", next(used) ~= nil)
end

section("graphics follow the device")
do
	local Settings = context.require(client.Core.Settings)
	local Lighting = services.Lighting
	Settings.set("quality", "auto")
	Mock.run(20)
	check("full picture at first", not Settings.low() and Lighting.GlobalShadows == true)
	Mock.run(12, 0.1)
	check("slow device gets less", Settings.low() and Lighting.GlobalShadows == false)
	Settings.set("quality", "high")
	Mock.run(12, 0.1)
	check("the choice of the player stays", not Settings.low() and Lighting.GlobalShadows == true)
	Settings.set("quality", "auto")
	Mock.run(1)
end

section("events and leaving")
local seen = {}
for _ = 1, 700 do
	Mock.run(6, 0.5)
	local id = services.Workspace:GetAttribute("EventId")
	if id and not seen[id] then
		seen[id] = true
		Mock.run(6)
		if id == "MeteorShower" then
			shot("phone_event")
		end
	end
	if seen.MeteorShower and seen.DoubleCoins and seen.GalaxyPortal and seen.SpaceRace then
		break
	end
end
check("all events were shown", seen.MeteorShower and seen.DoubleCoins and seen.GalaxyPortal and seen.SpaceRace)
Mock.removePlayer(bob)
services.LogService.MessageOut:Fire("[Client] Window: Nova has no rocket", roblox.Enum.MessageType.MessageWarning)
Mock.run(45)
Mock.removePlayer(player)
Mock.run(3)
do
	local key, text = next(Mock.stores.Reports_v1 or {})
	local report = if text then serde.decode("json", text) else nil
	check("report is written", report ~= nil and next(Mock.stores.Reports_v1, key) == nil)
	if report then
		check("screen and frames", report.screen[1] == 874 and report.base[3] > 60 and report.flight[3] > 10, text)
		check("steps of the visit", report.steps[1] == "0 loaded" and #report.steps == 40, text)
		check(
			"the player is not named",
			report.errors[1] == "[Client] Window: <player> has no rocket"
				and not string.find(text .. key, "Nova")
				and not string.find(string.gsub(text, '"%d+ ', '"') .. " " .. key, "%f[%d]101%f[%D]"),
			text
		)
	end
end
section("end")
print(`\n{passed} passed, {failed} failed, {count} pictures`)
process.exit(if failed == 0 then 0 else 1)
