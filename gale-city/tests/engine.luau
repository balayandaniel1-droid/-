-- The real client and the real server of the city on a real Roblox server: python3 tools/roblox.py engine [width x height]
-- The scripts arrive as a file (tools/roblox.py packs them) and live only in this session: nothing is saved or published.
-- There are no players in such a session, so the player, the remotes and the stores are stand-ins.
-- Everything else is the engine: instances, layout of the interface, tweens, sounds, models, time.
local input = ...
local WIDTH, HEIGHT, TOPBAR = tonumber("{WIDTH}") or 750, tonumber("{HEIGHT}") or 402, 58
local REAL = game
local LogService = game:GetService("LogService")
local StarterGui = game:GetService("StarterGui")
local SerializationService = game:GetService("SerializationService")

local out = { errors = {}, layout = {}, done = {} }
local seen: { [string]: number } = {}
local function report(list: { string }, text: string)
	seen[text] = (seen[text] or 0) + 1
	if seen[text] == 1 and #list < 60 then
		table.insert(list, string.sub(text, 1, 400))
	end
end
LogService.MessageOut:Connect(function(text, kind)
	if kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning then
		report(out.errors, kind.Name .. ": " .. text)
	end
end)
local function check(name: string, ok: any, detail: any?)
	if ok then
		table.insert(out.done, name)
	else
		report(out.errors, "FAIL " .. name .. (if detail ~= nil then " -> " .. tostring(detail) else ""))
	end
end

---------------------------------------------------------------- stand-ins
local function signal()
	local handlers = {}
	local self = {}
	function self:Connect(fn)
		handlers[fn] = true
		return {
			Disconnect = function()
				handlers[fn] = nil
			end,
		}
	end
	function self:Once(fn)
		local connection
		connection = self:Connect(function(...)
			connection.Disconnect()
			fn(...)
		end)
		return connection
	end
	function self:Fire(...)
		for fn in table.clone(handlers) do
			task.spawn(fn, ...)
		end
	end
	return self
end
-- Something real with a few own members.
local function proxy(real: any, own: { [string]: any }): any
	return setmetatable({}, {
		__index = function(_, key)
			if own[key] ~= nil then
				return own[key]
			end
			local value = real[key]
			return if type(value) == "function"
				then function(_, ...)
					return value(real, ...)
				end
				else value
		end,
		__newindex = function(_, key, value)
			if own[key] ~= nil then
				own[key] = value
			else
				real[key] = value
			end
		end,
	})
end
local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end

local players = { list = {}, PlayerAdded = signal(), PlayerRemoving = signal(), CharacterAutoLoads = false }
local rig: Model? = nil
local function newPlayer(id: number, name: string)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = StarterGui -- the interface is measured only under a gui service
	local own = { UserId = id, Name = name, DisplayName = name, Parent = players, Folder = folder, CharacterAdded = signal() }
	local player = {}
	function own.LoadCharacterAsync()
		if own.Character then
			own.Character:Destroy()
		end
		local character = (rig :: Model):Clone()
		character.Name = name
		if own.RespawnLocation then
			character:PivotTo(own.RespawnLocation.CFrame + Vector3.new(0, 3, 0))
		end
		character.Parent = workspace
		own.Character = character
		own.CharacterAdded:Fire(character)
	end
	function own.GetNetworkPing()
		return 0.05
	end
	function own.Kick(_, text)
		check("nobody is kicked", false, text)
	end
	return setmetatable(player, {
		__index = function(_, key)
			if own[key] ~= nil or key == "Character" or key == "RespawnLocation" or key == "Parent" then
				return own[key]
			end
			local value = (folder :: any)[key]
			return function(_, ...)
				return value(folder, ...)
			end
		end,
		__newindex = function(_, key, value)
			own[key] = value
		end,
		__tostring = function()
			return name
		end,
	})
end
local function playersFor(localPlayer: any?)
	return proxy(REAL:GetService("Players"), {
		LocalPlayer = localPlayer,
		CharacterAutoLoads = false,
		PlayerAdded = players.PlayerAdded,
		PlayerRemoving = players.PlayerRemoving,
		GetPlayers = function()
			return table.clone(players.list)
		end,
		GetPlayerByUserId = function(_, id)
			for _, player in players.list do
				if player.UserId == id then
					return player
				end
			end
			return nil
		end,
	})
