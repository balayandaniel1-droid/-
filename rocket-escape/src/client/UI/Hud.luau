--!strict
-- Main screen: money, side buttons, launch, collecting, eggs, event banner.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Gifts = require(Shared.Config.Gifts)
local QuestProgress = require(Shared.QuestProgress)
local Upgrades = require(Shared.Config.Upgrades)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Flight = require(Client.Flight.Flight)
local Cinema = require(Client.Story.Cinema)
local Interact = require(Client.World.Interact)
local Yard = require(Client.World.Yard)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Overlay = require(script.Parent.Overlay)
local Parts = require(script.Parent.Parts)
local Toast = require(script.Parent.Toast)
local DailyWindow = require(script.Parent.Windows.Daily)
local EventsWindow = require(script.Parent.Windows.Events)

local player = Players.LocalPlayer
local Hud = {}
local root: Frame? = nil
local content: Frame? = nil
local updates: { () -> () } = {}

---------------------------------------------------------------- side buttons
type Entry = { id: string, icon: string, color: Color3, window: string, tab: string?, after: number }
-- after: number of flights. A newcomer sees only what is needed now, the rest appears flight by flight.
local WIDE: { Entry } = {
	{ id = "Pets", icon = "Paw", color = Theme.Pink, window = "Pets", after = 1 },
	{ id = "Upgrades", icon = "Up", color = Theme.Orange, window = "Upgrades", tab = "Upgrades", after = 1 },
	{ id = "Shop", icon = "Cart", color = Theme.Lime, window = "Rockets", tab = "Shop", after = 2 },
	{ id = "Quests", icon = "Scroll", color = Theme.Gold, window = "Quests", after = 2 },
	{ id = "Base", icon = "Home", color = Theme.Blue, window = "Base", after = 2 },
	{ id = "Worlds", icon = "Planet", color = Theme.Violet, window = "Worlds", after = 3 },
}
local SQUARE: { Entry } = {
	{ id = "Daily", icon = "Gift", color = Theme.Red, window = "Daily", after = 1 },
	{ id = "Events", icon = "Star", color = Theme.Violet, window = "Events", after = 2 },
	{ id = "Leaderboard", icon = "Trophy", color = Theme.Orange, window = "Leaderboard", after = 2 },
	{ id = "Settings", icon = "Gear", color = Theme.Blue, window = "Settings", after = 0 },
}

local BADGES: { [string]: (data: any) -> number } = {
	Quests = function(data)
		return #QuestProgress.ready(data)
	end,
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
-- LAUNCH always in the middle, the gifts on its left, eggs or the way home on its right.
local function bottom(parent: Frame)
	local compact = Kit.compact
	local height = if compact then 54 else 76
	local side, middle = if compact then 164 else 236, if compact then 206 else 290
	local bar = Kit.frame({
		Name = "Bottom",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -10 else -20),
		Size = UDim2.fromOffset(side * 2 + middle + 28, height),
		Parent = parent,
	})
	local function button(id: string, x: number, width: number, tall: number, color: Color3, textSize: number, icon: string, onClick: () -> ()): Kit.Button
		return Kit.button({
			name = id,
			icon = icon,
			color = color,
			textSize = textSize,
			iconSize = math.floor(textSize * 1.6),
			anchor = Vector2.new(x, 1),
			position = UDim2.fromScale(x, 1),
			size = UDim2.fromOffset(width, tall),
			parent = bar,
			onClick = onClick,
		})
	end
	local launch = button("Launch", 0.5, middle, height, Theme.Gold, if compact then 28 else 40, "Rocket", Flight.launch)
	launch:set({ text = Locale.t("launch") })
	Kit.targets.Launch = launch.frame

	local small = if compact then 17 else 24
	-- A gift that is ready, or the time until the next one.
	local gifts = button("Gifts", 0, side, height - 10, Theme.Lime, small, "Gift", function()
		Kit.open("Daily", "Gifts")
	end)
	Kit.targets.Gifts = gifts.frame
	local giftBadge = Kit.badge(gifts.frame)
	table.insert(updates, function()
		local data = State.data
		local ready, next = Gifts.state(data, Income.now())
		gifts.frame.Visible = data.stats.launches > 0 and (ready > 0 or next ~= nil)
		giftBadge(ready)
		if ready > 0 then
			gifts:set({ text = Locale.t("giftTake"), color = Theme.Lime })
		elseif next then
			gifts:set({ text = Format.clock(Gifts.List[next].time - Gifts.time(data, Income.now())), color = Theme.Pink })
		end
	end)

	-- An egg that waits is more important than the way home.
	local egg: string? = nil
	local right: Kit.Button
	right = button("Egg", 1, side, height - 10, Theme.Violet, small, "Egg", function()
		if egg then
			Overlay.hatch(egg)
		elseif State.request("visit", player.UserId) then
			Sound.play("world")
		end
	end)
	Kit.targets.Egg = right.frame
	local badge = Kit.badge(right.frame)
	table.insert(updates, function()
		egg = Parts.bestEgg(State.data)
		local best = Eggs.ById[egg or ""]
		if best then
			right:set({ text = Locale.t("openEgg"), icon = best.model, color = Theme.Violet })
		else
			right:set({ text = Locale.t("toBase"), icon = "Home", color = Theme.Blue })
		end
		badge(Parts.eggCount(State.data))
		right.frame.Visible = best ~= nil or Yard.away()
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

-- A quest that has just been done is announced once, when the player is back at the base.
local told: { [string]: boolean }? = nil
local function announce()
	if not State.data or not content or not content.Visible then
		return
	end
	local known: { [string]: boolean } = told or {}
	for _, quest in QuestProgress.ready(State.data) do
		if told and not known[quest.id] then
			Toast.show(Locale.t("questDone", Locale.pick(quest.name)), Theme.Gold, quest.icon)
			Sound.play("ring")
		end
		known[quest.id] = true
	end
	told = known
end

function Hud.refresh()
	if State.data and content then
		for _, update in updates do
			update()
		end
		announce()
	end
end

local hidden = false
local function show()
	local frame = content
	if frame then
		-- An open window needs the whole screen; the money is in its header.
		frame.Visible = Flight.phase == "idle" and Kit.openWindow() == nil and not hidden and not Cinema.playing
		announce()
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
	local _, money =
		Parts.money(if compact then 31 else 44, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if compact then 9 else 14), Parent = frame }, true)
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
	Interact.open:connect(Kit.open)
	Overlay.busy:connect(Hud.hide)
	Cinema.changed:connect(show)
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
