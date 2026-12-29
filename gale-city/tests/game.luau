-- lune run tests/game : the real server and the real client together, no engine. Drives a taxi trip, a parcel and an escape.
-- GC_SHOTS=<dir> also writes the screens for tests/ui/shoot.mjs, GC_FILM=<dir> the places of the cars for blender/view.py.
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

math.randomseed(tonumber(process.env.GC_SEED) or 1)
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
local other = Mock.addPlayer(202, "Guest")
local player = Mock.addPlayer(101, "Nova")
local gui = player.PlayerGui
Mock.localPlayer = player
services.Players.LocalPlayer = player
local PC, PHONE, SMALL = { 1280, 720, { 0, 0, 0, 0 }, false }, { 874, 402, { 62, 0, 62, 0 }, true }, { 667, 375, { 0, 0, 0, 0 }, true }
local device = if process.env.GC_DEVICE == "pc" then PC elseif process.env.GC_DEVICE == "small" then SMALL else PHONE
Mock.screen = { width = device[1], height = device[2], safe = device[3] }
services.GuiService.TopbarInset = roblox.Rect.new(device[3][1] + 162, 0, device[1] - device[3][3], 58)
services.Workspace.CurrentCamera.ViewportSize = roblox.Vector2.new(device[1], device[2])
local keys = {}
services.UserInputService.Extra = {
	TouchEnabled = device[4],
	GamepadEnabled = false,
	IsKeyDown = function(_, key)
		return keys[key.Name] == true
	end,
}
services.Lighting.Extra = {}
Mock.side = "client"
Mock.strict = true
services.LocalizationService.RobloxLocaleId = if process.env.GC_LANG == "en" then "en-us" else "ru-ru"
local client = Loader.tree("src/client", "Client")
local context = Loader.context(Mock.globals)
Mock.task.spawn(function()
	context.require(client.Main)
end)
section("start")
local seconds = 0
while (seconds < 2 or gui:FindFirstChild("Loading")) and seconds < 20 do
	seconds += 0.5
	Mock.run(0.5)
end
check("loading ends", gui:FindFirstChild("Loading") == nil and seconds < 8, seconds)
Mock.run(0.5)
section("on foot")
local Shared = Mock.shared
local City, GameConfig = context.require(Shared.City), context.require(Shared.Config.GameConfig)
local Traffic = context.require(Shared.Traffic)
local Driver, Chase, Jobs = context.require(client.Drive.Driver), context.require(client.Drive.Chase), context.require(client.World.Jobs)
local Input, State, Kit = context.require(client.Drive.Input), context.require(client.Core.State), context.require(client.UI.Kit)
local Data = serverContext.require(server.Services.DataService)
local Car = serverContext.require(server.Services.CarService)
local data, car = Data.get(player), Car.get(player)
check("profile", State.data ~= nil and State.data.coins == 150 and data.coins == 150)

local folder = process.env.GC_SHOTS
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
		local list = {}
		for i, key in value.Keypoints do
			list[i] = { key.Time, plain(key.Value) }
		end
		return list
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
	node.model, node.look = item:GetAttribute("Model"), item:GetAttribute("Look")
	for _, child in item:GetChildren() do
		if not (item:IsA("ViewportFrame") and (child:IsA("Model") or child:IsA("Camera"))) then
			table.insert(node.children, tree(child))
		end
	end
	if #node.children == 0 then
		node.children = nil
	end
	return node
