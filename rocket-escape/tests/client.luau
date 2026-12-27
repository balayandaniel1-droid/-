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
local gui = Mock.new("PlayerGui")
gui.Parent = player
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
local count = 0
local function shot(name, back, target)
	count += 1
	pointed = target and Kit.targets[target]
	pictures(name)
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
section("tutorial and first flight")
screen(PHONE)
Mock.run(0.5)
local tutorial = gui:FindFirstChild("Tutorial")
check("greeting", tutorial:FindFirstChild("Tutorial", true) ~= nil)
shot("phone_tutorial")
click(tutorial, "Button")
shot("phone_tutorial_rocket")
click(tutorial, "Button")
check("hand on the launch button", find(tutorial, "Pointer").Visible)
check("path to the pad", player.Character.HumanoidRootPart:FindFirstChildOfClass("Beam") ~= nil)
shot("phone_tutorial_pad", nil, "Launch")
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
click("Hud", "Launch", 2)
check("countdown", Flight.phase == "countdown", Flight.phase)
section("countdown")
check("free view of the rocket", terminalsHidden() == 3, terminalsHidden())
check("menu is hidden", not shown(find(gui.Hud, "Launch")))
shot("phone_countdown", "pad")
while services.Workspace:GetServerTimeNow() < Flight.info.liftoff - 0.03 do
	Mock.run(0.01, 1 / 60)
end
click("Flight", "Start", 0.4)
check("perfect start", Flight.quality == 1, Flight.quality)
shot("phone_perfect", "pad")
Mock.run(3)
check("flight has begun", Flight.phase == "flight" and Flight.sim ~= nil, Flight.phase)
Mock.run(6)
shot("phone_flight", "flight")
check("distance on the screen", Flight.sim.m > 100, Flight.sim.m)
local limit = 0
while Flight.phase ~= "idle" and limit < 400 do
	Mock.run(0.5)
	limit += 1
end
check("landed", Flight.phase == "idle" and data.stats.launches == 1, Flight.phase)
Mock.run(3)
check("terminals are back", terminalsHidden() == 0)
do
	local camera = services.Workspace.CurrentCamera
	local toPad = (Flight.info.pad.Position - camera.CFrame.Position).Unit
	check("the camera looks at the pad again", camera.CameraType.Name == "Custom" and camera.CFrame.LookVector:Dot(toPad) > 0.9, camera.CFrame.LookVector)
end
check("results are shown", find(gui.Flight, "Results") ~= nil)
check("same coins as on the server", State.data.coins == data.coins, `{State.data.coins} {data.coins}`)
shot("phone_results")
click("Flight", "Close", 0.5)
check("results are closed", gui.Flight:FindFirstChild("Results", true) == nil)
shot("phone_hud", nil, "Upgrades")
check("next step: upgrade", find(tutorial, "Pointer").Visible and find(tutorial, "Tutorial") ~= nil)

section("upgrade")
click("Hud", "Upgrades")
check("window is open", Kit.openWindow() == "Upgrades")
check("hand on the first upgrade", find(tutorial, "Pointer").Visible)
shot("phone_tutorial_buy", nil, "BuyUpgrade")
local before = data.coins
click(find(gui.Windows, "power"), "Button", 0.6)
check("bought", data.upgrades.power == 1 and data.coins < before)
check("hand is gone", not find(tutorial, "Pointer").Visible)
shot("phone_upgrades")
click("Windows", "Close")
check("last step: fly again", tutorial.Root:FindFirstChild("Tutorial") ~= nil and find(tutorial, "Pointer").Visible)
shot("phone_tutorial_again", nil, "Launch")
data.stats.launches = 2
mark("stats")
check("tutorial is over", tutorial.Root:FindFirstChild("Tutorial") == nil and not find(tutorial, "Pointer").Visible)

---------------------------------------------------------------- a rich player sees everything
section("windows on every screen")
data.coins, data.gems, data.rp = 48_600_000, 730, 64
data.stats.bestDistance = 21_000
data.stats.launches = 64
data.stats.totalDistance = 312_000
data.worlds.Moon = true
for _, id in { "MiniExplorer", "BlueComet" } do
	data.rockets[id] = true
