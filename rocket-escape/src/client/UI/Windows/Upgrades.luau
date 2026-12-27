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
local Overlay = require(Client.UI.Overlay)

local CENTER = Enum.TextXAlignment.Center
local COLORS = { power = Theme.Orange, fuel = Theme.Red, speed = Theme.Blue, control = Theme.Violet, coins = Theme.Gold, launch = Theme.Pink } :: { [string]: Color3 }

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
	local gap = if compact then 9 else 14
	local updates = {}
	for order, upgrade in Upgrades.List do
		local column, line = (order - 1) % 2, (order - 1) // 2
		local color = COLORS[upgrade.id]
		local card = Kit.card({
			color = color,
			at = false,
			Name = upgrade.id,
			Position = UDim2.new(column / 2, column * gap / 2, line / 3, line * gap / 3),
			Size = UDim2.new(0.5, -gap / 2, 1 / 3, -gap * 2 / 3),
			Parent = parent,
		})
		local size = if compact then 84 else 150
		local picture = Kit.frame({ Name = "Picture", Size = UDim2.new(0, size, 1, 0), ClipsDescendants = true, Parent = card.frame })
		Kit.rays(picture)
		local icon = Kit.icon(upgrade.icon, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.86, 0.86),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			Parent = picture,
		})
		local title = Locale.pick(upgrade.name)
		Kit.text(title, Kit.fit(title, if compact then 18 else 25, Kit.inside.X / 2 - size - (if compact then 78 else 104)), {
			Position = UDim2.fromOffset(size + 2, if compact then 4 else 12),
			Size = UDim2.new(1, -size - (if compact then 70 else 96), 0, if compact then 20 else 28),
			FontFace = Theme.FontHeavy,
			Parent = card.frame,
		})
		local level = Kit.text("", if compact then 14 else 19, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -9, 0, if compact then 5 else 15),
			Size = UDim2.fromOffset(90, 20),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = Theme.FontNumber,
			TextColor3 = Theme.Yellow,
			Parent = card.frame,
		})
		local value = Kit.text("", if compact then 14 else 19, {
			Position = UDim2.fromOffset(size + 2, if compact then 24 else 46),
			Size = UDim2.new(1, -size - 8, 0, if compact then 17 else 24),
			RichText = true,
			Parent = card.frame,
		})
		local _, set = Kit.bar({
			position = UDim2.fromOffset(size + 2, if compact then 43 else 78),
			size = UDim2.new(1, -size - 12, 0, if compact then 9 else 15),
			color = Theme.Lime,
			parent = card.frame,
		})
		local button = Kit.button({
			anchor = Vector2.new(0, 1),
			position = UDim2.new(0, size + 2, 1, if compact then -5 else -12),
			size = UDim2.new(1, -size - 12, 0, if compact then 33 else 52),
			textSize = if compact then 18 else 26,
			color = Theme.Lime,
			icon = "Coin",
			always = true,
			parent = card.frame,
			onClick = function()
				if State.request("buyUpgrade", upgrade.id) then
					Sound.play("buy")
					Kit.pop(icon, 1.35)
					-- Light runs over the card.
					local flash =
						Kit.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.White, BackgroundTransparency = 0.4, corner = 4, ZIndex = 5, Parent = card.frame })
					Kit.tween(flash, 0.35, { BackgroundTransparency = 1 })
					task.delay(0.36, function()
						flash:Destroy()
					end)
				end
			end,
		})
		if order == 1 then
			Kit.targets.BuyUpgrade = button.frame
		end
		table.insert(updates, function()
			local data = State.data
			local now = Stats.level(data, upgrade.id)
			level.Text = Locale.t("level", now, upgrade.max)
			set(now / upgrade.max)
			local text = effect(data, upgrade.id)
			if now < upgrade.max then
				data.upgrades[upgrade.id] = now + 1
				text ..= `  <font color="#{Theme.Yellow:ToHex()}">→ {string.match(effect(data, upgrade.id), "[%d%.,x]+[KMB]?%%?") or ""}</font>`
				data.upgrades[upgrade.id] = if now > 0 then now else nil
				local price = Upgrades.price(upgrade.id, now)
				button:set({ text = Format.number(price), icon = "Coin", enabled = data.coins >= price })
			else
				button:set({ text = Locale.t("max"), icon = "Crown", enabled = false })
			end
			value.Text = text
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
	local foot = if compact then 60 else 92
	local field = Kit.frame({ Name = "Tree", Size = UDim2.new(1, 0, 1, -foot - (if compact then 9 else 16)), Parent = parent })
	local gapX, gapY = 0.035, if compact then 0.05 else 0.06
	local w, h = (1 - gapX * 3) / 4, (1 - gapY * 2) / 3
	local function place(node: Tech.Node): (number, number)
		return (node.column - 1) * (w + gapX), (node.row - 1) * (h + gapY)
	end
	local function open(node: Tech.Node): boolean
		return node.needs == nil or State.data.tech[node.needs] == true
	end

	-- Lower edge: what the chosen research gives and its price.
	local selected: Tech.Node? = nil
	local update: () -> ()
	local detail = Kit.well({ Name = "Detail", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, foot), Parent = parent })
	local width = if compact then 160 else 230
	local name = Kit.text("", if compact then 18 else 26, {
		Position = UDim2.fromOffset(foot + 6, if compact then 8 else 14),
		Size = UDim2.new(1, -foot - width - 24, 0, if compact then 21 else 30),
		FontFace = Theme.FontHeavy,
		Parent = detail,
	})
	local desc = Kit.text("", if compact then 15 else 21, {
		Position = UDim2.fromOffset(foot + 6, if compact then 31 else 48),
		Size = UDim2.new(1, -foot - width - 24, 0, if compact then 18 else 26),
		FontFace = Theme.FontText,
		TextColor3 = Theme.Good,
		Parent = detail,
	})
	local picture: ViewportFrame? = nil
	local shown: Tech.Node? = nil
	local button = Kit.button({
		anchor = Vector2.new(1, 0.5),
		position = UDim2.new(1, -8, 0.5, 0),
		size = UDim2.fromOffset(width, foot - 14),
		textSize = if compact then 21 else 30,
		color = Theme.Lime,
		always = true,
		parent = detail,
		onClick = function()
			local node = selected
			if node and not State.data.tech[node.id] and State.request("buyTech", node.id) then
				Sound.play("rare")
				if picture then
					Kit.pop(picture, 1.4)
				end
			end
		end,
	})

	local lines: { [string]: { Frame } } = {}
	local function line(id: string, x1: number, y1: number, x2: number, y2: number)
		local horizontal = math.abs(y1 - y2) < 1e-6
		local frame = Kit.frame({
			Name = "Line",
			AnchorPoint = if horizontal then Vector2.new(0, 0.5) else Vector2.new(0.5, 0),
			Position = UDim2.fromScale(math.min(x1, x2), math.min(y1, y2)),
			Size = if horizontal then UDim2.new(math.abs(x2 - x1), 0, 0, 5) else UDim2.new(0, 5, math.abs(y2 - y1), 0),
			BackgroundColor3 = Theme.Grey,
			stroke = { Theme.Black, 1.5 },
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
		local card = Kit.card({
			class = "TextButton",
			color = Theme.Violet,
			at = false,
			Name = node.id,
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
			ZIndex = 2,
			Parent = field,
		})
		local frame = card.frame
		local size = if compact then 50 else 84
		Kit.icon(node.icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(size, size), Parent = frame })
		local title = Locale.pick(node.name)
		-- The longest word decides.
		local longest = ""
		for word in string.gmatch(title, "%S+") do
			longest = if #word > #longest then word else longest
		end
		Kit.text(title, Kit.fit(longest, if compact then 14 else 21, Kit.inside.X * w - size - 14), {
			Position = UDim2.fromOffset(size + 6, if compact then 4 else 10),
			Size = UDim2.new(1, -size - 8, 0, if compact then 30 else 46),
			FontFace = Theme.FontHeavy,
			TextWrapped = true,
			Parent = frame,
		})
		local height = if compact then 23 else 36
		local state = Kit.frame({
			Name = "State",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, size + 4, 1, if compact then -5 else -12),
			Size = UDim2.new(1, -size - 8, 0, height),
			Parent = frame,
		}, { Kit.list(true, 3) })
		local flask = Kit.icon("Flask", { Size = UDim2.fromOffset(height, height), LayoutOrder = 1, Parent = state })
		local label = Kit.text("", if compact then 17 else 25, {
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			FontFace = Theme.FontNumber,
			LayoutOrder = 2,
			Parent = state,
		})
		frame.Activated:Connect(function()
			Sound.play("click")
			selected = node
			update()
		end)
		table.insert(updates, function()
			local data = State.data
			local owned = data.tech[node.id] == true
			local can = open(node) and data.rp >= node.cost
			card.paint(if owned then Theme.Lime elseif can then Theme.Violet elseif open(node) then Theme.Blue else Theme.Dark)
			card.mark(selected == node, Theme.White)
			flask.Visible = not owned
			label.Text = if owned then Locale.t("done") else tostring(node.cost)
			label.TextColor3 = if owned then Theme.White elseif can then Theme.Yellow else Theme.Muted
			for _, item in lines[node.id] or {} do
				item.BackgroundColor3 = if open(node) then Theme.Lime else Theme.Grey
			end
		end)
	end
	update = function()
		local data = State.data
		if not selected then
			-- The cheapest research that can be done next.
			for _, node in Tech.List do
				if not data.tech[node.id] and open(node) and (not selected or node.cost < selected.cost) then
					selected = node
				end
			end
		end
		for _, refresh in updates do
			refresh()
		end
		local node = selected or Tech.List[1]
		if shown ~= node then
			shown = node
			if picture then
				picture:Destroy()
			end
			picture = Kit.icon(node.icon, { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(foot - 4, foot - 4), Parent = detail })
			name.Text = Locale.pick(node.name)
			desc.Text = Locale.pick(node.desc)
		end
		if data.tech[node.id] then
			button:set({ text = Locale.t("researched"), icon = "Check", enabled = false })
		else
			button:set({ text = tostring(node.cost), icon = if open(node) then "Flask" else "Lock", enabled = open(node) and data.rp >= node.cost })
		end
	end
	return update