end
local count = 0
local film = process.env.GC_FILM
local ORDER = { "Cars", "Order" }
local function shot(name)
	count += 1
	for _, item in gui:GetDescendants() do
		if item:IsA("TextLabel") and (string.find(item.Text, "%f[%w]nil%f[%W]") or string.find(item.Text, "%f[%w]nan%f[%W]") or string.find(item.Text, "{%d}")) then
			check("text in " .. name, false, item.Text)
		end
	end
	local label = string.format("%02d_%s", count, name)
	if folder then
		local screens = {}
		for _, item in gui:GetChildren() do
			if item:IsA("ScreenGui") then
				table.insert(screens, tree(item))
			end
		end
		local jump = device[4] and services.GuiService.TouchControlsEnabled ~= false
		fs.writeFile(
			`{folder}/{label}.json`,
			serde.encode(
				"json",
				{ width = device[1], height = device[2], safe = device[3], topbar = { device[3][1] + 162, 58 }, jump = jump, back = label, blur = 0, screens = screens }
			)
		)
	end
	if film then
		local camera = services.Workspace.CurrentCamera
		local items = {}
		for _, place in ORDER do
			local home = services.Workspace:FindFirstChild(place)
			for _, item in home and home:GetChildren() or {} do
				if item:IsA("Model") then
					local paint = nil
					for _, part in item:GetChildren() do
						if string.sub(part.Name, 1, 5) == "Paint" then
							paint = part.Color:ToHex()
						end
					end
					table.insert(items, { k = "prop", model = item.Name, scale = item:GetScale(), cf = { item.PrimaryPart.CFrame:GetComponents() }, paint = paint })
					for _, wheel in item:GetChildren() do
						if wheel.Name == "Wheel" then
							table.insert(
								items,
								{
									k = "prop",
									model = if paint and item.Name == "Gust" then "WheelSport" else "Wheel",
									scale = 1,
									cf = { (item.PrimaryPart.CFrame * wheel.PrimaryPart:FindFirstChildOfClass("Weld").C0):GetComponents() },
								}
							)
						end
					end
				elseif item:IsA("BasePart") and item.Transparency < 0.95 then
					local shape = if item.Shape and item.Shape.Name == "Cylinder" then "Cylinder" else "Block"
					table.insert(
						items,
						{
							k = "part",
							shape = shape,
							size = { item.Size.X, item.Size.Y, item.Size.Z },
							cf = { item.CFrame:GetComponents() },
							color = item.Color:ToHex(),
							mat = "Neon",
							tr = item.Transparency,
						}
					)
				end
			end
		end
		local at = camera.CFrame
		local look = at.Position + at.LookVector * 10
		fs.writeFile(`{film}/{label}.json`, serde.encode("json", items))
		fs.writeFile(`{film}/{label}.txt`, `{at.X} {at.Y} {at.Z} {look.X} {look.Y} {look.Z} {camera.FieldOfView}`)
	end
end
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
	local home = gui:FindFirstChild(root)
	if name == "Close" then
		home = home.Root:FindFirstChild(Kit.openWindow())
	end
	local item = find(home, name)
	local button = if item:IsA("GuiButton") then item else item:FindFirstChild("Face")
	check("button " .. name .. " is shown", shown(item))
	button.Activated:Fire()
	Mock.run(wait or 0.4)
end
local function press(name)
	table.clear(keys)
	for letter in string.gmatch(name, "%a+") do
		keys[letter] = true
	end
end

services.Workspace.CurrentCamera.CFrame =
	roblox.CFrame.lookAt(roblox.Vector3.new(City.spawn.x + 3, 9, City.spawn.z + 13), roblox.Vector3.new(City.spawn.x + 4, 5, City.spawn.z - 10))
services.Workspace.CurrentCamera.FieldOfView = 70
check("Mira greets", gui.Talk.Root.Talk:FindFirstChild("Card") ~= nil)
shot("hello")
click("Talk", "Ok")
check("the card goes", gui.Talk.Root.Talk:FindFirstChild("Card") == nil)
click("Hud", "Garage")
Mock.run(0.4)
shot("garage")
find(gui.Windows, "tuning").Activated:Fire()
Mock.run(0.4)
shot("tuning")
find(gui.Windows, "paint").Activated:Fire()
Mock.run(0.4)
shot("paint")
click("Windows", "Close")
click("Hud", "Settings")
shot("settings")
click("Windows", "Close")
section("into the car")
local root = player.Character.HumanoidRootPart
root.CFrame = roblox.CFrame.new(300, 4, -300)
Mock.run(1.2)
check("the car is far", not Driver.near())
click("Hud", "Walk", 1.2)
check("a called car comes", Driver.near(), `{Driver.body.x} {Driver.body.z}`)
check("and stands on the street", City.free(Driver.body.x, Driver.body.z, 4))
click("Hud", "Walk", 0.6)
check("driving", Driver.driving and car.driving and player:GetAttribute("Driving") == true)
check("the driver is hidden", root.Anchored == true and root.Position.Y < -5)
check("first task is done", data.story == 2, data.story)
check("pedals instead of the stick", not device[4] or services.GuiService.TouchControlsEnabled == false)
Mock.run(8)

