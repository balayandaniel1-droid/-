--!strict
-- StarterPlayer.StarterPlayerScripts.Client.Main - starts the client modules in order.
local StarterGui = game:GetService("StarterGui")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Client = script.Parent

local Driver = require(Client.Drive.Driver)
local Kit = require(Client.UI.Kit)
local Locale = require(Client.Core.Locale)
local Report = require(Client.Core.Report)
local Settings = require(Client.Core.Settings)
local State = require(Client.Core.State)
local Theme = require(Client.UI.Theme)

for _, item in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.PlayerList } do
	StarterGui:SetCoreGuiEnabled(item, false)
end

local reporting, trouble = pcall(Report.start)
if not reporting then
	warn(`[Client] Report: {trouble}`)
end
Report.step("loaded")
Kit.start()

-- The loading screen: evening over the harbour.
local loading = Kit.screen("Loading", 100)
local cover = Kit.cover({ Name = "Cover", gradient = { Color3.fromHex("2B7F86"), Color3.fromHex("E8935A") }, Parent = loading })
local middle = Kit.frame({ Name = "Middle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 330), Parent = loading })
Kit.icon("Taxi", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(150, 150), Parent = middle })
Kit.text(Locale.pick({ en = "GALE CITY", ru = "ГОРОД ВЕТРОВ" }), 56, {
	Name = "Title",
	Position = UDim2.fromOffset(0, 158),
	Size = UDim2.new(1, 0, 0, 62),
	TextXAlignment = Enum.TextXAlignment.Center,
	FontFace = Theme.FontNumber,
	outline = 4,
	Parent = middle,
})
local _, progress =
	Kit.bar({ anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 240), size = UDim2.fromOffset(380, 24), color = Theme.Gold, textSize = 15, parent = middle })
progress(0.03, Locale.t("loading"))

State.start()
while not State.data do
	task.wait(0.1)
end
Report.step("profile")

local built, problem = pcall(function()
	(require :: any)(Client.World.Scenery).build(function(share: number)
		progress(share, Locale.t("loading"))
	end)
end)
if not built then
	warn(`[Client] Scenery: {problem}`)
end

local ORDER = {
	Client.Core.Sound,
	Client.Drive.Driver,
	Client.Drive.Others,
	Client.Drive.Street,
	Client.Drive.Chase,
	Client.World.Jobs,
	Client.UI.Toast,
	Client.UI.Windows.Garage,
	Client.UI.Windows.Settings,
	Client.UI.Hud,
}
for _, module in ORDER do
	-- One broken module must not leave the player on the loading screen.
	local ok, err = pcall(function()
		local loaded = (require :: any)(module) :: any
		local start: (() -> ())? = if type(loaded) == "table" then loaded.start else nil
		if start then
			start()
		end
	end)
	if not ok then
		warn(`[Client] {module.Name}: {err}`)
	end
end

Kit.balance = function(header: Frame)
	local Format = (require :: any)(game:GetService("ReplicatedStorage").Shared.Format)
	local height = header.Size.Y.Offset
	local _, label = Kit.amount(
		"Coin",
		"",
		{ name = "Balance", height = height * 0.7, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -height - 8, 0.5, 0), color = Theme.Coin, parent = header }
	)
	label.ZIndex = 3
	return function()
		label.Text = Format.number(State.data.coins)
	end
end
State.changed:connect(Kit.refresh)

progress(1)
task.wait(0.25)
Kit.tween(cover, 0.4, { BackgroundTransparency = 1 })
middle:Destroy()
task.wait(0.4)
local gui = loading.Parent
if gui then
	gui:Destroy()
end
Report.step("ready")
Settings.watch()
Driver.changed:connect(function(driving)
	Report.step(if driving then "drive" else "walk")
	Report.phase(if driving then "drive" else "walk")
end)
State.on("job", function(job)
	Report.step(if job.kind then `{job.kind} {job.stage}` else "order over")
end);
(require :: any)(Client.UI.Talk).start()
print("[GaleCity] client is ready")
