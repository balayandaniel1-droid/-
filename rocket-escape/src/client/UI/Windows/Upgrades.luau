--!strict
-- Upgrades for coins, research for Research Points, Rebirth.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Upgrades = require(Shared.Config.Upgrades)
local Tech = require(Shared.Config.Tech)
local Rebirth = require(Shared.Config.Rebirth)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Overlay = require(Client.UI.Overlay)

local COLORS = { power = Theme.Orange, fuel = Theme.Green, speed = Theme.Blue, control = Theme.Violet, coins = Theme.Coin, launch = Theme.Red } :: { [string]: Color3 }

---------------------------------------------------------------- upgrades
-- What the player really gets, taken from the same formulas as the flight.
local function effect(data: any, id: string): string
	local stats = Stats.flight(data)
	if id == "power" then
		return Locale.t("effPower", Format.number(stats.power * 100))
	elseif id == "fuel" then
		return Locale.t("effFuel", string.format("%.1f", stats.fuel / stats.burn))
	elseif id == "speed" then
		return Format.speed(stats.speed)
	elseif id == "control" then
		return Locale.t("effControl", math.floor(stats.control))
	elseif id == "coins" then
		return Locale.t("effCoins", Format.multiplier(stats.coins))
	end
	return Locale.t("effLaunch", math.floor(stats.start * 100))
end

local function upgrades(parent: Frame): () -> ()
	local compact = Kit.compact
	local height = if compact then 98 else 134
	local columns = 2
	local width = math.floor((math.min(Kit.width - 24, 940) - 28 - 8 - 12 - 8) / columns)
	local grid = Kit.scroll({ grid = Vector2.new(width, height), gap = 12, parent = parent })
	local updates = {}
	for order, upgrade in Upgrades.List do
		local color = COLORS[upgrade.id]
		local card = Kit.frame({ Name = upgrade.id, BackgroundColor3 = Theme.Card, corner = 16, LayoutOrder = order, Parent = grid })
		local box = Kit.frame({
			Size = UDim2.fromOffset(height - 20, height - 20),
			Position = UDim2.fromOffset(10, 10),
			BackgroundColor3 = Kit.tint(color, 0.72),
			corner = 14,
			Parent = card,
		})
		local icon = Kit.icon(upgrade.icon, { Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Parent = box })
		local x = height + 2
		Kit.text(
			Locale.pick(upgrade.name),
			if compact then 16 else 19,
			{ Position = UDim2.fromOffset(x, 8), Size = UDim2.new(1, -x - 74, 0, 24), FontFace = Theme.FontHeavy, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card }
		)
		local level = Kit.text("", 14, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 10),
			Size = UDim2.fromOffset(66, 20),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Theme.Muted,
			Parent = card,
		})
		local value = Kit.text(
			"",
			if compact then 13 else 15,
			{ Position = UDim2.fromOffset(x, if compact then 30 else 34), Size = UDim2.new(1, -x - 12, 0, 20), RichText = true, TextColor3 = Theme.Muted, Parent = card }
		)
		-- One mark for every two levels: progress is visible at a glance.
		local marks = {}
		local row = Kit.frame(
			{ Name = "Marks", Position = UDim2.fromOffset(x, if compact then 51 else 60), Size = UDim2.new(1, -x - 12, 0, 7), Parent = card },
			{ Kit.list(true, 3) }
		)
		local count = upgrade.max // 2
		for i = 1, count do
			marks[i] = Kit.frame({ Size = UDim2.new(1 / count, -3, 1, 0), BackgroundColor3 = Theme.Line, corner = 3, LayoutOrder = i, Parent = row })
		end
		local shown = -1
		local button: Kit.Button
		button = Kit.button({
			anchor = Vector2.new(1, 1),
			position = UDim2.new(1, -12, 1, -8),
			size = UDim2.new(1, -x - 12, 0, if compact then 30 else 44),
			textSize = if compact then 15 else 18,
			color = Theme.Green,
			icon = "Coin",
			always = true,
			parent = card,
			onClick = function()
				if State.request("buyUpgrade", upgrade.id) then
					Sound.play("buy")
					Kit.pop(icon, 1.35)
					-- A ring of light runs over the card.
					local flash = Kit.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = 0.45, corner = 16, ZIndex = 5, Parent = card })
					Kit.tween(flash, 0.35, { BackgroundTransparency = 1 })
					task.delay(0.36, function()
						flash:Destroy()
					end)
				end
			end,
		})
		table.insert(updates, function()
			local data = State.data
			local now = Stats.level(data, upgrade.id)
			level.Text = Locale.t("level", now, upgrade.max)
			local text = effect(data, upgrade.id)
			if now < upgrade.max then
				data.upgrades[upgrade.id] = now + 1
				text ..= `  <font color="#1E9E45">→ {string.match(effect(data, upgrade.id), "[%d%.,x]+[KMB]?%%?") or ""}</font>`
				data.upgrades[upgrade.id] = if now > 0 then now else nil
				local price = Upgrades.price(upgrade.id, now)
				button:set({ text = Format.number(price), icon = "Coin", enabled = data.coins >= price })
			else
				button:set({ text = Locale.t("max"), icon = false, enabled = false })
			end
			value.Text = text
			for i, mark in marks do
				mark.BackgroundColor3 = if i * 2 <= now then color elseif i * 2 - 1 == now then Kit.tint(color, 0.5) else Theme.Line
			end
			if shown >= 0 and now > shown and marks[math.ceil(now / 2)] then
				Kit.pop(marks[math.ceil(now / 2)], 1.8)
			end
			shown = now
		end)
	end
	return function()
		for _, update in updates do
			update()
		end
	end
