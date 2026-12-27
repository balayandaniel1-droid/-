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
Loader.meshes = process.env.RE_SCENE ~= nil
Mock.boot()
Mock.loadMap()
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
services.GuiService.TopbarInset = roblox.Rect.new(0, 0, 1280, 36)
services.Lighting.Extra = {}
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
local function plain(value)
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
		return value.Weight.Name
	elseif kind == "string" or kind == "number" or kind == "boolean" then
		return value
	end
	return nil
end
local function tree(item)
	local node = { class = item.ClassName, props = {}, children = {} }
	for key, value in rawget(item, "_props") do
		if key ~= "Parent" then
			node.props[key] = plain(value)
		end
	end
	node.model = item:GetAttribute("Model")
	node.silhouette = item:GetAttribute("Silhouette")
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
local count = 0
local function shot(name, back)
	count += 1
	if folder then
		local size = services.Workspace.CurrentCamera.ViewportSize
		local screens = {}
		for _, item in gui:GetChildren() do
			if item:IsA("ScreenGui") then
				table.insert(screens, tree(item))
			end
		end
		fs.writeFile(`{folder}/{string.format("%02d", count)}_{name}.json`, serde.encode("json", { width = size.X, height = size.Y, back = back or "earth", screens = screens }))
	end
end
-- RE_SCENE=<dir>: what the camera sees in the world, drawn by blender/scene.py.
local sceneFolder = process.env.RE_SCENE
local MeshIndex = context.require(services.ReplicatedStorage.Shared.MeshIndex)
local function scene(name, look)
	if not sceneFolder then
		return
	end
	local list, camera = {}, services.Workspace.CurrentCamera
	local function walk(item)
		local asset = item:IsA("Model") and MeshIndex.Assets[item.Name]
		if asset and item.PrimaryPart then
			for _, part in item:GetChildren() do
				if part ~= item.PrimaryPart and part:IsA("BasePart") then
					table.insert(list, { k = "prop", model = item.Name, cf = { item.PrimaryPart.CFrame:GetComponents() }, scale = part.Size.Y / asset.parts[1][3][2] })
					break
				end
			end
			return
		end
		local raw = rawget(item, "_props")
		if item:IsA("BasePart") and raw.Size and raw.Color and (raw.Transparency or 0) < 1 and not item:IsA("MeshPart") then
			local props = rawget(item, "_props")
			local material = if props.Material then props.Material.Name else "Plastic"
			local shape = if props.Shape then props.Shape.Name else "Block"
			table.insert(
				list,
				{
					k = "part",
					cf = { item.CFrame:GetComponents() },
					size = { item.Size.X, item.Size.Y, item.Size.Z },
					color = item.Color:ToHex(),
					mat = material,
					tr = raw.Transparency or 0,
					shape = shape,
				}
			)
		end
		for _, child in item:GetChildren() do
			walk(child)
		end
	end
	walk(services.Workspace)
	fs.writeFile(`{sceneFolder}/{name}.json`, serde.encode("json", { items = list, look = look, camera = { camera.CFrame:GetComponents() }, fov = camera.FieldOfView }))
end
local function screen(width, height)
	services.Workspace.CurrentCamera.ViewportSize = roblox.Vector2.new(width, height)
	Mock.run(0.5)
end
local PC, PHONE, TABLET = { 1280, 720 }, { 844, 390 }, { 1180, 820 }

---------------------------------------------------------------- first minutes
section("tutorial and first flight")
local tutorial = gui:FindFirstChild("Tutorial")
check("greeting", tutorial:FindFirstChild("Tutorial", true) ~= nil)
shot("pc_tutorial")
click(tutorial, "Button")
click(tutorial, "Button")
check("arrow to the launch button", find(tutorial, "Pointer").Visible)
check("path to the pad", player.Character.HumanoidRootPart:FindFirstChildOfClass("Beam") ~= nil)
shot("pc_tutorial_pad")
click("Hud", "Launch", 2)
check("countdown", Flight.phase == "countdown", Flight.phase)
section("countdown")
check("menu is hidden", not shown(find(gui.Hud, "Launch")))
shot("pc_countdown", "pad")
scene("countdown", "Earth")
while services.Workspace:GetServerTimeNow() < Flight.info.liftoff - 0.03 do
	Mock.run(0.01, 1 / 60)
end
click("Flight", "Start", 0.4)
check("perfect start", Flight.quality == 1, Flight.quality)
shot("pc_perfect", "pad")
scene("start", "Earth")
Mock.run(3)
check("flight has begun", Flight.phase == "flight" and Flight.sim ~= nil, Flight.phase)
Mock.run(6)
shot("pc_flight", "flight")
scene("flight", "Sky")
check("distance on the screen", Flight.sim.m > 100, Flight.sim.m)
local limit = 0
while Flight.phase ~= "idle" and limit < 400 do
	Mock.run(0.5)
	limit += 1
end
check("landed", Flight.phase == "idle" and data.stats.launches == 1, Flight.phase)
Mock.run(3)
check("results are shown", find(gui.Flight, "Results") ~= nil)
check("same coins as on the server", State.data.coins == data.coins, `{State.data.coins} {data.coins}`)
shot("pc_results")
click("Flight", "Close", 0.5)
check("results are closed", gui.Flight:FindFirstChild("Results", true) == nil)
shot("pc_hud")
check("next step: upgrade", find(tutorial, "Pointer").Visible)

section("upgrade")
click("Hud", "Upgrades")
check("window is open", Kit.openWindow() == "Upgrades")
local before = data.coins
click(find(gui.Windows, "power"), "Button", 0.6)
check("bought", data.upgrades.power == 1 and data.coins < before)
shot("pc_upgrades")
click("Windows", "Close")
check("tutorial is over", tutorial:FindFirstChild("Tutorial", true) ~= nil)
click(tutorial, "Button")
check("tutorial is closed", tutorial:FindFirstChild("Tutorial", true) == nil)

---------------------------------------------------------------- a rich player sees everything
section("windows on every screen")
data.coins, data.gems, data.rp = 48_600_000, 730, 64
data.stats.bestDistance = 21_000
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
for _, device in { { "pc", PC }, { "phone", PHONE }, { "tablet", TABLET } } do
	screen(device[2][1], device[2][2])
	shot(device[1] .. "_menu")
	for _, entry in WINDOWS do
		for _, tab in entry[2] do
			Kit.open(entry[1], tab)
			Mock.run(0.5)
			check(`{device[1]} {entry[1]}/{tab}`, shown(find(window(entry[1]).Body, tab)))
			shot(`{device[1]}_{entry[1]}_{tab}`)
		end
	end
	Kit.close()
	Mock.run(0.4)
end

---------------------------------------------------------------- purchases through the interface
section("buying through the interface")
screen(PC[1], PC[2])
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
for _, item in find(gui.Overlay, "Box"):GetChildren() do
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
screen(PHONE[1], PHONE[2])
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
	scene("pad_" .. rocket.id, "Earth")
	check(rocket.id .. " starts", Flight.phase == "countdown", Flight.phase)
	Mock.run(6)
	check(rocket.id .. " flies", Flight.phase == "flight", Flight.phase)
	scene("fly_" .. rocket.id, "Space")
	if i == 5 then
		shot("phone_flight", "flight")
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
Mock.run(1)
section("end")
print(`\n{passed} passed, {failed} failed, {count} pictures`)
process.exit(if failed == 0 then 0 else 1)
