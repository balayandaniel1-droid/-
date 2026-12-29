-- lune run tests/film <folder> <rocket> <world> <moment> ... : pictures of a launch, drawn by blender/scene.py
-- moment: "walk" = the view of a walking player, a number = seconds after lift-off, "s900" = studs flown, "l2.5" = levels passed,
-- "top" = the end of the way, "land1.2" = seconds after the beginning of the landing,
-- "look:x,y,z,tx,ty,tz" = a free camera, coordinates from the middle of the landing site (players appear at z = 36)
-- RE_LEVEL = level of the base, RE_FIRST=1 = the very first flight of a new player, RE_HEIGHT = height of the flight in metres,
-- RE_BOOSTS = moments of the boosts ("0.3,0.6"), RE_PETS = pets in the yard ("LavaGolem/Fire,Treant"), RE_EGGS = eggs in the nest
-- "scene:drop:LunarKnight/Fire", "scene:world:Moon", "scene:intro", "scene:rocket:ThunderX", "scene:rebirth", "scene:final" = begins a story
-- scene, "at2.5" = 2.5 seconds after its beginning
-- "show2" = the camera shows pet 2 of the yard, "friend:LavaGolem/Fire" = this pet walks with the player
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Mock = require("./mock")
local Loader = require("./loader")
local Picture = require("./picture")

local folder, rocketId, worldId = process.args[1], process.args[2], process.args[3]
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
Mock.localPlayer = player
services.Players.LocalPlayer = player
Mock.run(0.5)
serverContext.require(server.Services.DataService).get(player).intro = true -- without the opening scene
services.GuiService.TopbarInset = roblox.Rect.new(0, 0, 1280, 36)
services.Lighting.Extra = {}
services.LocalizationService.RobloxLocaleId = "ru-ru"
Mock.side = "client"
Mock.strict = true
local client = Loader.tree("src/client", "Client")
local context = Loader.context(Mock.globals)
Mock.task.spawn(function()
	context.require(client.Main)
end)
Mock.run(3)
local State = context.require(client.Core.State)
local Flight = context.require(client.Flight.Flight)
local ModelInfo = context.require(services.ReplicatedStorage.Shared.ModelInfo)
local data = serverContext.require(server.Services.DataService).get(player)
local Data = serverContext.require(server.Services.DataService)
data.stats.launches = if process.env.RE_FIRST then 0 else 5
data.tutorial = if process.env.RE_FIRST then data.tutorial else 99
data.rockets[rocketId] = true
data.worlds[worldId] = true
if process.env.RE_HEIGHT then
	local model = serverContext.require(services.ReplicatedStorage.Shared.FlightModel)
	local boosts = {}
	for value in string.gmatch(process.env.RE_BOOSTS or "", "[^,]+") do
		table.insert(boosts, tonumber(value))
	end
	model.draw = function()
		return tonumber(process.env.RE_HEIGHT), boosts
	end
end
Data.mark(player, "rockets", "worlds", "stats", "tutorial", "base")
Mock.run(0.5)
local function ask(...)
	local args = { ... }
	Mock.task.spawn(function()
		State.request(table.unpack(args))
	end)
	Mock.run(1.5)
end
ask("equipRocket", rocketId)
for _ = 2, tonumber(process.env.RE_LEVEL) or 1 do
	data.coins = 1e9
	ask("upgradeBase")
end
if process.env.RE_LEVEL then
	data.coins, data.gems = 1e10, 1e4
	for slot, id in { "planter", "lamp", "mushroom", "rover", "dish", "crystal", "globe", "tree" } do
		ask("buyDecor", id)
		ask("placeDecor", tostring(slot), id)
	end
end
for id in string.gmatch(process.env.RE_EGGS or "", "[^,]+") do
	data.eggs[id] = 1
end
local slot = 0
for text in string.gmatch(process.env.RE_PETS or "", "[^,]+") do
	local id, enchant = serverContext.require(Mock.shared.Config.Enchants).split(text)
	slot += 1
	data.pets["f" .. slot], data.enchants["f" .. slot] = id, enchant
	data.found[id] = true
end
if slot > 0 or process.env.RE_EGGS then
	while serverContext.require(Mock.shared.Stats).places(data) < slot do
		data.base.level += 1
	end
	for id in data.worlds do
		data.guardians[id] = true
	end
	Data.mark(player, "pets", "enchants", "eggs", "found", "base")
	serverContext.require(server.Services.PetService).refresh(player)
	for i = 1, slot do
		ask("placePet", "f" .. i, true)
	end
	Mock.run(60)
end
if worldId ~= "Earth" then
	ask("travel", worldId)
	Mock.run(1)
end

local frame = 1 / 30
local function step(seconds)
	for _ = 1, math.max(1, math.floor(seconds / frame + 0.5)) do
		Mock.run(frame, frame)
		Picture.step({ services.Workspace }, Mock.now(), frame)
	end
end
local count = 0
local function shoot(name)
	count += 1
	local path = `{folder}/{string.format("%02d", count)}_{name}.json`
	Picture.write(path, services, ModelInfo, Mock.now())
	local point = Flight.point
	print(
		path,
		Flight.phase,
		if point then `s {math.floor(point.s)} of {math.floor(Flight.curve.length)} level {string.format("%.2f", point.levels)} v {math.floor(point.speed)}` else ""
	)