end

---------------------------------------------------------------- research
local function research(parent: Frame): () -> ()
	local compact = Kit.compact
	local _, balance = Kit.pill("Flask", "0", { height = if compact then 24 else 30, color = Theme.Research, parent = parent })
	Kit.text(Locale.t("researchHint"), 14, {
		Position = UDim2.fromOffset(130, 0),
		Size = UDim2.new(1, -130, 0, if compact then 24 else 30),
		TextColor3 = Theme.Muted,
		FontFace = Theme.FontText,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = parent,
	})
	local top = if compact then 30 else 40
	local field = Kit.frame({ Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top), Parent = parent })
	local gapX, gapY = 0.045, if compact then 0.05 else 0.07
	local w, h = (1 - gapX * 3) / 4, (1 - gapY * 2) / 3
	local function place(node: Tech.Node): (number, number)
		return (node.column - 1) * (w + gapX), (node.row - 1) * (h + gapY)
	end
	local lines: { [string]: { Frame } } = {}
	local function line(id: string, x1: number, y1: number, x2: number, y2: number)
		local horizontal = math.abs(y1 - y2) < 1e-6
		local frame = Kit.frame({
			Name = "Line",
			AnchorPoint = if horizontal then Vector2.new(0, 0.5) else Vector2.new(0.5, 0),
			Position = UDim2.fromScale(math.min(x1, x2), math.min(y1, y2)),
			Size = if horizontal then UDim2.new(math.abs(x2 - x1), 0, 0, 5) else UDim2.new(0, 5, math.abs(y2 - y1), 0),
			BackgroundColor3 = Theme.Line,
			Parent = field,
		})
		lines[id] = lines[id] or {}
		table.insert(lines[id], frame)
	end
	local updates = {}
	for _, node in Tech.List do
		local x, y = place(node)
		local previous = node.needs and Tech.ById[node.needs]
		if previous then
			local px, py = place(previous)
			local from, to, middle = px + w, x, px + w + gapX / 2
			line(node.id, from, py + h / 2, middle, py + h / 2)
			if previous.row ~= node.row then
				line(node.id, middle, py + h / 2, middle, y + h / 2)
			end
			line(node.id, middle, y + h / 2, to, y + h / 2)
		end
		local card = Parts.card({ name = node.id, position = UDim2.fromScale(x, y), size = UDim2.fromScale(w, h), parent = field })
		card.ZIndex = 2
		local mark = Parts.outline(card)
		local size = if compact then 38 else 44
		local icon = Kit.icon(node.icon, { Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(5, 5), Parent = card })
		Kit.text(
			Locale.pick(node.name),
			if compact then 12 else 13,
			{ Position = UDim2.fromOffset(size + 9, 4), Size = UDim2.new(1, -size - 12, 0, 20), FontFace = Theme.FontHeavy, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card }
		)
		Kit.text(Locale.pick(node.desc), if compact then 11 else 12, {
			Position = UDim2.fromOffset(size + 9, if compact then 21 else 24),
			Size = UDim2.new(1, -size - 14, 0, if compact then 28 else 48),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			FontFace = Theme.FontText,
			TextColor3 = Theme.Muted,
			Parent = card,
		})
		local state = Kit.frame({
			Name = "State",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 6, 1, -6),
			Size = UDim2.new(1, -12, 0, if compact then 20 else 30),
			corner = 8,
			BackgroundColor3 = Theme.Research,
			Parent = card,
		}, { Kit.list(true, 4, "Center") })
		local flask = Kit.icon("Flask", { Size = UDim2.fromOffset(20, 20), LayoutOrder = 1, Parent = state })
		local label = Kit.text(
			"",
			if compact then 13 else 16,
			{ Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Theme.White, LayoutOrder = 2, Parent = state }
		)
		local busy = false
		card.Activated:Connect(function()
			if busy or State.data.tech[node.id] then
				return
			end
			busy = true
			if State.request("buyTech", node.id) then
				Sound.play("rare")
				Kit.pop(icon, 1.4)
			end
			busy = false
		end)
		table.insert(updates, function()
			local data = State.data
			local owned = data.tech[node.id] == true
			local open = node.needs == nil or data.tech[node.needs] == true
			card.BackgroundColor3 = if owned then Kit.tint(Theme.Research, 0.72) elseif open then Theme.Card else Kit.tint(Theme.Grey, 0.55)
			mark(owned, Theme.Research)
			flask.Visible = not owned
			label.Text = if owned then Locale.t("researched") else tostring(node.cost)
			state.BackgroundColor3 = if owned or (open and data.rp >= node.cost) then Theme.Research else Theme.Grey
			for _, item in lines[node.id] or {} do
				item.BackgroundColor3 = if open then Theme.Research else Theme.Line
			end
		end)
	end
	return function()
		balance.Text = Format.number(State.data.rp)
		for _, update in updates do
			update()
		end
	end
