--!strict
-- Main screen: currencies, side buttons, world info, launch button, event banner.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Worlds = require(Shared.Config.Worlds)
local Format = require(Shared.Format)
local QuestProgress = require(Shared.QuestProgress)
local Upgrades = require(Shared.Config.Upgrades)
local GameConfig = require(Shared.Config.GameConfig)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Flight = require(Client.Flight.Flight)
local Interact = require(Client.World.Interact)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Toast = require(script.Parent.Toast)
local DailyWindow = require(script.Parent.Windows.Daily)
local EventsWindow = require(script.Parent.Windows.Events)

local player = Players.LocalPlayer
local Hud = { targets = {} :: { [string]: GuiObject } } -- elements the tutorial points at
local root: Frame? = nil
local content: Frame? = nil
local updates: { () -> () } = {}
local shownCoins: { [string]: number } = {}

local function nearPad(): boolean
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if body and body:IsA("BasePart") then
		for _, pad in CollectionService:GetTagged("LaunchPad") do
			if pad:IsA("BasePart") and (pad.Position - body.Position).Magnitude < GameConfig.PAD_DISTANCE - 4 then
				return true
			end
		end
	end
	return false
end

-- One button does everything: brings the player to the pad and starts the rocket.
local moving = false
function Hud.launch()
	if moving or Flight.phase ~= "idle" then
		return
	end
	moving = true
	if player:GetAttribute("World") == "Galaxy" then
		State.request("leavePortal")
		task.wait(1)
	end
	if not nearPad() then
		if not State.request("goToPad") then
			moving = false
			return
		end
		task.wait(0.8)
	end
	Flight.launch()
	moving = false
end

local function currencies(parent: Frame)
	local compact = Kit.compact
	local row = Kit.frame({
		Name = "Currencies",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if compact then 6 else 12),
		Size = UDim2.fromOffset(520, if compact then 34 else 44),
		Parent = parent,
	}, { Kit.list(true, 10, "Center") })
	for order, currency in Parts.Order do
		local info = Parts.Currency[currency]
		local height = if compact then 32 else 42
		local pill = Kit.frame({
			Name = currency,
			Size = UDim2.fromOffset(if compact then 116 else 148, height),
			BackgroundColor3 = Theme.Ink,
			corner = height // 2,
			stroke = { info.color, 2.5 },
			LayoutOrder = order,
			Parent = row,
		})
		local icon = Kit.icon(info.icon, { Size = UDim2.fromOffset(height + 4, height + 4), Position = UDim2.fromOffset(-6, -2), Parent = pill })
		local label = Kit.text("0", if compact then 17 else 22, {
			Position = UDim2.fromOffset(height, 0),
			Size = UDim2.new(1, -height - 14, 1, 0),
			TextColor3 = Theme.White,
			FontFace = Theme.FontHeavy,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = pill,
		})
		table.insert(updates, function()
			local value = State.data[currency]
			local before = shownCoins[currency]
			label.Text = Format.number(value)
			if before and value > before then
				Kit.pop(icon, 1.3)
			end
			shownCoins[currency] = value
		end)
	end
end

