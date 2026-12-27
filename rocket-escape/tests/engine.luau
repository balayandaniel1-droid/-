-- The real client and the real server together on a real Roblox server: python3 tools/roblox.py engine <part> <width> <height>
-- There are no players in such a session, so the player, the remotes and the stores are stand-ins.
-- Everything else is the engine: instances, layout of the interface, tweens, sounds, models, time.
-- The place is a test build with the sources of the scripts in ReplicatedStorage.Sources, it is never published.
local PART, WIDTH, HEIGHT, TOPBAR = "{PART}", tonumber("{WIDTH}") or 750, tonumber("{HEIGHT}") or 402, 58
local REAL = game
local LogService = game:GetService("LogService")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local StarterPlayerScripts = game:GetService("StarterPlayer").StarterPlayerScripts
local ServerScripts = game:GetService("ServerScriptService")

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
	if not ok then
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
Net.Push = { OnClientEvent = signal() }
function Net.Push:FireClient(player, name, data)
	if player == hero then
		task.delay(0.03, Net.Push.OnClientEvent.Fire, Net.Push.OnClientEvent, name, copy(data))
	end
end
function Net.Push:FireAllClients(name, data)
	Net.Push:FireClient(hero, name, data)
end
Net.Flight = { OnServerEvent = signal() }
function Net.Flight:FireServer(...)
	task.delay(0.03, Net.Flight.OnServerEvent.Fire, Net.Flight.OnServerEvent, hero, ...)
end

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

---------------------------------------------------------------- scripts
local clicks: { [Instance]: { () -> () } } = {}
local PATCHES = {
	-- The screen of a session is always 800 x 600.
	{ "Kit", "probe%.AbsoluteSize", "SCREEN" },
	{ "Kit", "UDim2%.fromScale%(1 / Kit%.scale, 1 / Kit%.scale%)", "UDim2.fromOffset(SCREEN.X / Kit.scale, SCREEN.Y / Kit.scale)" },
	-- Nobody can touch a button here.
	{ "", "([%w_%.]+)%.Activated:Connect%(", "CLICKED(%1):Connect(" },
	{ "BaseService", "leaderstats%.Parent = player", "leaderstats.Parent = player.Folder" },
	{ "", "IsDescendantOf%(game%)", "IsDescendantOf(ENGINE)" },
	-- A session has no physics, so a humanoid without health does not notice that it is dead.
	{ "BaseService", "humanoid%.Died:Once%(", "DIED(humanoid):Once(" },
}
local ROOTS = {
	[ServerScripts.Server] = RS.Sources.server,
	[StarterPlayerScripts.Client] = RS.Sources.client,
	[RS.Shared] = RS.Sources.shared,
}
local function context(side: string)
	local cache = {}
	local steps = {}
	local isClient = side == "client"
	local services = {
		Players = playersFor(if isClient then hero else nil),
		DataStoreService = { GetDataStore = store, GetOrderedDataStore = store },
		RunService = proxy(REAL:GetService("RunService"), {
			PreRender = REAL:GetService("RunService").Heartbeat,
			IsServer = function()
				return not isClient
			end,
			IsStudio = function()
				return false
			end,
			BindToRenderStep = function(_, name, _, fn)
				steps[name] = REAL:GetService("RunService").Heartbeat:Connect(fn)
			end,
			UnbindFromRenderStep = function(_, name)
				if steps[name] then
					steps[name]:Disconnect()
					steps[name] = nil
				end
			end,
		}),
		UserInputService = proxy(REAL:GetService("UserInputService"), { TouchEnabled = HEIGHT < 500, KeyboardEnabled = HEIGHT >= 500 }),
		GuiService = proxy(REAL:GetService("GuiService"), { TopbarInset = Rect.new(162, 0, WIDTH, TOPBAR), TouchControlsEnabled = true }),
		StarterGui = proxy(StarterGui, { SetCoreGuiEnabled = function() end, SetCore = function() end }),
		LocalizationService = proxy(REAL:GetService("LocalizationService"), { RobloxLocaleId = "ru-ru" }),
	}
	local env = {
		game = proxy(REAL, {
			GetService = function(_, name)
				return services[name] or REAL:GetService(name)
			end,
			IsLoaded = function()
				return true
			end,
			BindToClose = function() end,
		}),
		ENGINE = REAL,
		DIED = function(humanoid)
			local died = signal()
			humanoid.HealthChanged:Connect(function(health)
				if health <= 0 then
					died:Fire()
				end
			end)
			return died
		end,
		SCREEN = Vector2.new(WIDTH, HEIGHT),
		CLICKED = function(button)
			return {
				Connect = function(_, fn)
					clicks[button] = clicks[button] or {}
					table.insert(clicks[button], fn)
					return button.Activated:Connect(fn)
				end,
			}
		end,
	}
	function env.require(module)
		if module == RS.Shared.Net then
			return Net
		elseif cache[module] then
			return cache[module][1]
		end
		local path, node = {}, module
		while not ROOTS[node] do
			table.insert(path, 1, node.Name)
			node = node.Parent
		end
		local source = ROOTS[node]
		for _, name in path do
			source = source[name]
		end
		local text = source.Value
		for _, patch in PATCHES do
			if patch[1] == "" or patch[1] == module.Name then
				local count
				text, count = string.gsub(text, patch[2], patch[3])
				if patch[1] ~= "" and count == 0 then
					error(`the patch of {module.Name} does not fit: {patch[2]}`)
				end
			end
		end
		local chunk, err = loadstring(text, "=" .. table.concat(path, "."))
		if not chunk then
			error(err)
		end
		setfenv(chunk, setmetatable({ script = module }, { __index = env }))
		cache[module] = { chunk() }
		return cache[module][1]
	end
	setmetatable(env, { __index = getfenv() })
	return env
