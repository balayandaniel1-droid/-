--!strict
-- StarterPlayer.StarterPlayerScripts.Client.Main - starts the client modules in order.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Client = script.Parent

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

local SHOWN = 3 -- pets that the camera follows to their stands

State.start()
while not State.data do
	task.wait(0.1)
end
Report.step("profile")

local ORDER = {
	Client.Core.Sound,
	Client.World.Atmosphere,
	Client.World.Scenery,
	Client.World.PetFollow,
	Client.Flight.Flight,
	Client.World.Interact,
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
	local PetsWindow = (require :: any)(Client.UI.Windows.Pets)
	local Yard = (require :: any)(Client.World.Yard)
	Interact.eggs:connect(function()
		local egg = Parts.bestEgg(State.data)
		if egg then
			Overlay.hatch(egg)
		end
	end)
	Interact.stand:connect(function(slot)
		if Yard.closed(slot) then
			Kit.open("Base")
		else
			PetsWindow.choose(slot)
		end
	end)
	-- The first pets are shown on their new places.
	Overlay.hatched:connect(function(slot)
		if slot and State.data.stats.petsHatched <= SHOWN then
			Yard.show(slot)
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

task.wait(0.6) -- the nearest models are built meanwhile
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

-- What the pets have earned since the last visit.
local player = Players.LocalPlayer
local seconds, coins = player:GetAttribute("AwayTime"), player:GetAttribute("AwayCoins")
if type(seconds) == "number" and type(coins) == "number" then
	local Overlay = (require :: any)(Client.UI.Overlay)
	Overlay.away(seconds, coins)
	State.request("collect", "")
end
