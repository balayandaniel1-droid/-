--!strict
-- Seven-day reward.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Workspace = game:GetService("Workspace")
local Daily = require(Shared.Config.Daily)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Toast = require(Client.UI.Toast)

local DailyWindow = {}

local function today(): number
	return math.floor(Workspace:GetServerTimeNow() / 86400)
end

function DailyWindow.ready(): boolean
	return State.data ~= nil and State.data.daily.day < today()
end

local function amount(entry: any): (string, string)
	if entry.flights then
		return "Coin", Format.number(math.max(entry.flights * State.data.stats.flightCoins, 1))
	elseif entry.gems then
		return "Gem", tostring(entry.gems)
	end
	return "Flask", tostring(entry.rp)
end

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local hint = Kit.text("", if compact then 14 else 17, { Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Theme.Muted, Parent = parent })
	local updates = {}
	local field = Kit.frame({ Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, if compact then -88 else -104), Parent = parent })
	for day, entry in Daily :: { any } do
		-- Six small cards and a tall one for the seventh day.
		local last = day == 7
		local column, line = (day - 1) % 3, (day - 1) // 3
		local card = Kit.frame({
			Name = "Day" .. day,
			Position = if last then UDim2.new(0.75, 5, 0, 0) else UDim2.new(column * 0.25, 0, line * 0.5, line * 5),
			Size = if last then UDim2.new(0.25, -5, 1, 0) else UDim2.new(0.25, -5, 0.5, -5),
			BackgroundColor3 = Theme.Card,
			corner = 14,
			Parent = field,
		})
		local mark = Parts.outline(card)
		Kit.text(
			Locale.t("day", day),
			if compact then 13 else 16,
			{ Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Theme.FontHeavy, Parent = card }
		)
		local icon, _ = amount(entry)
		Kit.icon(
			if last then "IconGift" else icon,
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 25), Size = UDim2.new(1, -16, 1, if compact then -48 else -58), Parent = card }
		)
		local label = Kit.text("", if compact then 15 else 19, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, if compact then -3 else -7),
			Size = UDim2.new(1, 0, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = card,
		})
		local both: Frame? = nil
		if last then
			both = Parts.rewards({ gems = entry.gems, rp = entry.rp }, {
				anchor = Vector2.new(0.5, 1),
				position = UDim2.new(0.5, 0, 1, if compact then -5 else -9),
				size = UDim2.new(1, 0, 0, 26),
				height = if compact then 22 else 26,
				align = "Center",
				parent = card,
			})
		end
		table.insert(updates, function(nextDay: number, ready: boolean)
			local _, text = amount(entry)
			label.Text = if last then "" else text
			local taken = day < nextDay
			card.BackgroundColor3 = if taken then Kit.tint(Theme.Green, 0.6) elseif day == nextDay and ready then Kit.tint(Theme.Gold, 0.45) else Theme.Card
			label.TextColor3 = if taken then Kit.darker(Theme.Green, 0.45) else Theme.Ink
			if taken then
				label.Text = Locale.t("claimed")
			end
			if both then
				both.Visible = not taken
			end
			mark(day == nextDay and ready, Theme.Orange)
		end)
	end
	local button = Kit.button({
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -2),
		size = UDim2.fromOffset(280, if compact then 46 else 56),
		textSize = 20,
		color = Theme.Green,
		parent = parent,
		onClick = function()
			local ok, reward = State.request("claimDaily")
			if ok then
				Sound.play("rare")
				Toast.reward(reward)
			end
		end,
	})
	return function()
		local daily = State.data.daily
		local ready = DailyWindow.ready()
		-- A missed day starts the week again.
		local kept = daily.day >= today() - 1
		local nextDay = if not kept then 1 elseif ready then daily.streak % 7 + 1 else daily.streak + 1
		hint.Text = Locale.t(if ready then "dailyReady" else "dailyLater")
		for _, update in updates do
			update(nextDay, ready)
		end
		button:set({ text = Locale.t(if ready then "claim" else "comeTomorrow"), enabled = ready })
	end
end

Kit.window("Daily", "winDaily", "IconCalendar", Theme.Orange, { { id = "Daily", title = "winDaily", build = build } }, 760, 480)
return DailyWindow