end

---------------------------------------------------------------- start
local camera = Instance.new("Camera")
camera.Parent = workspace
workspace.CurrentCamera = camera
rig = REAL:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
local server = context("server")
if PART == "events" then
	local Events = server.require(RS.Shared.Config.Events)
	Events.FIRST_DELAY, Events.PAUSE = 6, 1
	for _, event in Events.List do
		event.time = 14
	end
end
server.require(ServerScripts.Server.Main)
hero = newPlayer(101, "Nova")
local gui = Instance.new("Folder")
gui.Name = "PlayerGui"
gui.Parent = hero.Folder
table.insert(players.list, hero)
players.PlayerAdded:Fire(hero)
local Client = StarterPlayerScripts.Client
local client = context("client")
task.spawn(client.require, Client.Main)

local function wait(limit: number, condition: () -> any): boolean
	local began = os.clock()
	while os.clock() - began < limit do
		if condition() then
			return true
		end
		task.wait(0.05)
	end
	return false
end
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
local Data = server.require(ServerScripts.Server.Services.DataService)
local data = Data.get(hero)
local Kit = client.require(Client.UI.Kit)
local State = client.require(Client.Core.State)
local Flight = client.require(Client.Flight.Flight)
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
		-- Where the letters are.
		local free = size.X - text.X
		local left = at.X + (if item.TextXAlignment == Enum.TextXAlignment.Left then 0 elseif item.TextXAlignment == Enum.TextXAlignment.Right then free else free / 2)
		local top = at.Y + (size.Y - text.Y) / 2
		local low, high, rolling = Vector2.new(-1, -1), Vector2.new(WIDTH + 1, HEIGHT + 1), false
		local parent = item.Parent :: Instance
		while parent ~= screen do
			if parent:IsA("ScrollingFrame") then
				rolling = true
			end
			parent = parent.Parent :: Instance
		end
		if not rolling and (left < low.X or left + text.X > high.X or top < low.Y - 3 or top + text.Y > high.Y + 3) then
			report(out.layout, `{where} is outside of the screen: {math.round(left)},{math.round(top)} {math.round(text.X)}x{math.round(text.Y)}`)
		end
	end
	table.insert(out.done, name)
end
local function press(item: any, pause: number?): boolean
	local button = if item and not clicks[item] then item:FindFirstChild("Face") else item
	if not button or not clicks[button] then
		return false
	end
	for _, fn in clicks[button] do
		task.spawn(fn)
	end
	task.wait(pause or 0.5)
	return true
end
local function click(root: Instance, name: string, pause: number?)
	check(`button {name} in {root.Name}`, press(root:FindFirstChild(name, true), pause))
end
local function page(window: string, tab: string): Instance
	return (gui.Windows:FindFirstChild(window, true) :: any).Body[tab]
end
local function mark(...)
	Data.mark(hero, ...)
	task.wait(0.4)
end
local function fly(seconds: number)
	check(
		"flight begins",
		wait(12, function()
			return Flight.phase == "flight"
		end),
		Flight.phase
	)
	task.wait(seconds)
	Flight.land()
	check(
		"flight ends",
		wait(8, function()
			return Flight.phase == "idle"
		end),
		Flight.phase
	)
	task.wait(0.6)
