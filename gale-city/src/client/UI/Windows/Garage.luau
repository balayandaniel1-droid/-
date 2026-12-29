--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent.Parent
local Cars = require(ReplicatedStorage.Shared.Config.Cars)
local Format = require(ReplicatedStorage.Shared.Format)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

local CENTER = Enum.TextXAlignment.Center

local function ask(sound: string, ...: any)
	if State.request(...) then
		Sound.play(sound)
	end
end

local function cars(parent: Frame): () -> ()
	local updates = {}
	local gap = 10
	local k = if Kit.compact then 1 else 1.35
	for i, car in Cars.List do
		local card = Kit.card({
			color = ({ Theme.Lime, Theme.Gold, Theme.Orange })[i],
			Name = car.id,
			Position = UDim2.new((i - 1) / 3, if i == 1 then 0 else gap / 3 * (i - 1), 0, 0),
			Size = UDim2.new(1 / 3, -gap * 2 / 3, 1, 0),
			Parent = parent,
		}).frame
		Kit.text(
			Locale.pick(car.name),
			23 * k,
			{ Name = "Name", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 26 * k), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, ZIndex = 3, Parent = card }
		)
		local own = State.data.cars[car.id]
		local picture = Kit.icon(
			car.id,
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26 * k), Size = UDim2.new(1, -10, 0.42, 0), ZIndex = 2, Parent = card },
			{ spin = true, paint = if own then Color3.fromHex(own.paint) else nil }
		)
		picture.Name = "Picture"
		local bars = {}
		for n, key in { "speed", "pull", "grip" } do
			local y = UDim2.new(0, 10, 0.42, 30 * k + (n - 1) * 21 * k)
			Kit.text(Locale.t(key), 13 * k, { Position = y, Size = UDim2.new(0.42, 0, 0, 17 * k), ZIndex = 3, Parent = card })
			local _, set = Kit.bar({ position = y + UDim2.fromScale(0.42, 0), size = UDim2.new(0.58, -22, 0, 15 * k), color = Theme.Yellow, parent = card })
			bars[n] = set
		end
		local button = Kit.button({
			name = "Take",
			text = "",
			color = Theme.Lime,
			textSize = 18 * k,
			size = UDim2.new(1, -20, 0, 36 * k),
			width = 150 * k,
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -9),
			ZIndex = 3,
			parent = card,
			onClick = function()
				if State.data.cars[car.id] then
					ask("equip", "useCar", car.id)
				else
					ask("buy", "buyCar", car.id)
				end
			end,
		})
		table.insert(updates, function()
			local data = State.data
			local mine = data.cars[car.id]
			local now = Stats.car(car.id, mine)
			bars[1](now.top / 175)
			bars[2](now.pull / 86)
			bars[3](now.grip / 10)
			if not mine then
				button:set({ text = Format.number(car.price), icon = "Coin", color = Theme.Lime, enabled = data.coins >= car.price })
			elseif data.car == car.id then
				button:set({ text = Locale.t("chosen"), icon = "Check", color = Theme.Dark, enabled = true })
			else
				button:set({ text = Locale.t("choose"), icon = false, color = Theme.Blue, enabled = true })
			end
		end)
	end
	return function()
		for _, update in updates do
			update()
		end
	end
end

local ICONS: { [string]: string } = { engine = "Bolt", grip = "Drift", cabin = "Star" }