end
for id, level in { power = 14, fuel = 9, speed = 20, control = 5, coins = 11 } do
	data.upgrades[id] = level
end
data.tech.T = nil
local Tech = context.require(Mock.shared.Config.Tech)
for i, node in Tech.List do
	if node.column <= 2 and i % 3 ~= 0 and (not node.needs or data.tech[node.needs]) then
		data.tech[node.id] = true
	end
end
local PetConfig = context.require(Mock.shared.Config.Pets)
for i, pet in PetConfig.List do
	if i <= 9 then
		data.pets[tostring(500 + i)] = pet.id
	end
end
data.equipped = { "503", "507" }
data.base.level = 2
mark("coins", "gems", "rp", "stats", "worlds", "rockets", "upgrades", "tech", "pets", "equipped", "base")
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
	{ "Pets", { "Pets", "Capsules" } },
	{ "Quests", { "Story", "Daily", "Achievements" } },
	{ "Worlds", { "Worlds" } },
	{ "Daily", { "Daily" } },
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
section("buying through the interface")
screen(PC)
Mock.run(0.5)
data.worlds.Mars = nil
Kit.open("Worlds")
Mock.run(0.3)
click(find(window("Worlds"), "Mars"), "Button", 0.5)
check("Mars is open", data.worlds.Mars == true)
click(find(window("Worlds"), "Mars"), "Button", 1)
check("travel to Mars", player:GetAttribute("World") == "Mars" and Kit.openWindow() == nil, player:GetAttribute("World"))
shot("pc_mars", "mars")
Mock.run(2)
Kit.open("Pets", "Capsules")
Mock.run(0.3)
local function petCount()
	local n = 0
	for _ in data.pets do
		n += 1
	end
	return n
end
local pets = petCount()
click(find(window("Pets"), "Orbit"), "Button", 3)
check("capsule gives a pet", petCount() == pets + 1)
shot("pc_hatch")
Mock.run(4)
check("capsule scene is over", gui.Overlay:FindFirstChild("Hatch", true) == nil)
Kit.open("Upgrades", "Research")
Mock.run(0.3)
data.rp = 500
mark("rp")
data.tech.magnet1, data.tech.shield1 = true, nil
mark("tech")
click(window("Upgrades"), "shield1")
click(find(window("Upgrades"), "Detail"), "Button")
check("research is bought", data.tech.shield1 == true and data.rp == 455, data.rp)
Kit.open("Daily")
Mock.run(0.3)
click(window("Daily"), "Button", 0.6)
check("daily reward", data.daily.streak == 1, data.daily.streak)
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

section("rebirth")
data.coins = 200_000_000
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
shot("pc_rebirth")
Mock.run(5)

---------------------------------------------------------------- every launch scene
section("launch scenes of all rockets")
local Rockets = context.require(Mock.shared.Config.Rockets)
Mock.task.spawn(State.request, "travel", "Earth")
Mock.run(3)
screen(PHONE)
Mock.run(0.5)
for i, rocket in Rockets.List do
	data.rockets[rocket.id] = true
	mark("rockets")
	Mock.run(1)
	Mock.task.spawn(function()
		State.request("equipRocket", rocket.id)
	end)
	Mock.run(1)
	local launches = data.stats.launches
	Mock.task.spawn(function()
		context.require(client.UI.Hud).launch()
	end)
	Mock.run(3)
	check(rocket.id .. " starts", Flight.phase == "countdown", Flight.phase)
	Mock.run(6)
	check(rocket.id .. " flies", Flight.phase == "flight", Flight.phase)
	if i == 5 then
		shot("phone_flight", "space")
	end
	Mock.run(3)
	Flight.land()
	Mock.run(4)
	check(rocket.id .. " lands", Flight.phase == "idle" and data.stats.launches == launches + 1, Flight.phase)
	if i == 5 then
		shot("phone_results")
	end
	click("Flight", "Close", 3)
end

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
			report.errors[1] == "[Client] Window: <player> has no rocket" and not string.find(text .. key, "Nova") and not string.find(text .. key, "101"),
			text
		)
	end
end
section("end")
print(`\n{passed} passed, {failed} failed, {count} pictures`)
process.exit(if failed == 0 then 0 else 1)
