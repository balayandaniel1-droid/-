--!strict
-- StarterPlayer.StarterPlayerScripts.Client.Main - starts the client modules in order.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Client = script.Parent

local Assets = require(Client.Core.Assets)
local State = require(Client.Core.State)
local Settings = require(Client.Core.Settings)
local Report = require(Client.Core.Report)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

-- The game has its own panels in these places.
for _, item in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList } do
	StarterGui:SetCoreGuiEnabled(item, false)
end

local reporting, trouble = pcall(Report.start)
if not reporting then
	warn(`[Client] Report: {trouble}`)
end
Report.step("loaded")
Assets.start()
Kit.start()
local CENTER = Enum.TextXAlignment.Center
local loading = Kit.screen("Loading", 100)
local cover = Kit.cover({ Name = "Cover", gradient = { Color3.fromHex("5B8BFF"), Color3.fromHex("7A3DF0") }, Parent = loading })
Kit.studs(cover, 48, math.ceil((Kit.height + 200) / 48), math.ceil((Kit.width + 500) / 48), Theme.Black, 0.93)
local middle = Kit.frame({ Name = "Middle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(620, 620), Parent = loading })
Kit.rays(middle, nil, 0.84)
Kit.icon("StarterRocket", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(250, 250), Parent = middle })
Kit.text("ROCKET ESCAPE", 62, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.45, 142),
	Size = UDim2.fromOffset(700, 70),
	TextXAlignment = CENTER,
	FontFace = Theme.FontNumber,
	TextColor3 = Theme.Yellow,
	outline = 5,
	ZIndex = 2,
	Parent = middle,
})

-- The bar under the name shows how much of the base is here.
local BAR, INNER = 420, 26
local bar = Kit.frame({
	Name = "Bar",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.45, 208),
	Size = UDim2.fromOffset(BAR, INNER),
	BackgroundColor3 = Color3.fromHex("1B1B2E"),
	corner = 9,
	stroke = { Theme.Black, 4 },
	ZIndex = 2,
	Parent = middle,
})
local fill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), gradient = { Color3.fromHex("A8FF5E"), Color3.fromHex("4FD12B") }, corner = 9, ZIndex = 2, Parent = bar })
local percent = Kit.text("0%", 16, {
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = CENTER,
	FontFace = Theme.FontNumber,
	outline = 3,
	ZIndex = 3,
	Parent = bar,
})
local function progress(share: number)
	fill.Size = UDim2.fromScale(math.clamp(share, 0.04, 1), 1)
	percent.Text = `{math.floor(share * 100)}%`
end
progress(0)

local SHOWN = 3 -- pets that the camera follows to the yard
local WAIT = 20 -- seconds of the loading screen at most, the rest comes while playing

State.start()
while not State.data do
	task.wait(0.1)
end
Report.step("profile")

local ORDER = {
	Client.Core.Sound,
	Client.World.Atmosphere,
	Client.World.Scenery,
	Client.World.Bases,
	Client.World.PetFollow,
	Client.Flight.Flight,
	Client.World.Interact,
	Client.Story.Cinema,
	Client.UI.Overlay,
	Client.UI.Toast,
	Client.UI.Windows.Rockets,
	Client.UI.Windows.Upgrades,
	Client.UI.Windows.Pets,
	Client.UI.Windows.Quests,
	Client.UI.Windows.Worlds,
	Client.UI.Windows.Daily,
	Client.UI.Windows.Events,
	Client.UI.Windows.Leaderboard,
	Client.UI.Windows.Base,
	Client.UI.Windows.Settings,
	Client.World.Yard,
	Client.UI.Hud,
	Client.UI.FlightHud,
	Client.UI.Tutorial,
	Client.World.Boards,
}
for _, module in ORDER do
	-- One broken module must not leave the player on the loading screen.
	local ok, err = pcall(function()
		local loaded = (require :: any)(module) :: any
		if type(loaded) == "table" then
			local start: (() -> ())? = loaded.start
			if start then
				start()
			end
		end
	end)
	if not ok then
		warn(`[Client] {module.Name}: {err}`)
	end
end

local ok, err = pcall(function()
	local Interact = (require :: any)(Client.World.Interact)
	local Overlay = (require :: any)(Client.UI.Overlay)
	local Parts = (require :: any)(Client.UI.Parts)
	local Yard = (require :: any)(Client.World.Yard)
	Interact.eggs:connect(function()
		local egg = Parts.bestEgg(State.data)
		if egg then
			Overlay.hatch(egg)
		end
	end)
	-- The first pets are shown in the yard.
	Overlay.hatched:connect(function(uid)
		if uid and State.data.stats.petsHatched <= SHOWN then
			Yard.show(uid)
		end
	end)
	-- How far the visit went, for the report.
	local Flight = (require :: any)(Client.Flight.Flight)
	Flight.changed:connect(function(phase)
		Report.step(phase)
		Report.phase(if phase == "idle" then "base" else "flight")
	end)
	Kit.windowChanged:connect(function(name)
		if name then
			Report.step(name)
		end
	end)
end)
if not ok then
	warn(`[Client] signals: {err}`)
end

-- The own base and the ground around it.
local core = { "Smoke", "Flame", "FlameTongues", "Coin", State.data.rocket }
for _, name in core do
	Assets.want(name, Assets.NOW)
end
local lists = 0
local Scenery = (require :: any)(Client.World.Scenery)
for _, place in { "Base", "Earth" } do
	Scenery.list(place, Assets.NOW, function(rows)
		lists += 1
		for _, name in Scenery.names(rows, if place == "Earth" then "G" else nil) do
			Assets.want(name, Assets.NOW)
			table.insert(core, name)
		end
	end)
end
local limit = os.clock() + WAIT
while (lists < 2 or Assets.share(core) < 1) and os.clock() < limit do
	progress(if lists < 2 then 0.04 else Assets.share(core))
	task.wait(0.1)
end
progress(1);
(require :: any)(Client.Core.Ahead).start()
task.wait(0.3)
for _, item in { cover, middle } do
	Kit.tween(item, 0.4, { Position = item.Position - UDim2.fromScale(0, 1.6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
task.wait(0.45)
local gui = loading.Parent
if gui then
	gui:Destroy()
end
Report.step("ready")
Settings.watch()
print("[RocketEscape] client is ready")

-- The story begins, once for every player.
if not State.data.intro then
	(require :: any)(Client.Story.Scenes).intro()
	State.request("intro")
end

-- What the pets have earned since the last visit.
local player = Players.LocalPlayer
local seconds, coins = player:GetAttribute("AwayTime"), player:GetAttribute("AwayCoins")
local Overlay = (require :: any)(Client.UI.Overlay)
if type(seconds) == "number" and type(coins) == "number" then
	Overlay.away(seconds, coins)
end
-- A world was opened before there were guardians.
local guardian = player:GetAttribute("Guardian")
if type(guardian) == "string" then
	Overlay.guardian(guardian)
end