-- Drives by itself along the streets like a player who follows the yellow line. calm: nobody comes after it.
local calm = false
local stuck, back = 0, 0
local function ahead(goal, reach)
	local b = Driver.body
	local points = City.route(b.x, b.z, goal.x, goal.z)
	table.insert(points, roblox.Vector2.new(goal.x, goal.z))
	for i = 2, #points do
		local a, c = points[i - 1], points[i]
		local way = (c - a).Magnitude
		if way >= reach then
			local p = a:Lerp(c, reach / way)
			-- on the right side of the street
			return p.X - (c.Y - a.Y) / way * City.LANE * 0.8, p.Y + (c.X - a.X) / way * City.LANE * 0.8
		end
		reach -= way
	end
	return goal.x, goal.z
end
local function drive(limit, done, fast)
	local passedTime = 0
	while passedTime < limit do
		if done() then
			table.clear(keys)
			return passedTime
		end
		if calm and Chase.active() then
			Chase.level = 0.01
			for _, unit in Chase.units do
				unit.body.x, unit.body.z = if Driver.body.x > 0 then -330 else 290, if Driver.body.z > 0 then -300 else 300
			end
		end
		local b = Driver.body
		local rx, rz = Traffic.at(1, os.clock() * 45) -- without an order: round after round
		local goal = Jobs.goal or { x = rx, z = rz }
		local far = math.sqrt((goal.x - b.x) ^ 2 + (goal.z - b.z) ^ 2)
		local ax, az = ahead(goal, 16 + math.max(0, b.speed) * 0.35)
		local off = (math.atan2(-(ax - b.x), -(az - b.z)) - b.yaw + math.pi) % (2 * math.pi) - math.pi
		stuck = if math.abs(b.speed) < 4 and far > 18 then stuck + 1 / 15 else 0
		if stuck > 1 then
			stuck, back = 0, 0.9
		end
		back -= 1 / 15
		local stop = Jobs.goal and far < 62 and b.speed > far * 0.75
		local top = if math.abs(off) > 0.5 then 26 elseif fast then 80 else 62
		local gas = if back > 0 then "S" elseif stop then (if b.speed > 1 then "S" else "") elseif b.speed > top + 8 then "S" elseif b.speed < top then "W" else ""
		if back > 0 then
			off = -off
		end
		press(gas .. (if off > 0.08 then " A" elseif off < -0.08 then " D" else ""))
		Mock.run(1 / 15)
		passedTime += 1 / 15
	end
	table.clear(keys)
	return limit
end
section("taxi")
calm = true
local before = data.coins
if device[4] then
	-- the pedals of the screen
	local gas = find(gui.Hud, "Gas")
	local finger = { UserInputType = roblox.Enum.UserInputType.Touch, Position = roblox.Vector3.new(0, 0, 0) }
	gas.InputBegan:Fire(finger)
	Mock.run(1)
	check("the gas pedal works", Driver.body.speed > 15, Driver.body.speed)
	services.UserInputService.InputEnded:Fire(finger)
	Mock.run(0.2)
	check("and stops when the finger goes", Input.touch.gas == false)
end
shot("drive")
click("Hud", "taxi")
check("an order", Jobs.current ~= nil and Jobs.current.stage == "fetch" and services.Workspace:FindFirstChild("Order") ~= nil)
Mock.run(0.3)
drive(2.4, function()
	return false
end)
shot("order")
local took = drive(60, function()
	return Jobs.current == nil or Jobs.current.stage == "carry"
end)
check("the passenger got in", Jobs.current ~= nil and Jobs.current.stage == "carry", took)
if Jobs.current then
	local par = Jobs.current.par
	drive(4, function()
		return false
	end)
	shot("trip")
	took = drive(80, function()
		return Jobs.current == nil
	end)
	check("the trip ends in time", Jobs.current == nil and took + 4 < par * 1.3, `{took + 4} of {par}`)
end
check("paid by the server", data.stats.rides == 1 and data.coins > before + 200, data.coins - before)
check("the client knows", State.data.coins == data.coins and data.story == 3)
section("no money for nothing")
-- a camera may have seen the car on the way
Chase.level = 0.01
for _, unit in Chase.units do
	unit.body.x, unit.body.z = if Driver.body.x > 0 then -330 else 290, if Driver.body.z > 0 then -300 else 300
end
Mock.run(1)
check("quiet again", not Chase.active())
local spent = data.coins
check("a car needs money", select(2, Mock.request(player, "buyCar", "Gust")) == "money")
check("no unknown car", not Mock.request(player, "buyCar", "Nothing"))
check("no unknown colour", not Mock.request(player, "paint", "123456"))
check("no unknown upgrade", not Mock.request(player, "upgrade", "wings"))
check("no escape without an alarm", not Mock.request(player, "escaped"))
check("no drift from nowhere", not Mock.request(player, "style", "drift", 0 / 0))
for _ = 1, 30 do
	Mock.request(player, "style", "drift", 1e9)
	Mock.run(0.5)