end
local function rich()
	data.coins, data.gems, data.rp = 48_600_000, 730, 64
	data.stats.bestDistance, data.stats.launches, data.stats.totalDistance = 21_000, 64, 312_000
	data.upgrades = { power = 14, fuel = 9, speed = 20, control = 5, coins = 11 }
	for i, pet in client.require(RS.Shared.Config.Pets).List do
		data.pets[tostring(500 + i)] = if i <= 9 then pet.id else nil
	end
	data.equipped = { "503", "507" }
	data.base.level = 2
	mark("coins", "gems", "rp", "stats", "upgrades", "pets", "equipped", "base")
end

---------------------------------------------------------------- parts
local PARTS = {}
function PARTS.first()
	inspect("greeting")
	click(gui.Tutorial, "Button")
	click(gui.Tutorial, "Button")
	inspect("way to the pad")
	click(gui.Hud, "Launch", 1.5)
	check("countdown", Flight.phase == "countdown", Flight.phase)
	inspect("countdown")
	wait(5, function()
		return workspace:GetServerTimeNow() > Flight.info.liftoff - 0.05
	end)
	click(gui.Flight, "Start", 0.4)
	inspect("start")
	check("start is noticed", Flight.quality ~= nil and Flight.quality > 0, Flight.quality)
	check(
		"flight begins",
		wait(6, function()
			return Flight.phase == "flight"
		end),
		Flight.phase
	)
	task.wait(4)
	inspect("flight")
	check(
		"flight ends",
		wait(60, function()
			return Flight.phase == "idle"
		end),
		Flight.phase
	)
	task.wait(2.5)
	inspect("results")
	check("first launch is counted", data.stats.launches == 1 and data.coins > 0, data.coins)
	out.first = { m = data.stats.bestDistance, coins = data.coins }
	click(gui.Flight, "Close")
	inspect("hud")
	click(gui.Hud, "Upgrades", 0.8)
	inspect("first upgrade")
	click(gui.Windows:FindFirstChild("power", true), "Button", 0.8)
	check("upgrade is bought", data.upgrades.power == 1)
	click(gui.Windows, "Close", 0.8)
	inspect("fly again")
	-- The player leaves: everything is saved and the technical report is written.
	task.wait(1)
	hero.Parent = nil
	table.clear(players.list)
	players.PlayerRemoving:Fire(hero)
	task.wait(1.5)
	local saved = stores.Profiles_v1.u_101
	check("the visit is saved", saved and saved.data and saved.data.stats.launches == 1 and saved.data.upgrades.power == 1)
	local _, technical = next(stores.Reports_v1 or {})
	check("report", technical ~= nil)
	out.report = technical
end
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
local function windows()
	inspect("hud")
	for _, entry in WINDOWS do
		for _, tab in entry[2] do
			Kit.open(entry[1], tab)
			task.wait(0.7)
			check(`window {entry[1]} {tab}`, Kit.openWindow() == entry[1] and page(entry[1], tab).Visible)
			inspect(entry[1] .. " " .. tab)
		end
	end
	Kit.close()
	task.wait(0.4)
end
function PARTS.windows()
	rich()
	windows()
end
function PARTS.english()
	rich()
	Kit.open("Settings")
	task.wait(0.6)
	for _, item in (gui.Windows:FindFirstChild("lang", true) :: any):GetDescendants() do
		if item.Name == "Button" and item.LayoutOrder == 2 then
			press(item, 1)
		end
	end
	check("language", client.require(Client.Core.Locale).language() == "en" and data.settings.lang == "en", data.settings.lang)
	windows()
