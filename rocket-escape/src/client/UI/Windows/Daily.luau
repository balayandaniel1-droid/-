--!strict
-- Seven-day reward and gifts for the time in the game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Workspace = game:GetService("Workspace")
local Daily = require(Shared.Config.Daily)
local Eggs = require(Shared.Config.Eggs)
local Gifts = require(Shared.Config.Gifts)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Toast = require(Client.UI.Toast)

local CENTER = Enum.TextXAlignment.Center
local DailyWindow = {}

local function today(): number
	return math.floor(Workspace:GetServerTimeNow() / 86400)
end

function DailyWindow.ready(): boolean
	return State.data ~= nil and State.data.daily.day < today()
end

local function amount(entry: any): (string, string)
	if entry.minutes then
		return "Coin", Format.number(Income.earnings(State.data, entry.minutes * 60))
	elseif entry.gems then
		return "Gem", tostring(entry.gems)
	end
	return "Flask", tostring(entry.rp)
end

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local hint = Kit.title("", if compact then 18 else 25, { Size = UDim2.new(1, 0, 0, if compact then 22 else 32), Parent = parent })
	local updates = {}
	local gap = if compact then 8 else 12
	local top, foot = if compact then 27 else 42, if compact then 56 else 82
	local field = Kit.frame({ Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top - foot), Parent = parent })
	for day, entry in Daily :: { any } do
		-- Six small cards and a tall one for the seventh day.
		local last = day == 7
		local column, line = (day - 1) % 3, (day - 1) // 3
		local icon = amount(entry)
		local card = Kit.card({
			color = if last then Theme.Violet else Theme.Blue,
			Name = "Day" .. day,
			Position = if last then UDim2.new(0.72, gap, 0, 0) else UDim2.new(column * 0.24, 0, line * 0.5, line * gap / 2),
			Size = if last then UDim2.new(0.28, -gap, 1, 0) else UDim2.new(0.24, -gap / 2, 0.5, -gap / 2),
			Parent = field,
		})
		local frame = card.frame
		local picture = Kit.icon(if last then "Gift" else icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = if last then UDim2.fromScale(0.8, 0.8) else UDim2.fromScale(0.78, 0.78),
			SizeConstraint = if last then Enum.SizeConstraint.RelativeXX else Enum.SizeConstraint.RelativeYY,
			Parent = frame,
		})
		Kit.text(
			Locale.t("day", day),
			if compact then 15 else 21,
			{ Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -10, 0, if compact then 18 else 26), FontFace = Theme.FontHeavy, ZIndex = 2, Parent = frame }
		)
		local label = Kit.text("", if compact then 18 else 26, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -3),
			Size = UDim2.new(1, 0, 0, if compact then 21 else 30),
			TextXAlignment = CENTER,
			FontFace = Theme.FontNumber,
			ZIndex = 2,
			Parent = frame,
		})
		local both = if last
			then Parts.rewards({ gems = entry.gems, rp = entry.rp }, {
				anchor = Vector2.new(0.5, 1),
				position = UDim2.new(0.5, 0, 1, if compact then -8 else -14),
				size = UDim2.new(1, 0, 0, if compact then 26 else 38),
				height = if compact then 26 else 38,
				align = "Center",
				parent = frame,
			})
			else nil
		local size = if compact then 34 else 50
		local check = Kit.icon("Check", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = frame })
		table.insert(updates, function(nextDay: number, ready: boolean)
			local _, text = amount(entry)
			local taken, now = day < nextDay, day == nextDay and ready
			label.Text = if last then "" else text
			label.TextColor3 = if taken then Theme.Muted else Theme.White
			card.paint(if taken then Theme.Dark elseif now then Theme.Gold elseif last then Theme.Violet else Theme.Blue)
			card.mark(now, Theme.White)
			check.Visible = taken
			picture.ImageTransparency = if taken then 0.45 else 0
			if both then
				both.Visible = not taken
			end
		end)
	end
	local button = Kit.button({
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -2),
		size = UDim2.fromOffset(if compact then 260 else 360, if compact then 46 else 66),
		textSize = if compact then 23 else 32,
		color = Theme.Lime,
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
		button:set({ text = Locale.t(if ready then "claim" else "comeTomorrow"), icon = if ready then "Gift" else "Clock", enabled = ready })
	end
end

---------------------------------------------------------------- gifts for playing
local COLUMNS = 5
local COLORS = { Theme.Blue, Theme.Pink, Theme.Lime, Theme.Violet, Theme.Gold }

-- Picture and words of a gift.
local function content(gift: Gifts.Gift): (string, string)
	if gift.eggs then
		return Eggs.at(State.data.stats.bestDistance).model, Locale.t("eggGift", gift.eggs)
	elseif gift.boost then
		return "Booster", Locale.t("giftBoost", Locale.t("minutes", gift.boost // 60))
	end
	return amount(gift)
end

local function buildGifts(parent: Frame): () -> ()
	local compact = Kit.compact
	local top = if compact then 27 else 42
	local hint = Kit.title("", if compact then 17 else 24, { Size = UDim2.new(1, 0, 0, if compact then 22 else 32), Parent = parent })
	local field = Kit.frame({ Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top), Parent = parent })
	local gap = if compact then 8 else 12
	local wide = (Kit.inside.X - gap * (COLUMNS - 1)) // COLUMNS
	local foot = if compact then 32 else 46
	local updates = {}
	for i, gift in Gifts.List do
		local column, line = (i - 1) % COLUMNS, (i - 1) // COLUMNS
		local card = Kit.card({
			color = COLORS[column + 1],
			at = UDim2.fromScale(0.5, 0.38),
			Name = "Gift" .. i,
			Position = UDim2.new(0, column * (wide + gap), line * 0.5, line * gap / 2),
			Size = UDim2.new(0, wide, 0.5, -gap / 2),
			Parent = field,
		})
		local icon: ViewportFrame? = nil
		local shown = ""
		local label = Kit.text("", if compact then 15 else 21, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -foot - 6),
			Size = UDim2.new(1, 0, 0, if compact then 18 else 26),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 2,
			Parent = card.frame,
		})
		local button = Kit.button({
			name = "Open",
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -5),
			size = UDim2.new(1, -10, 0, foot),
			width = wide - 10,
			textSize = if compact then 16 else 23,
			color = Theme.Lime,
			parent = card.frame,
			onClick = function()
				local ok, reward = State.request("claimGift", i)
				if ok then
					Sound.play("rare")
					Kit.pop(card.frame, 1.12)
					Toast.reward(reward)
					local egg = Eggs.ById[reward.egg or ""]
					if egg then
						Toast.show(Locale.t("eggGift", reward.eggs), Theme.Pink, egg.model)
					end
					if reward.boost then
						Toast.show(Locale.t("boostOn", Locale.t("minutes", reward.boost // 60)), Theme.Yellow, "Booster")
					end
				end
			end,
		})
		updates[i] = function(time: number)
			local model, words = content(gift)
			if model ~= shown then
				shown = model
				if icon then
					icon:Destroy()
				end
				icon = Kit.icon(model, {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 3),
					Size = UDim2.new(1, -16, 1, -foot - (if compact then 22 else 32)),
					Parent = card.frame,
				})
			end
			label.Text = words
			label.TextSize = Kit.fit(words, if compact then 15 else 21, wide)
			local taken = Gifts.taken(State.data, i)
			card.paint(if taken then Theme.Dark else COLORS[column + 1])
			if taken then
				button:set({ text = Locale.t("claimed"), enabled = false })
			elseif time >= gift.time then
				button:set({ text = Locale.t("claim"), enabled = true })
			else
				button:set({ text = Format.clock(gift.time - time), enabled = false })
			end
		end
	end
	return function()
		local data = State.data
		local time = Gifts.time(data, Income.now())
		local ready, next = Gifts.state(data, Income.now())
		hint.Text = Locale.t(if ready > 0 or next then "giftsHint" else "giftsDone")
		for _, update in updates do
			update(time)
		end
	end
end

Kit.window("Daily", "winDaily", Theme.Red, {
	{ id = "Daily", title = "tabWeek", icon = "Clock", build = build },
	{ id = "Gifts", title = "tabGifts", head = "winGifts", icon = "Gift", build = buildGifts },
}, 800, 520)
return DailyWindow
