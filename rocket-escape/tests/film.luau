-- lune run tests/film <folder> <rocket> <world> <moment> ... : pictures of a launch, drawn by blender/scene.py
-- moment: "walk" = the view of a walking player, a number = seconds after lift-off, "s900" = studs flown,
-- "look:x,y,z,tx,ty,tz" = a free camera, coordinates from the middle of the landing site (players appear at z = 36)
-- RE_LEVEL = level of the base, RE_FIRST=1 = the very first flight of a new player, RE_BEST=1 = every upgrade is bought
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
Mock.new("PlayerGui").Parent = player
Mock.localPlayer = player
services.Players.LocalPlayer = player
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
if process.env.RE_BEST then
	for _, upgrade in context.require(services.ReplicatedStorage.Shared.Config.Upgrades).List do
		data.upgrades[upgrade.id] = upgrade.max
	end
end
Data.mark(player, "rockets", "worlds", "stats", "tutorial", "base", "upgrades")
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
	local sim = Flight.sim
	print(path, Flight.phase, if sim then `s {math.floor(sim.s)} v {math.floor(sim.v)} fuel {math.floor(sim.fuel * 10) / 10}` else "")
end
for _, moment in { table.unpack(process.args, 4) } do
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
			context.require(client.UI.Hud).launch()
		end)
		step(1)
	end
	if string.sub(moment, 1, 1) == "s" then
		local goal = tonumber(string.sub(moment, 2))
		local limit = 0
		while (not Flight.sim or Flight.sim.s < goal) and limit < 3000 do
			step(frame)
			limit += 1
		end
	else
		while services.Workspace:GetServerTimeNow() < Flight.info.liftoff + (tonumber(moment) or 0) - frame / 2 do
			step(frame)
		end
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