local function sides(parent: Frame)
	local compact = Kit.compact
	local size = if compact then 50 else 68
	local gap = 14
	local function column(name: string, columns: number, rows: number, right: boolean): Frame
		local frame = Kit.frame({
			Name = name,
			AnchorPoint = Vector2.new(if right then 1 else 0, 0.5),
			Position = UDim2.new(if right then 1 else 0, if right then -14 else 14, if compact then 0.42 else 0.5, 0),
			Size = UDim2.fromOffset(columns * size + (columns - 1) * gap, rows * (size + 17 + (if compact then 2 else 6))),
			Parent = parent,
		})
		Kit.new(
			"UIGridLayout",
			{ CellSize = UDim2.fromOffset(size, size + 15), CellPadding = UDim2.fromOffset(gap, if compact then 5 else 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame }
		)
		return frame
	end
	local badges: { [string]: (number) -> () } = {}
	local function tile(parentFrame: Frame, order: number, id: string, icon: string, color: Color3, window: string, tab: string?)
		local frame, badge = Kit.tile({
			name = id,
			icon = icon,
			text = Locale.t("hud" .. id),
			color = color,
			size = size,
			order = order,
			parent = parentFrame,
			onClick = function()
				if Kit.openWindow() == window then
					Kit.close()
				else
					Kit.open(window, tab)
				end
			end,
		})
		badges[id] = badge
		Hud.targets[id] = frame
	end
	local left = column("Left", 2, 3, false)
	tile(left, 1, "Shop", "IconBasket", Theme.Green, "Rockets", "Shop")
	tile(left, 2, "Rockets", "StarterRocket", Theme.Blue, "Rockets", "Hangar")
	tile(left, 3, "Pets", "IconPaw", Theme.Orange, "Pets")
	tile(left, 4, "Upgrades", "IconWrench", Theme.Violet, "Upgrades", "Upgrades")
	tile(left, 5, "Quests", "IconScroll", Theme.Coin, "Quests")
	tile(left, 6, "Worlds", "PlanetEarth", Theme.Sky, "Worlds")
	local right = if compact then column("Right", 2, 2, true) else column("Right", 1, 4, true)
	tile(right, 1, "Daily", "IconGift", Theme.Red, "Daily")
	tile(right, 2, "Events", "IconStar", Theme.Violet, "Events")
	tile(right, 3, "Leaderboard", "IconTrophy", Theme.Coin, "Leaderboard")
	tile(right, 4, "Settings", "IconGear", Theme.Muted, "Settings")
	table.insert(updates, function()
		local data = State.data
		badges.Quests(QuestProgress.ready(data))
		badges.Daily(if DailyWindow.ready() then 1 else 0)
		-- How many upgrades the player can afford right now.
		local count = 0
		for _, upgrade in Upgrades.List do
			local level = data.upgrades[upgrade.id] or 0
			if level < upgrade.max and Upgrades.price(upgrade.id, level) <= data.coins then
				count += 1
			end
		end
		badges.Upgrades(count)
		local worlds = 0
		for _, world in Worlds.List do
			if not data.worlds[world.id] and data.stats.bestDistance >= world.distance and data.coins >= world.price then
				worlds += 1
			end
		end
		badges.Worlds(worlds)
	end)
end

local function bottom(parent: Frame)
	local compact = Kit.compact
	local height = if compact then 54 else 76
	local bar = Kit.frame({
		Name = "Bottom",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -8 else -18),
		Size = UDim2.fromOffset(if compact then 500 else 720, height),
		Parent = parent,
	}, { Kit.list(true, 12, "Center", "Bottom") })
	local side = if compact then 128 else 200
	local info = Kit.frame({ Name = "World", Size = UDim2.fromOffset(side, height - 14), BackgroundColor3 = Theme.Ink, corner = 14, LayoutOrder = 1, Parent = bar })
	local planet: ViewportFrame? = nil
	local shown = ""
	local x = height - 12
	local title = Kit.text("", if compact then 13 else 18, {
		Position = UDim2.fromOffset(x, if compact then 2 else 6),
		Size = UDim2.new(1, -x - 6, 0.5, 0),
		TextColor3 = Theme.White,
		FontFace = Theme.FontHeavy,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = info,
	})
	local bonus = Kit.text("", if compact then 11 else 14, {
		Position = UDim2.new(0, x, 0.5, if compact then -1 else 0),
		Size = UDim2.new(1, -x - 6, 0.4, 0),
		TextColor3 = Theme.Gold,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = info,
	})
	table.insert(updates, function()
		local id = tostring(player:GetAttribute("World") or "Earth")
		local world = Worlds.ById[id]
		if shown ~= id then
			shown = id
			if planet then
				planet:Destroy()
			end
			planet = Kit.icon(if world then world.planet else "PortalGate", { Size = UDim2.fromOffset(height - 18, height - 18), Position = UDim2.fromOffset(2, 2), Parent = info })
		end
		title.Text = if world then Locale.pick(world.name) else Locale.t("galaxy")
		bonus.Text = if world then Locale.t("effCoins", Format.multiplier(world.coins)) else ""
	end)
	local launch = Kit.button({
		name = "Launch",
		text = Locale.t("launch"),
		color = Theme.Orange,
		icon = "StarterRocket",
		textSize = if compact then 24 else 32,
		size = UDim2.fromOffset(if compact then 210 else 270, height),
		order = 2,
		parent = bar,
		onClick = Hud.launch,
	})
	Hud.targets.Launch = launch.frame
	Kit.button({
		name = "Base",
		text = Locale.t("toBase"),
		color = Theme.Blue,
		icon = "IconHome",
		textSize = if compact then 14 else 19,
		size = UDim2.fromOffset(side, height - 14),
		order = 3,
		parent = bar,
		onClick = function()
			if State.request("visit", player.UserId) then
				Sound.play("world")
			end
		end,
	})
end