local function tuning(parent: Frame): () -> ()
	local updates = {}
	local k = if Kit.compact then 1 else 1.35
	for i, part in { "engine", "grip", "cabin" } do
		local rule = GameConfig.UPGRADES[part]
		local row = Kit.well({ Name = part, Position = UDim2.new(0, 0, (i - 1) / 3, (i - 1) * 3), Size = UDim2.new(1, 0, 1 / 3, -6), Parent = parent })
		Kit.icon(ICONS[part], { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(54 * k, 54 * k), Parent = row })
		Kit.text(
			Locale.t("up_" .. part),
			21 * k,
			{ Name = "Name", Position = UDim2.new(0, 74 * k, 0.5, -32 * k), Size = UDim2.new(0.5, 0, 0, 23 * k), FontFace = Theme.FontHeavy, Parent = row }
		)
		Kit.text(
			Locale.t(`up_{part}_about`),
			14 * k,
			{ Name = "About", Position = UDim2.new(0, 74 * k, 0.5, -9 * k), Size = UDim2.new(0.55, 0, 0, 17 * k), TextColor3 = Theme.Muted, Parent = row }
		)
		local _, set = Kit.bar({ position = UDim2.new(0, 74 * k, 0.5, 12 * k), size = UDim2.new(1, -250 * k, 0, 17 * k), color = Theme.Lime, textSize = 12 * k, parent = row })
		local button = Kit.button({
			name = "Buy",
			icon = "Coin",
			text = "",
			color = Theme.Lime,
			textSize = 20 * k,
			size = UDim2.fromOffset(140 * k, 46 * k),
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -10, 0.5, 0),
			parent = row,
			onClick = function()
				ask("buy", "upgrade", part)
			end,
		})
		table.insert(updates, function()
			local data = State.data
			local level, price = Stats.level(data, data.car, part), Stats.upgradePrice(data, data.car, part)
			set(level / rule.max, Locale.t("level", level, rule.max))
			if price then
				button:set({ text = Format.number(price), icon = "Coin", enabled = data.coins >= price })
			else
				button:set({ text = Locale.t("max"), icon = false, enabled = false })
			end
		end)
	end
	return function()
		for _, update in updates do
			update()
		end
	end
end

local function paint(parent: Frame): () -> ()
	local k = if Kit.compact then 1 else 1.35
	local holder = Kit.frame({ Name = "Car", Size = UDim2.fromScale(0.5, 1), Parent = parent })
	local colors = Kit.frame({ Name = "Colors", Position = UDim2.fromScale(0.52, 0), Size = UDim2.new(0.48, 0, 1, -34 * k), Parent = parent })
	Kit.amount(
		"Coin",
		Format.number(GameConfig.PAINT_PRICE),
		{ height = 28 * k, anchor = Vector2.new(0.5, 1), position = UDim2.fromScale(0.76, 1), color = Theme.Coin, parent = parent }
	)
	local marks: { [string]: Frame } = {}
	for i, color in GameConfig.PAINTS do
		local button = Kit.new("TextButton", {
			Name = color,
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = Color3.fromHex(color),
			Position = UDim2.new((i - 1) % 5 / 5, 4, (i - 1) // 5 / 2, 4),
			Size = UDim2.new(1 / 5, -8, 1 / 2, -10),
			corner = 9,
			stroke = { Theme.Black, 3 },
			Parent = colors,
		})
		marks[color] = Kit.icon(
			"Check",
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30 * k, 30 * k), Visible = false, Parent = button }
		) :: any
		button.Activated:Connect(function()
			if State.data.cars[State.data.car].paint ~= color then
				ask("buy", "paint", color)
			end
		end)
	end
	local shown = ""
	return function()
		local data = State.data
		local own = data.cars[data.car]
		for color, mark in marks do
			mark.Visible = color == own.paint
		end
		if shown ~= data.car .. own.paint then
			shown = data.car .. own.paint
			holder:ClearAllChildren()
			Kit.icon(data.car, { Size = UDim2.fromScale(1, 1), Parent = holder }, { spin = true, paint = Color3.fromHex(own.paint) })
		end
	end
end

Kit.window("Garage", "garage", Theme.Orange, {
	{ id = "cars", title = "cars", icon = "Car", build = cars },
	{ id = "tuning", title = "tuning", icon = "Wrench", build = tuning },
	{ id = "paint", title = "paint", icon = "Paint", build = paint },
}, 860, 560)
return true