end

local Net = {}
local hero -- the player of the client
Net.Request = {
	InvokeServer = function(_, ...)
		task.wait(0.05)
		local answer = table.pack((Net.Request :: any).OnServerInvoke(hero, ...))
		for i = 1, answer.n do
			answer[i] = copy(answer[i])
		end
		return table.unpack(answer, 1, answer.n)
	end,
}
local function remote(late: number)
	local self = { OnClientEvent = signal(), OnServerEvent = signal() }
	function self:FireClient(player, ...)
		if player == hero then
			local args = table.pack(...)
			for i = 1, args.n do
				args[i] = copy(args[i])
			end
			task.delay(late, self.OnClientEvent.Fire, self.OnClientEvent, table.unpack(args, 1, args.n))
		end
	end
	function self:FireAllClients(...)
		self:FireClient(hero, ...)
	end
	function self:FireServer(...)
		self.OnServerEvent:Fire(hero, ...)
	end
	return self
end
Net.Push, Net.Drive = remote(0.03), remote(0.03)

local stores: { [string]: { [string]: any } } = {}
local function store(_, name: string)
	stores[name] = stores[name] or {}
	local data = stores[name]
	return {
		GetAsync = function(_, key)
			return copy(data[key])
		end,
		SetAsync = function(_, key, value)
			data[key] = copy(value)
		end,
		UpdateAsync = function(_, key, change)
			task.wait(0.05)
			local value = change(copy(data[key]))
			if value ~= nil then
				data[key] = copy(value)
			end
			return copy(value)
		end,
		GetSortedAsync = function()
			local list = {}
			for key, value in data do
				table.insert(list, { key = key, value = value })
			end
			table.sort(list, function(a, b)
				return a.value > b.value
			end)
			return {
				GetCurrentPage = function()
					return list
				end,
			}
		end,
	}
end

---------------------------------------------------------------- the city
local pack = SerializationService:DeserializeInstancesAsync(input.BinaryInput)[1]
pack.Parent = REAL:GetService("ReplicatedStorage")
-- Another game lives in this place: its world is taken away for the length of the session.
for _, item in workspace:GetChildren() do
	if not item:IsA("Terrain") and not item:IsA("Camera") then
		item:Destroy()
	end
end
pack.Map.Parent = workspace
local keys: { [string]: boolean } = {}
local clicks: { [Instance]: { () -> () } } = {}
local RunService = REAL:GetService("RunService")
local function gameFor(isClient: boolean): any
	local side = if isClient then pack.Client else pack.Server
	local steps = {}
	local services = {
		Players = playersFor(if isClient then hero else nil),
		ReplicatedStorage = proxy(REAL:GetService("ReplicatedStorage"), { Shared = side.Shared, Models = pack.Models }),
		DataStoreService = { GetDataStore = store, GetOrderedDataStore = store },
		RunService = proxy(RunService, {
			PreRender = RunService.Heartbeat,
			IsServer = function()
				return not isClient
			end,
			IsStudio = function()
				return false
			end,
			BindToRenderStep = function(_, name, _, fn)
				steps[name] = RunService.Heartbeat:Connect(fn)
			end,
			UnbindFromRenderStep = function(_, name)
				if steps[name] then
					steps[name]:Disconnect()
					steps[name] = nil
				end
			end,
		}),
		UserInputService = proxy(REAL:GetService("UserInputService"), {
			TouchEnabled = HEIGHT < 500,
			GamepadEnabled = false,
			IsKeyDown = function(_, key)
				return keys[key.Name] == true
			end,
		}),
		GuiService = proxy(REAL:GetService("GuiService"), { TopbarInset = Rect.new(162, 0, WIDTH, TOPBAR), TouchControlsEnabled = true }),
		StarterGui = proxy(StarterGui, { SetCoreGuiEnabled = function() end, SetCore = function() end }),
		LocalizationService = proxy(REAL:GetService("LocalizationService"), { RobloxLocaleId = "ru-ru" }),
	}
	return proxy(REAL, {
		GetService = function(_, name)
			return services[name] or REAL:GetService(name)
		end,
		IsLoaded = function()
			return true
		end,
		BindToClose = function() end,
	})