end
local sceneBegan = 0
local shown: any = nil
local function scene(kind, id)
	local Scenes = context.require(client.Story.Scenes)
	local Pets, Eggs, Enchants = context.require(Mock.shared.Config.Pets), context.require(Mock.shared.Config.Eggs), context.require(Mock.shared.Config.Enchants)
	if shown then
		shown:close()
		shown = nil
	end
	sceneBegan = Mock.now()
	Mock.task.spawn(function()
		if kind == "drop" then
			local petId, enchant = Enchants.split(id)
			local pet = Pets.ById[petId]
			for _, egg in Eggs.List do
				if egg.world == pet.world then
					shown = Scenes.drop(egg, pet, enchant)
					break
				end
			end
		elseif kind == "world" then
			shown = Scenes.world(id, Pets.Guardian[id], 5)
		elseif kind == "rebirth" then
			shown = Scenes.rebirth(rocketId)
		else
			Scenes[kind](id)
		end
	end)
end
for _, moment in { table.unpack(process.args, 4) } do
	local kind0, rest = string.match(moment, "^scene:(%a+):?(.*)$")
	if kind0 then
		scene(kind0, rest)
		continue
	elseif string.match(moment, "^at[%d%.]+$") then
		local till = sceneBegan + (tonumber(string.sub(moment, 3)) :: number)
		while Mock.now() < till do
			step(frame)
		end
		shoot(moment)
		continue
	end
	if moment == "walk" then
		local root = player.Character.HumanoidRootPart
		local camera = services.Workspace.CurrentCamera
		local CFrame = roblox.CFrame
		camera.CFrame = root.CFrame * CFrame.new(0, 5.5, 13) * CFrame.Angles(math.rad(-6), 0, 0)
		camera.FieldOfView = 70
		Mock.run(0.1)
		shoot("walk")
		continue
	end
	if string.match(moment, "^show%d+$") then
		services.Workspace.CurrentCamera.CameraType = roblox.Enum.CameraType.Custom
		Mock.task.spawn(function()
			context.require(client.World.Yard).show("f" .. string.sub(moment, 5))
		end)
		step(1.7)
		shoot(moment)
		step(1)
		continue
	elseif string.sub(moment, 1, 7) == "friend:" then
		data.pets.friend, data.enchants.friend = serverContext.require(Mock.shared.Config.Enchants).split(string.sub(moment, 8))
		ask("companion", "friend")
		local root, camera = player.Character.HumanoidRootPart, services.Workspace.CurrentCamera
		step(2)
		camera.CFrame = roblox.CFrame.lookAt(root.CFrame * roblox.Vector3.new(7, 5, -13), root.CFrame * roblox.Vector3.new(1, 1, 2))
		camera.FieldOfView = 70
		shoot("friend")
		continue
	end
	if string.sub(moment, 1, 5) == "look:" then
		local n = {}
		for value in string.gmatch(string.sub(moment, 6), "[^,]+") do
			table.insert(n, tonumber(value))
		end
		local base = services.Workspace.Map.PersonalBases:FindFirstChild("Base1").Center.CFrame
		for _, item in services.Workspace.Map.PersonalBases:GetChildren() do
			base = if item:GetAttribute("Owner") == 101 then item.Center.CFrame else base
		end
		if worldId ~= "Earth" then
			base = roblox.CFrame.new(services.Workspace.Map.Worlds[worldId].Arrival.CFrame.Position - roblox.Vector3.new(0, 0, 36))
		end
		local camera = services.Workspace.CurrentCamera
		camera.CFrame = roblox.CFrame.lookAt(base * roblox.Vector3.new(n[1], n[2], n[3]), base * roblox.Vector3.new(n[4], n[5], n[6]))
		camera.FieldOfView = 70
		shoot("look")
		continue
	end
	if Flight.phase == "idle" and not Flight.info then
		Mock.task.spawn(function()
			Flight.launch()
		end)
		step(1)
	end
	local kind, value = string.match(moment, "^(%a*)([%d%.%-]*)$")
	local goal = tonumber(value) or 0
	local reached: () -> boolean
	if kind == "s" or kind == "l" then
		reached = function()
			local point = Flight.point
			return point ~= nil and (if kind == "s" then point.s else point.levels) >= goal
		end
	elseif kind == "top" then
		reached = function()
			local point, curve = Flight.point, Flight.curve
			return point ~= nil and point.s > curve.length - 1.5
		end
	elseif kind == "land" then
		reached = function()
			return Flight.phase == "landing" and services.Workspace:GetServerTimeNow() >= Flight.stage.liftoff + goal
		end
	else
		reached = function()
			return services.Workspace:GetServerTimeNow() >= Flight.info.liftoff + goal - frame / 2
		end
	end
	local limit = 0
	while not reached() and limit < 3000 do
		step(frame)
		limit += 1
	end
	shoot(moment)
end
for _, text in Mock.errors do
	print("ERROR", text)
end
for _, text in Mock.warnings do
	print("WARNING", text)
end
process.exit(if #Mock.errors == 0 then 0 else 1)