end

---------------------------------------------------------------- rebirth
local function rebirth(parent: Frame): () -> ()
	local compact = Kit.compact
	local left = Kit.frame({ Size = UDim2.new(0.36, -8, 1, 0), BackgroundColor3 = Kit.tint(Theme.Violet, 0.75), corner = 16, Parent = parent })
	Kit.icon("IconRebirth", { Size = UDim2.new(1, -20, 1, if compact then -64 else -90), Position = UDim2.fromOffset(10, 4), Parent = left }, { spin = true })
	local count = Kit.text("", if compact then 18 else 24, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -30 else -44),
		Size = UDim2.new(1, -16, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.FontHeavy,
		Parent = left,
	})
	local multiplier = Kit.text("", if compact then 14 else 17, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -10 else -16),
		Size = UDim2.new(1, -16, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Theme.Violet,
		Parent = left,
	})
	local right = Kit.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.64, -8, 1, 0), Parent = parent })
	local rows = Kit.scroll({ size = UDim2.new(1, 0, 1, if compact then -54 else -70), gap = if compact then 5 else 8, padding = 0, parent = right })
	local texts = {}
	local function row(order: number, color: Color3, icon: string): TextLabel
		local item = Kit.frame({ Size = UDim2.new(1, 0, 0, if compact then 34 else 46), BackgroundColor3 = Theme.Card, corner = 11, LayoutOrder = order, Parent = rows })
		Kit.frame({ Size = UDim2.new(0, 6, 1, -14), Position = UDim2.fromOffset(8, 7), BackgroundColor3 = color, corner = 3, Parent = item })
		Kit.icon(
			icon,
			{ Size = UDim2.fromOffset(if compact then 28 else 38, if compact then 28 else 38), Position = UDim2.fromOffset(20, if compact then 3 else 4), Parent = item }
		)
		return Kit.text(
			"",
			if compact then 13 else 16,
			{ Position = UDim2.fromOffset(if compact then 54 else 66, 0), Size = UDim2.new(1, -72, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = item }
		)
	end
	for i, icon in { "Coin", "Gem", "IconPaw", "Coin", "IconWrench", "BlueComet", "PlanetMars" } do
		texts[i] = row(i, if i <= 3 then Theme.Green elseif i <= 6 then Theme.Red else Theme.Blue, icon)
	end
	local button: Kit.Button
	button = Kit.button({
		anchor = Vector2.new(0, 1),
		position = UDim2.fromScale(0, 1),
		size = UDim2.new(1, 0, 0, if compact then 46 else 58),
		textSize = if compact then 18 else 22,
		color = Theme.Violet,
		always = true,
		parent = right,
		onClick = function()
			local data = State.data
			if data.coins < Rebirth.price(data.rebirths) then
				State.failed:fire("noCoins")
				return
			end
			-- The reset cannot be undone, so the player confirms it.
			if Overlay.confirm(Locale.t("rebirthAsk"), Locale.t("rebirthWarn"), Locale.t("rebirthYes"), Theme.Violet) then
				local ok, result = State.request("rebirth")
				if ok then
					Kit.close()
					Overlay.rebirth(result)
				end
			end
		end,
	})
	return function()
		local data = State.data
		local n = data.rebirths
		count.Text = Locale.t("rebirthCount", n)
		multiplier.Text = Locale.t("effCoins", Format.multiplier(1 + n * Rebirth.COIN_BONUS))
		texts[1].Text = Locale.t("rebirthBonus", math.floor(Rebirth.COIN_BONUS * 100))
		texts[2].Text = Locale.t("rebirthGems", Rebirth.gems(n))
		texts[3].Text = if n + 1 == Rebirth.PET_SLOT_AT then Locale.t("rebirthSlot") elseif n < 3 then Locale.t("rebirthRockets") else Locale.t("rebirthMore")
		texts[4].Text = Locale.t("rebirthLoseCoins")
		texts[5].Text = Locale.t("rebirthLoseUpgrades")
		texts[6].Text = Locale.t("rebirthLoseRockets")
		texts[7].Text = Locale.t("rebirthKeep")
		if n >= Rebirth.MAX then
			button:set({ text = Locale.t("max"), enabled = false })
		else
			button:set({ text = `{Locale.t("rebirthButton")}  {Format.number(Rebirth.price(n))}`, icon = "Coin", enabled = data.coins >= Rebirth.price(n) })
		end
	end
end

Kit.window("Upgrades", "winUpgrades", "IconWrench", Theme.Violet, {
	{ id = "Upgrades", title = "tabUpgrades", build = upgrades },
	{ id = "Research", title = "tabResearch", build = research },
	{ id = "Rebirth", title = "tabRebirth", build = rebirth },
})
return true