-- Banner under the currencies: event, group launch, trial.
local group: { count: number, endsAt: number }? = nil
local trial: any = nil
local function banner(parent: Frame)
	local compact = Kit.compact
	local frame = Kit.new("TextButton", {
		Name = "Banner",
		AutoButtonColor = false,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if compact then 44 else 64),
		Size = UDim2.fromOffset(0, if compact then 32 else 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Violet,
		corner = 12,
		padding = { 12, 0 },
		Visible = false,
		Parent = parent,
	}, { Kit.list(true, 8) })
	local icon: ViewportFrame? = nil
	local shown = ""
	local label =
		Kit.text("", if compact then 15 else 19, { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Theme.White, LayoutOrder = 2, Parent = frame })
	frame.Activated:Connect(function()
		if EventsWindow.current() then
			Kit.open("Events")
		end
	end)
	table.insert(updates, function()
		local model, color, text = "", Theme.Ink, ""
		local event, left = EventsWindow.current()
		if trial then
			model, color = "SpaceRing", Theme.Blue
			text = Locale.t("trialBanner", trial.index, trial.total, Format.clock(trial.endsAt - os.clock()))
		elseif group then
			model, color = "StarterRocket", Theme.Orange
			text = Locale.t("groupBanner", group.count, math.max(0, math.ceil(group.endsAt - Workspace:GetServerTimeNow())))
		elseif event then
			model, color = event.icon, event.color
			text = `{Locale.pick(event.name)}  {Format.clock(left)}`
		end
		frame.Visible = text ~= ""
		label.Text = text
		if model ~= shown then
			shown = model
			frame.BackgroundColor3 = Kit.darker(color, 0.12)
			if icon then
				icon:Destroy()
				icon = nil
			end
			if model ~= "" then
				icon = Kit.icon(model, { Size = UDim2.fromOffset(if compact then 28 else 36, if compact then 28 else 36), LayoutOrder = 1, Parent = frame })
				Kit.pop(frame, 1.25)
			end
		end
	end)
end

function Hud.refresh()
	if State.data and content then
		for _, update in updates do
			update()
		end
	end
end

local function rebuild()
	local parent = root
	if not parent then
		return
	end
	if content then
		content:Destroy()
	end
	table.clear(updates)
	table.clear(Hud.targets)
	local frame = Kit.frame({ Name = "Content", Size = UDim2.fromScale(1, 1), Visible = Flight.phase == "idle", Parent = parent })
	content = frame
	currencies(frame)
	sides(frame)
	bottom(frame)
	banner(frame)
	Hud.refresh()
end

function Hud.start()
	root = Kit.screen("Hud", 10)
	rebuild()
	local compact, language = Kit.compact, Locale.language()
	Kit.resized:connect(function()
		if Kit.compact ~= compact then
			compact = Kit.compact
			rebuild()
		end
		Kit.forget()
	end)
	State.changed:connect(function(fields)
		if fields.settings and Locale.language() ~= language then
			language = Locale.language()
			rebuild()
			Kit.forget()
		else
			Hud.refresh()
			Kit.refresh()
		end
	end)
	player:GetAttributeChangedSignal("World"):Connect(Hud.refresh)
	Flight.changed:connect(function(phase)
		if content then
			content.Visible = phase == "idle"
		end
		if phase ~= "idle" and Kit.openWindow() then
			Kit.close()
		end
	end)
	Interact.open:connect(function(window)
		Kit.open(window)
	end)
	Interact.trial:connect(function(value)
		trial = value
		Hud.refresh()
	end)
	Interact.reward:connect(Toast.reward)
	State.on("group", function(value)
		group = if value then value else nil
		Hud.refresh()
	end)
	State.on("race", function(board)
		EventsWindow.race = board
		if Kit.openWindow() == "Events" then
			Kit.refresh()
		end
	end)
	State.on("raceEnd", function(podium)
		EventsWindow.race = podium
		for place, entry in podium do
			Toast.show(`{place}. {entry.name}  {entry.score}%  +{entry.gems}`, Theme.Blue, "IconTrophy")
		end
	end)
	Workspace:GetAttributeChangedSignal("EventId"):Connect(function()
		task.wait() -- EventEnds comes with the same change
		local event = EventsWindow.current()
		if event then
			Sound.play("rare")
			Toast.show(Locale.pick(event.desc), event.color, event.icon)
		end
		Hud.refresh()
	end)
	-- Timers of the banner and of the event window.
	task.spawn(function()
		while true do
			task.wait(1)
			local frame = content
			if frame and frame.Visible then
				Hud.refresh()
				if Kit.openWindow() == "Events" then
					Kit.refresh()
				end
			end
		end
	end)
end

return Hud