end
check("drifts have a limit", data.coins - spent <= GameConfig.STYLE_PER_MINUTE * 1.7, data.coins - spent)
do
	-- a jump across the town is refused
	local place = car.place
	local x = place.x
	check("no teleport", not Car.accept(player, { slot = 1, x = -x, y = 0, z = place.z + 200, yaw = 0, steer = 0, speed = 0, drift = false, brake = false }) and car.place.x == x)
end
calm = false
section("parcel and patrol")
Mock.run(1)
click("Hud", "courier")
took = drive(60, function()
	return Jobs.current == nil or Jobs.current.stage == "carry"
end, true)
check("the parcel is on board", Jobs.current ~= nil and Jobs.current.stage == "carry", took)
Mock.run(0.3)
check("the patrol comes", Chase.active() and #Chase.units >= 2, #Chase.units)
local near, delivered = math.huge, false
took = drive(9, function()
	for _, unit in Chase.units do
		near = math.min(near, math.sqrt((unit.body.x - Driver.body.x) ^ 2 + (unit.body.z - Driver.body.z) ^ 2))
	end
	delivered = Jobs.current == nil
	return delivered
end, true)
shot("chase")
took = drive(70, function()
	for _, unit in Chase.units do
		near = math.min(near, math.sqrt((unit.body.x - Driver.body.x) ^ 2 + (unit.body.z - Driver.body.z) ^ 2))
	end
	return Jobs.current == nil
end, true)
check("the patrol gets close", near < 60, near)
print("  parcel after", took, "s, delivered", data.stats.parcels, "nearest", math.floor(near), "coins", data.coins)
section("caught")
if not Chase.active() then
	Chase.raise(50)
end
Mock.run(0.5)
local coins = data.coins
local waited = 0
while Chase.active() and waited < 40 do
	Mock.run(0.5)
	waited += 0.5
	if Chase.holding > 0.3 and coins >= 0 then
		shot("caught")
		coins = -1
	end
end
check("who stands still is caught", waited < 40 and #Chase.units == 0, waited)
Mock.run(3)
check("the fine is small", data.coins > 0 and not Driver.locked)
section("escape")
Mock.run(16) -- an escape is paid once in 15 seconds
Chase.raise(20)
Mock.run(0.4)
local escapes = data.stats.escapes
for round = 1, 60 do
	-- nobody sees the car: the units are sent far away while the car drives around
	for _, unit in Chase.units do
		unit.body.x, unit.body.z = if Driver.body.x > 0 then -330 else 290, if Driver.body.z > 0 then -300 else 300
	end
	Chase.level = math.max(Chase.level, if round < 24 then 15 else 0)
	drive(0.4, function()
		return false
	end)
	if not Chase.active() then
		break
	end
end
Mock.run(1)
check("the alarm ends", not Chase.active(), Chase.level)
check("an escape is paid", data.stats.escapes == escapes + 1)
section("out of the car")
click("Hud", "Exit", 0.6)
check("outside", not Driver.driving and root.Anchored == false and root.Position.Y > 2)
check("on free ground", City.free(root.Position.X, root.Position.Z, 1))
Mock.run(1.5)
check("the car stays", math.abs(Driver.body.x - car.place.x) < 0.5)
shot("outside")
section("garage")
data.coins = 100000
Data.mark(player, "coins")
Mock.run(0.3)
check("upgrade", (Mock.request(player, "upgrade", "engine")) and data.cars.Breeze.engine == 1)
check("colour", (Mock.request(player, "paint", "5B3FA0")) and player:GetAttribute("Paint") == "5B3FA0")
check("a new car", (Mock.request(player, "buyCar", "Gust")) and data.car == "Gust" and data.coins < 100000 - 14000)
Mock.run(0.5)
check("the new car stands there", services.Workspace.Cars:FindFirstChild("Gust") ~= nil and Driver.stats.top == 132)
click("Hud", "Garage")
find(gui.Windows, "cars").Activated:Fire()
Mock.run(0.4)
shot("garage_rich")
click("Windows", "Close")
section("leaving")
check("another player has a car too", Car.get(other) ~= nil and Car.get(other).place.slot ~= car.place.slot)
Mock.removePlayer(player)
Mock.run(1)
check("saved", Car.get(player) == nil)
section("end")
print(`{passed} passed, {failed} failed`)
if failed > 0 then
	process.exit(1)
end