end

---------------------------------------------------------------- rebirth
local function rebirth(parent: Frame): () -> ()
	local compact = Kit.compact
	local left = Kit.card({ color = Theme.Violet, at = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0.36, -8, 1, 0), Parent = parent }).frame
	local icon = Kit.icon("Rebirth", { Size = UDim2.new(1, -20, 1, if compact then -84 else -140), Position = UDim2.fromOffset(10, if compact then 14 else 26), Parent = left })
	local count = Kit.text("", if compact then 20 else 28, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -32 else -50),
		Size = UDim2.new(1, 0, 0, 30),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		Parent = left,
	})
	local multiplier = Kit.text("", if compact then 20 else 28, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -8 else -16),
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = Theme.Coin,
		Parent = left,
	})
	local right = Kit.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.64, -4, 1, 0), Parent = parent })
	local height = if compact then 31 else 48
	local rows = Kit.frame({ Name = "Rows", Size = UDim2.new(1, 0, 1, if compact then -58 else -84), Parent = right }, { Kit.list(false, if compact then 4 else 8) })
	local texts = {}
	for i, name in { "Coin", "Gem", "Star", "Coin", "Up", "Rocket", "Lock" } do
		local color = if i <= 3 then Theme.Good elseif i <= 6 then Theme.Bad else Theme.Gem
		local item = Kit.well({ Size = UDim2.new(1, 0, 0, height), LayoutOrder = i, Parent = rows })
		Kit.icon(name, { Size = UDim2.fromOffset(height - 3, height - 3), Position = UDim2.fromOffset(6, 1), Parent = item })
		texts[i] =
			Kit.text("", if compact then 15 else 21, { Position = UDim2.fromOffset(height + 12, 0), Size = UDim2.new(1, -height - 16, 1, 0), TextColor3 = color, Parent = item })
	end
	local button = Kit.button({
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 2, 1, -2),
		size = UDim2.new(1, -4, 0, if compact then 48 else 68),
		textSize = if compact then 22 else 32,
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
			button:set({ text = Locale.t("max"), icon = "Crown", enabled = false })
		else
			button:set({ text = `{Locale.t("rebirthButton")}  {Format.number(Rebirth.price(n))}`, icon = "Coin", enabled = data.coins >= Rebirth.price(n) })
		end
		Kit.pop(icon, 1.08)
	end
end

Kit.window("Upgrades", "winUpgrades", Theme.Orange, {
	{ id = "Upgrades", title = "tabUpgrades", icon = "Up", build = upgrades },
	{ id = "Research", title = "tabResearch", head = "headResearch", icon = "Flask", build = research },
	{ id = "Rebirth", title = "tabRebirth", head = "headRebirth", icon = "Rebirth", build = rebirth },
})
return true
