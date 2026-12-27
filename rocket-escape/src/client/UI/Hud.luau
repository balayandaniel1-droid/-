--!strict
-- Main screen: money, side buttons, world info, launch button, event banner.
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
local Hud = {}
local root: Frame? = nil
local content: Frame? = nil
local updates: { () -> () } = {}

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

---------------------------------------------------------------- side buttons
type Entry = { id: string, icon: string, color: Color3, window: string, tab: string?, after: number }
-- after: number of flights. A newcomer sees only what is needed now, the rest appears flight by flight.
local WIDE: { Entry } = {
	{ id = "Shop", icon = "Cart", color = Theme.Lime, window = "Rockets", tab = "Shop", after = 1 },
	{ id = "Upgrades", icon = "Up", color = Theme.Orange, window = "Upgrades", tab = "Upgrades", after = 1 },
	{ id = "Rockets", icon = "Rocket", color = Theme.Blue, window = "Rockets", tab = "Hangar", after = 2 },
	{ id = "Quests", icon = "Scroll", color = Theme.Gold, window = "Quests", after = 2 },
	{ id = "Pets", icon = "Paw", color = Theme.Pink, window = "Pets", after = 3 },
	{ id = "Worlds", icon = "Planet", color = Theme.Violet, window = "Worlds", after = 3 },
}
local SQUARE: { Entry } = {
	{ id = "Daily", icon = "Gift", color = Theme.Red, window = "Daily", after = 1 },
	{ id = "Events", icon = "Star", color = Theme.Violet, window = "Events", after = 2 },
	{ id = "Leaderboard", icon = "Trophy", color = Theme.Orange, window = "Leaderboard", after = 2 },
	{ id = "Settings", icon = "Gear", color = Theme.Blue, window = "Settings", after = 0 },
}

local BADGES: { [string]: (data: any) -> number } = {
	Quests = QuestProgress.ready,
	Daily = function()
		return if DailyWindow.ready() then 1 else 0
	end,
	-- How many upgrades the player can afford right now.
	Upgrades = function(data)
		local count = 0
		for _, upgrade in Upgrades.List do
			local level = data.upgrades[upgrade.id] or 0
			if level < upgrade.max and Upgrades.price(upgrade.id, level) <= data.coins then
				count += 1
			end
		end
		return count
	end,
	Worlds = function(data)
		local count = 0
		for _, world in Worlds.List do
			if not data.worlds[world.id] and data.stats.bestDistance >= world.distance and data.coins >= world.price then
				count += 1
			end
		end
		return count
	end,
}

local function follow(entry: Entry, frame: Frame)
	Kit.targets[entry.id] = frame
	local badge = Kit.badge(frame)
	local count = BADGES[entry.id]
	local first = true
	table.insert(updates, function()
		local visible = State.data.stats.launches >= entry.after
		if visible ~= frame.Visible or first then
			frame.Visible = visible
			if visible and not first then
				Kit.pop(frame, 0.3)
			end
			first = false
		end
		if count and visible then
			badge(count(State.data))
		end
	end)
end

local function sides(parent: Frame)
	local compact = Kit.compact
	local top = Kit.topInset() + (if compact then 8 else 26)
	local function press(entry: Entry): () -> ()
		return function()
			if Kit.openWindow() == entry.window then
				Kit.close()
			else
				Kit.open(entry.window, entry.tab)
			end
		end
	end

	local cell = if compact then Vector2.new(108, 37) else Vector2.new(154, 52)
	local gap = if compact then 8 else 11
	local left = Kit.frame({
		Name = "Left",
		Position = UDim2.fromOffset(if compact then 8 else 16, top),
		Size = UDim2.fromOffset(cell.X * 2 + gap, (cell.Y + gap) * 3),
		Parent = parent,
	})
	Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(cell.X, cell.Y), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = left })
	for order, entry in WIDE do
		local button = Kit.button({
			name = entry.id,
			text = Locale.t("hud" .. entry.id),
			icon = entry.icon,
			color = entry.color,
			size = UDim2.fromOffset(cell.X, cell.Y),
			textSize = if compact then 16 else 23,
			iconSize = if compact then 27 else 38,
			gap = -2,
			align = "Left",
			order = order,
			parent = left,
			onClick = press(entry),
		})
		follow(entry, button.frame)
	end

	local size = if compact then 45 else 64
	local right = Kit.frame(
		{ Name = "Right", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if compact then -12 else -22, 0, top), Size = UDim2.new(0, size, 0, 400), Parent = parent },
		{ Kit.list(false, if compact then 15 else 22) }
	)
	for order, entry in SQUARE do
		follow(
			entry,
			Kit.tile({
				name = entry.id,
				icon = entry.icon,
				text = Locale.t("hud" .. entry.id),
				textSize = if compact then 12 else 16,
				color = entry.color,
				size = size,
				order = order,
				parent = right,
				onClick = press(entry),
			})
		)
	end
end

