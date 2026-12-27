--!strict
-- StarterPlayer.StarterPlayerScripts.Client.Main - starts the client modules in order.
local StarterGui = game:GetService("StarterGui")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Client = script.Parent

local State = require(Client.Core.State)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

-- The game has its own panels in these places.
for _, item in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList } do
	StarterGui:SetCoreGuiEnabled(item, false)
end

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

State.start()
while not State.data do
	task.wait(0.1)
end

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

local Interact = (require :: any)(Client.World.Interact)
local Overlay = (require :: any)(Client.UI.Overlay)
Interact.hatch:connect(Overlay.hatch)

task.wait(0.6) -- the nearest models are built meanwhile
for _, item in { cover, middle } do
	Kit.tween(item, 0.4, { Position = item.Position - UDim2.fromScale(0, 1.6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
task.wait(0.45)
local gui = loading.Parent
if gui then
	gui:Destroy()
end
print("[RocketEscape] client is ready")