end
function PARTS.buying()
	local Config = RS.Shared.Config
	rich()
	data.coins, data.gems, data.rp = 5e10, 5000, 9000
	mark("coins", "gems", "rp")
	Kit.open("Worlds")
	task.wait(0.6)
	click(page("Worlds", "Worlds"):FindFirstChild("Mars", true) :: Instance, "Button", 0.8)
	check("Mars is open", data.worlds.Mars)
	click(page("Worlds", "Worlds"):FindFirstChild("Mars", true) :: Instance, "Button", 1.5)
	check("travel to Mars", hero:GetAttribute("World") == "Mars", hero:GetAttribute("World"))
	inspect("Mars")
	for _, world in client.require(Config.Worlds).List do
		data.worlds[world.id] = true
	end
	mark("worlds")
	for _, capsule in client.require(Config.Pets).Capsules do
		Kit.open("Pets", "Capsules")
		task.wait(0.6)
		click(page("Pets", "Capsules"):FindFirstChild(capsule.id, true) :: Instance, "Button", 3.6)
		check("capsule " .. capsule.id, gui.Overlay:FindFirstChild("Hatch", true))
		inspect("capsule " .. capsule.id)
		task.wait(2.6)
	end
	Kit.open("Upgrades", "Research")
	for _, node in client.require(Config.Tech).List do
		check("research " .. node.id, State.request("buyTech", node.id))
		task.wait(0.22)
	end
	inspect("Research done")
	Kit.close()
	for level = 3, 4 do
		check("base " .. level, State.request("upgradeBase"))
		task.wait(0.55)
	end
	for i, decor in client.require(Config.Base).Decor do
		check("decor " .. decor.id, State.request("buyDecor", decor.id))
		task.wait(0.32)
		if i > 2 then
			check("place " .. decor.id, State.request("placeDecor", tostring(i - 2), decor.id))
		end
	end
	Kit.open("Base", "Base")
	task.wait(0.8)
	inspect("Base full")
	data.coins = 2e8
	mark("coins")
	Kit.open("Upgrades", "Rebirth")
	task.wait(0.6)
	click(page("Upgrades", "Rebirth"), "Button", 0.6)
	inspect("rebirth question")
	for _, item in (gui.Overlay:FindFirstChild("Box", true) :: any):GetDescendants() do
		if item.Name == "Button" and item.Position.X.Scale > 0 then
			press(item, 2.4)
			break
		end
	end
	check("rebirth", data.rebirths == 1, data.rebirths)
	inspect("rebirth")
end
local function go(target: Vector3)
	hero.Character:PivotTo(CFrame.new(target + Vector3.new(0, 3, 0)))
	task.wait(0.3)
end
function PARTS.events()
	rich()
	local port = workspace.Map.SharedSpaceport
	local Tags = REAL:GetService("CollectionService")
	local seen = {}
	for _ = 1, 4 do
		wait(20, function()
			return workspace:GetAttribute("EventId") and not seen[workspace:GetAttribute("EventId")]
		end)
		local id = tostring(workspace:GetAttribute("EventId"))
		seen[id] = true
		task.wait(0.8)
		inspect("event " .. id)
		Kit.open("Events")
		task.wait(0.7)
		inspect("Events " .. id)
		Kit.close()
		local coins = data.coins
		if id == "MeteorShower" then
			go(Tags:GetTagged("Pickup")[1].Position)
			check(
				"meteor is taken",
				wait(3, function()
					return data.coins > coins
				end)
			)
		elseif id == "GalaxyPortal" then
			go(port.Portal.Position)
			check("portal is open", State.request("enterPortal"))
			task.wait(1)
			check("in the galaxy", hero:GetAttribute("World") == "Galaxy", hero:GetAttribute("World"))
			go(Tags:GetTagged("Pickup")[1].Position)
			check(
				"orb is taken",
				wait(3, function()
					return data.coins > coins
				end)
			)
			check("home from the galaxy", State.request("leavePortal"))
		elseif id == "SpaceRace" then
			check("to the pad", State.request("goToPad"))
			click(gui.Hud, "Launch", 0.3)
			fly(2)
			click(gui.Flight, "Close")
			inspect("race")
		end
		task.wait(0.6)
		inspect("after " .. id)
	end
	check("every event was seen", seen.MeteorShower and seen.DoubleCoins and seen.SpaceRace and seen.GalaxyPortal)
