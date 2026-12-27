--!strict
-- StarterPlayer.StarterPlayerScripts.Client.Main - starts the client modules in order.
local StarterGui = game:GetService("StarterGui")
local Client = script.Parent

local State = require(Client.Core.State)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

-- The game has its own panels in these places.
for _, item in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList } do
	StarterGui:SetCoreGuiEnabled(item, false)
end

Kit.start()
local loading = Kit.screen("Loading", 100)
local cover = Kit.frame({ Name = "Cover", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, Parent = loading })
Kit.icon("StarterRocket", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(190, 190), Parent = cover }, { spin = true })
Kit.text("ROCKET ESCAPE", 48, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.4, 110),
	Size = UDim2.fromOffset(700, 60),
	TextXAlignment = Enum.TextXAlignment.Center,
	FontFace = Theme.FontHeavy,
	TextColor3 = Theme.White,
	Parent = cover,
})

State.start()
while not State.data do
	task.wait(0.1)
end

local ORDER = {
	Client.Core.Sound,
	Client.World.Atmosphere,
	Client.World.Visuals,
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
Kit.tween(cover, 0.4, { Position = UDim2.fromScale(0, -1.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.wait(0.45)
local gui = loading.Parent
if gui then
	gui:Destroy()
end
print("[RocketEscape] client is ready")