---------------------------------------------------------------- lower edge
local function bottom(parent: Frame)
	local compact = Kit.compact
	local height = if compact then 54 else 76
	local bar = Kit.frame({
		Name = "Bottom",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -10 else -20),
		Size = UDim2.fromOffset(if compact then 480 else 720, height),
		Parent = parent,
	}, { Kit.list(true, 14, "Center", "Bottom") })
	local side = if compact then 118 else 190
	-- Where the player is: planet, name, coin bonus. No panel, only letters.
	local info = Kit.frame({ Name = "World", Size = UDim2.fromOffset(side, height - 12), LayoutOrder = 1, Parent = bar })
	local planet: ViewportFrame? = nil
	local shown = ""
	local size = height - 12
	local title = Kit.text("", if compact then 15 else 22, {
		Position = UDim2.fromOffset(size + 4, 0),
		Size = UDim2.new(1, -size - 4, 0.5, 0),
		FontFace = Theme.FontNumber,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = info,
	})
	local bonus = Kit.text("", if compact then 13 else 18, {
		Position = UDim2.new(0, size + 4, 0.5, 0),
		Size = UDim2.new(1, -size - 4, 0.5, 0),
		FontFace = Theme.FontNumber,
		TextColor3 = Theme.Coin,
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
			planet = Kit.icon(if world then world.planet else "PortalGate", { Size = UDim2.fromOffset(size, size), Parent = info })
		end
		title.Text = if world then Locale.pick(world.name) else Locale.t("galaxy")
		bonus.Text = if world then Locale.t("effCoins", Format.multiplier(world.coins)) else ""
		info.Visible = State.data.stats.launches > 0
	end)
	local launch = Kit.button({
		name = "Launch",
		text = Locale.t("launch"),
		color = Theme.Gold,
		icon = "Rocket",
		textSize = if compact then 28 else 40,
		size = UDim2.fromOffset(if compact then 206 else 290, height),
		order = 2,
		parent = bar,
		onClick = Hud.launch,
	})
	Kit.targets.Launch = launch.frame
	local base = Kit.button({
		name = "Base",
		text = Locale.t("toBase"),
		color = Theme.Blue,
		icon = "Home",
		textSize = if compact then 15 else 21,
		iconSize = if compact then 26 else 36,
		gap = -1,
		size = UDim2.fromOffset(side, height - 16),
		order = 3,
		parent = bar,
		onClick = function()
			if State.request("visit", player.UserId) then
				Sound.play("world")
			end
		end,
	})
	table.insert(updates, function()
		base.frame.Visible = State.data.stats.launches > 0
	end)
end

---------------------------------------------------------------- banner under the money: event, group launch, trial
local group: { count: number, endsAt: number }? = nil
local trial: any = nil
local function banner(parent: Frame)
	local compact = Kit.compact
	local height = if compact then 32 else 44
	local plate = Kit.plate({
		class = "TextButton",
		color = Theme.Violet,
		studs = 2,
		columns = 40,
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if compact then 46 else 66),
		Size = UDim2.fromOffset(300, height),
		Visible = false,
		Parent = parent,
	})
	local frame = plate.frame
	local row = Kit.frame({ Name = "Row", Size = UDim2.fromScale(1, 1), Parent = frame }, { Kit.list(true, 5, "Center") })
	local icon: ViewportFrame? = nil
	local shown = ""
	local label = Kit.text("", if compact then 16 else 22, {
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Theme.FontHeavy,
		LayoutOrder = 2,
		Parent = row,
	})
	frame.Activated:Connect(function()
		if EventsWindow.current() then
			Kit.open("Events")
		end
	end)
	table.insert(updates, function()
		local model, color, text = "", Theme.Dark, ""
		local event, left = EventsWindow.current()
		if trial then
			model, color = "SpaceRing", Theme.Blue
			text = Locale.t("trialBanner", trial.index, trial.total, Format.clock(trial.endsAt - os.clock()))
		elseif group then
			model, color = "Rocket", Theme.Orange
			text = Locale.t("groupBanner", group.count, math.max(0, math.ceil(group.endsAt - Workspace:GetServerTimeNow())))
		elseif event and State.data.stats.launches > 0 then
			model, color = event.icon, event.color
			text = `{Locale.pick(event.name)}  {Format.clock(left)}`
		end
		frame.Visible = text ~= ""
		label.Text = text
		-- A fixed width: the plate must not tremble with the running clock.
		frame.Size = UDim2.fromOffset(height * 2 + (utf8.len(text) or 0) * (if compact then 10 else 14), height)
		if model ~= shown then
			shown = model
			plate.paint(color)
			if icon then
				icon:Destroy()
				icon = nil
			end
			if model ~= "" then
				icon = Kit.icon(model, { Size = UDim2.fromOffset(height + 2, height + 2), LayoutOrder = 1, Parent = row })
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

local hidden = false
local function show()
	local frame = content
	if frame then
		-- An open window needs the whole screen; the money is in its header.
		frame.Visible = Flight.phase == "idle" and Kit.openWindow() == nil and not hidden
	end
end

-- The results of a flight are shown without the menu behind them.
function Hud.hide(on: boolean)
	hidden = on
	show()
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
	local frame = Kit.frame({ Name = "Content", Size = UDim2.fromScale(1, 1), Parent = parent })
	content = frame
	local compact = Kit.compact
	local _, money = Parts.money(if compact then 31 else 44, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 9 else 14), Parent = frame })
	table.insert(updates, money)
	sides(frame)
	bottom(frame)
	banner(frame)
	show()
	Hud.refresh()
end

function Hud.start()
	root = Kit.screen("Hud", 10)
	rebuild()
	local compact, inset, language = Kit.compact, Kit.topInset(), Locale.language()
	Kit.resized:connect(function()
		if Kit.compact ~= compact or Kit.topInset() ~= inset then
			compact, inset = Kit.compact, Kit.topInset()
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
	Kit.windowChanged:connect(show)
	Flight.changed:connect(function(phase)
		show()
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
			Toast.show(`{place}. {entry.name}  {entry.score}%  +{entry.gems}`, Theme.Blue, "Trophy")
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
			Hud.refresh()
			if Kit.openWindow() == "Events" then
				Kit.refresh()
			end
		end
	end)
end

return Hud