end
local Env = require(pack.Env)
Env.net = Net
Env.screen = Vector2.new(WIDTH, HEIGHT)
function Env.clicked(button)
	return {
		Connect = function(_, fn)
			clicks[button] = clicks[button] or {}
			table.insert(clicks[button], fn)
			return button.Activated:Connect(fn)
		end,
	}
end

---------------------------------------------------------------- start
local camera = Instance.new("Camera")
camera.Parent = workspace
workspace.CurrentCamera = camera
rig = REAL:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
Env.Server = gameFor(false)
require(pack.Server.Server.Main)
hero = newPlayer(101, "Nova")
Env.Client = gameFor(true)
local gui = Instance.new("Folder")
gui.Name = "PlayerGui"
gui.Parent = hero.Folder
table.insert(players.list, hero)
players.PlayerAdded:Fire(hero)
local Client = pack.Client.Client
task.spawn(require, Client.Main)

local function wait(limit: number, condition: () -> any): boolean
	local began = os.clock()
	while os.clock() - began < limit do
		if condition() then
			return true
		end
		task.wait()
	end
	return false
end
local began = os.clock()
check(
	"loading screen appears",
	wait(5, function()
		return gui:FindFirstChild("Loading")
	end)
)
check(
	"loading screen goes away",
	wait(30, function()
		return not gui:FindFirstChild("Loading")
	end)
)
out.loading = math.round((os.clock() - began) * 10) / 10
local City = require(pack.Client.Shared.City)
local Driver, Chase, Jobs = require(Client.Drive.Driver), require(Client.Drive.Chase), require(Client.World.Jobs)
local State, Kit = require(Client.Core.State), require(Client.UI.Kit)
local data = require(pack.Server.Server.Services.DataService).get(hero)
check("profile", data ~= nil and State.data ~= nil)

---------------------------------------------------------------- the interface as the engine lays it out
local function visible(item: Instance): boolean
	while item ~= gui do
		if item:IsA("GuiObject") and not item.Visible or item:IsA("ScreenGui") and not item.Enabled then
			return false
		end
		item = item.Parent :: Instance
	end
	return true
end
local function inspect(name: string)
	for _, item in gui:GetDescendants() do
		if not (item:IsA("TextLabel") or item:IsA("TextButton")) or item.Text == "" or item.Name == "Studs" or item.TextTransparency > 0.9 or not visible(item) then
			continue
		end
		local screen = item:FindFirstAncestorOfClass("ScreenGui")
		if not screen or not screen:FindFirstChild("Root") then
			continue -- a sign in the world
		end
		local at, size, text = item.AbsolutePosition, item.AbsoluteSize, item.TextBounds
		local where = `{name}: {screen.Name}…{(item.Parent :: Instance).Name}.{item.Name} "{item.Text}"`
		if text.X > size.X + 1.5 and item.AutomaticSize == Enum.AutomaticSize.None then
			report(out.layout, `{where} is {math.round(text.X)} wide in a box of {math.round(size.X)}`)
		elseif item.TextWrapped and text.Y > size.Y + 3 then
			report(out.layout, `{where} is {math.round(text.Y)} high in a box of {math.round(size.Y)}`)
		end
	end
end
local function find(root: Instance, name: string): any
	local item = root:FindFirstChild(name, true)
	if not item then
		error("no element " .. name)
	end
	return item
end
local function click(root: string, name: string, pause: number?)
	local home: Instance = find(gui, root)
	if name == "Close" then
		home = find(home, Kit.openWindow())
	end
	local item = find(home, name)
	local button = if item:IsA("GuiButton") then item else item:FindFirstChild("Face")
	check("button " .. name, visible(item) and clicks[button] ~= nil)
	for _, fn in clicks[button] or {} do
		task.spawn(fn)
	end
	task.wait(pause or 0.5)
	inspect(name)
end