end
function PARTS.trial()
	rich()
	data.worlds.Mars = true
	mark("worlds")
	check("travel", State.request("travel", "Mars"))
	task.wait(1.2)
	local mars = workspace.Map.Worlds.Mars
	-- Relics and the trial, as if somebody walked there.
	for _, relic in mars.Relics:GetChildren() do
		go(relic.Position)
		check(
			"relic " .. relic.Name,
			wait(3, function()
				return data.relics["Mars_" .. relic.Name]
			end)
		)
	end
	go(mars.Trial["0"].Position)
	local Interact = client.require(Client.World.Interact)
	local points, over = 0, false
	State.on("trialPoint", function(index)
		points = index
	end)
	State.on("trialEnd", function(reward)
		over = reward ~= nil
	end)
	check("trial begins", State.request("trial", "Mars"))
	Interact.trial:fire({ world = "Mars", index = 1, total = #mars.Trial:GetChildren() - 1, endsAt = os.clock() + 60, folder = mars.Trial })
	inspect("trial")
	for index = 1, #mars.Trial:GetChildren() - 1 do
		go(mars.Trial[tostring(index)].Position)
		check(
			"checkpoint " .. index,
			wait(12, function()
				return points > index or over
			end),
			points
		)
	end
	check(
		"trial is won",
		wait(4, function()
			return data.trials.Mars
		end)
	)
	inspect("trial is over")
	-- A fall: the character comes back.
	local old = hero.Character
	old.Humanoid.Health = 0
	check(
		"a new character",
		wait(8, function()
			return hero.Character and hero.Character ~= old and hero.Character.Parent
		end)
	)
	task.wait(0.8)
	click(gui.Hud, "Launch", 0.4)
	fly(2)
end
function PARTS.others()
	rich()
	local bob = newPlayer(202, "Bob")
	table.insert(players.list, bob)
	players.PlayerAdded:Fire(bob)
	check(
		"Bob has a base",
		wait(10, function()
			return Data.get(bob) and bob.Character and bob:GetAttribute("Loaded")
		end)
	)
	local theirs = Data.get(bob)
	local function ask(...): (boolean, any?)
		return Net.Request.OnServerInvoke(bob, ...)
	end
	theirs.pets["1"], theirs.pets["2"] = "GalaxyFox", "SolarPhoenix"
	theirs.equipped = { "1", "2" }
	Data.mark(bob, "pets", "equipped")
	check("visit", State.request("visit", 202))
	task.wait(1)
	inspect("visit")
	for _, id in { "StarterRocket", "ThunderX", "DarkMatter", "Infinity", "UniverseOne" } do
		theirs.rockets[id], theirs.rocket = true, id
		check(
			"Bob starts " .. id,
			wait(6, function()
				task.wait(0.5)
				return ask("launch")
			end)
		)
		task.wait(8)
		Net.Flight.OnServerEvent:Fire(bob, "land", 1e6)
		task.wait(1.2)
		check("Bob is back", not bob:GetAttribute("Flying"))
		table.insert(out.done, id)
	end
	-- Both together from the spaceport.
	local port = workspace.Map.SharedSpaceport
	go(port.GroupConsole.Position)
	bob.Character:PivotTo(CFrame.new(port.GroupConsole.Position + Vector3.new(6, 3, 0)))
	check("group", State.request("joinGroup"))
	check("Bob joins", ask("joinGroup"))
	task.wait(1)
	inspect("group")
	check(
		"group starts",
		wait(16, function()
			return Flight.phase == "countdown"
		end),
		Flight.phase
	)
	fly(4)
	inspect("group results")
	Net.Flight.OnServerEvent:Fire(bob, "land", 1e6)
	task.wait(0.6)
	-- Bob leaves.
	table.remove(players.list, table.find(players.list, bob))
	bob.Parent = nil
	players.PlayerRemoving:Fire(bob)
	task.wait(1.5)
	check("Bob is saved", next(stores.Profiles_v1.u_202) ~= nil and Data.get(bob) == nil)
	local free = 0
	for _, base in workspace.Map.PersonalBases:GetChildren() do
		free += if base:GetAttribute("Owner") then 0 else 1
	end
	check("the base is free again", free == 7, free)
end
local function rockets(from: number, to: number)
	rich()
	for i, rocket in client.require(RS.Shared.Config.Rockets).List do
		if i >= from and i <= to then
			data.rockets[rocket.id] = true
			mark("rockets")
			State.request("equipRocket", rocket.id)
			click(gui.Hud, "Launch", 0.3)
			fly(3)
			if gui.Flight:FindFirstChild("Results", true) then
				click(gui.Flight, "Close")
			end
			table.insert(out.done, rocket.id)
		end
	end
end
function PARTS.rockets1()
	rockets(1, 5)
end
function PARTS.rockets2()
	rockets(6, 10)
end
function PARTS.rockets3()
	rockets(11, 15)
end
function PARTS.worlds()
	rich()
	for _, world in client.require(RS.Shared.Config.Worlds).List do
		data.worlds[world.id] = true
	end
	mark("worlds")
	for _, id in { "Moon", "Mars", "Crystal", "Ice", "Golden", "Earth" } do
		check("travel to " .. id, State.request("travel", id))
		task.wait(1.5)
		check("scenery of " .. id, hero:GetAttribute("World") == id)
		click(gui.Hud, "Launch", 0.3)
		fly(3)
		if gui.Flight:FindFirstChild("Results", true) then
			click(gui.Flight, "Close")
		end
		table.insert(out.done, id)
	end
end

local ok, err = xpcall(PARTS[PART], function(text)
	return tostring(text) .. "\n" .. debug.traceback()
end)
if not ok then
	report(out.errors, "STOPPED " .. tostring(err))
end
out.instances = { workspace = #workspace:GetDescendants(), gui = #gui:GetDescendants() }
return out