local calm = true
local stuck, back = 0, 0
local function drive(limit: number, done: () -> boolean): boolean
	local ends = os.clock() + limit
	while os.clock() < ends do
		if done() then
			table.clear(keys)
			return true
		end
		if calm and Chase.active() then
			Chase.level = 0.01
			for _, unit in Chase.units do
				unit.body.x, unit.body.z = if Driver.body.x > 0 then -330 else 290, if Driver.body.z > 0 then -300 else 300
			end
		end
		local b, goal = Driver.body, Jobs.goal
		if goal then
			local far = math.sqrt((goal.x - b.x) ^ 2 + (goal.z - b.z) ^ 2)
			local points = City.route(b.x, b.z, goal.x, goal.z)
			table.insert(points, Vector2.new(goal.x, goal.z))
			local reach, ax, az = 16 + math.max(0, b.speed) * 0.35, goal.x, goal.z
			for i = 2, #points do
				local a, c = points[i - 1], points[i]
				local way = (c - a).Magnitude
				if way >= reach then
					local p = a:Lerp(c, reach / way)
					ax, az = p.X - (c.Y - a.Y) / way * City.LANE * 0.8, p.Y + (c.X - a.X) / way * City.LANE * 0.8
					break
				end
				reach -= way
			end
			local off = (math.atan2(-(ax - b.x), -(az - b.z)) - b.yaw + math.pi) % (2 * math.pi) - math.pi
			stuck = if math.abs(b.speed) < 4 and far > 18 then stuck + 1 / 60 else 0
			if stuck > 1 then
				stuck, back = 0, 0.9
			end
			back -= 1 / 60
			if back > 0 then
				off = -off
			end
			local stop = far < 62 and b.speed > far * 0.75
			local top = if math.abs(off) > 0.5 then 26 else 62
			table.clear(keys)
			keys.S = back > 0 or stop and b.speed > 1 or b.speed > top + 8
			keys.W = not keys.S and not stop and b.speed < top
			keys.A, keys.D = off > 0.08, off < -0.08
		end
		task.wait()
	end
	table.clear(keys)
	return false
end

---------------------------------------------------------------- the round
local ok, trouble = pcall(function()
	inspect("start")
	local solid, count = 0, 0
	for _, item in workspace.Scenery:GetDescendants() do
		if item:IsA("BasePart") then
			count += 1
			if item.Size.Magnitude < 0.02 then
				solid += 1
			end
		end
	end
	out.scenery = count
	check("houses are there", count > 300 and solid == 0, `{count} {solid}`)
	click("Talk", "Ok")
	click("Hud", "Garage")
	for _, tab in { "tuning", "paint" } do
		click("Windows", tab)
	end
	click("Windows", "Close")
	click("Hud", "Settings")
	click("Windows", "Close")
	if not Driver.near() then
		click("Hud", "Walk", 1.5)
	end
	click("Hud", "Walk", 1)
	check("driving", Driver.driving and hero.Character.HumanoidRootPart.Position.Y < -5)
	inspect("drive")
	task.wait(8)
	click("Hud", "taxi")
	check(
		"passenger",
		drive(60, function()
			return Jobs.current ~= nil and Jobs.current.stage == "carry"
		end)
	)
	task.wait(0.4)
	inspect("trip")
	check(
		"trip",
		drive(70, function()
			return Jobs.current == nil
		end)
	)
	check("paid", data.stats.rides == 1 and State.data.coins == data.coins, data.coins)
	calm = false
	Chase.raise(80)
	task.wait(0.6)
	inspect("chase")
	check("three patrols", #Chase.units == 3 and #workspace.Cars:GetChildren() > 3)
	check(
		"caught",
		wait(40, function()
			return not Chase.active()
		end)
	)
	inspect("fine")
	task.wait(2.6)
	click("Hud", "Exit", 1)
	check("outside", not Driver.driving and hero.Character.HumanoidRootPart.Position.Y > 1)
	-- how long the scripts of one frame take (the server draws nothing)
	local stats = REAL:GetService("Stats")
	out.heartbeat = math.round(stats.HeartbeatTimeMs * 100) / 100
	out.instances = #workspace:GetDescendants()
end)
if not ok then
	report(out.errors, "STOP " .. tostring(trouble))
end
return out
