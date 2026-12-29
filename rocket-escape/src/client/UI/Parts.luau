--!strict
-- Pieces used by several windows: money, rewards, prices, colours of rarities and worlds, confetti.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Base = require(Shared.Config.Base)
local Eggs = require(Shared.Config.Eggs)
local Enchants = require(Shared.Config.Enchants)
local GameConfig = require(Shared.Config.GameConfig)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Stats = require(Shared.Stats)
local Rarity = require(Shared.Config.Rarity)
local Worlds = require(Shared.Config.Worlds)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)

local Parts = {}

Parts.Currency = {
	coins = { icon = "Coin", color = Theme.Coin },
	gems = { icon = "Gem", color = Theme.Gem },
	rp = { icon = "Flask", color = Theme.Research },
} :: { [string]: { icon: string, color: Color3 } }
Parts.Order = { "coins", "gems", "rp" }

function Parts.priceIcon(currency: string): string
	return Parts.Currency[currency].icon
end

function Parts.canPay(currency: string, price: number): boolean
	return State.data ~= nil and State.data[currency] >= price
end

-- Money of the player: icon and number, without a panel; earning: also what the pets bring every second.
-- Returns the row and a function that updates it.
local shown: { [string]: number } = {}
function Parts.money(height: number, props: { [any]: any }, earning: boolean?): (Frame, () -> ())
	props.Name = "Money"
	props.Size = props.Size or UDim2.fromOffset(0, height)
	props.AutomaticSize = if props.Size.X.Offset == 0 then Enum.AutomaticSize.X else Enum.AutomaticSize.None
	local row = Kit.frame(props, { Kit.list(true, height * 0.45, "Center") })
	local items = {}
	local income: TextLabel? = nil
	for order, currency in Parts.Order do
		local info = Parts.Currency[currency]
		local frame, label = Kit.amount(info.icon, "0", { name = currency, height = height, color = info.color, order = order * 2, parent = row })
		items[currency] = { frame = frame, label = label }
		if earning and currency == "coins" then
			income = Kit.text("", math.floor(height * 0.55), {
				Name = "Income",
				Size = UDim2.fromOffset(0, height),
				AutomaticSize = Enum.AutomaticSize.X,
				FontFace = Theme.FontNumber,
				TextColor3 = Theme.Good,
				LayoutOrder = 3,
				Parent = row,
			})
		end
	end
	return row,
		function()
			for currency, item in items do
				local value = State.data[currency]
				item.label.Text = Format.number(value)
				if value > (shown[currency] or value) then
					Kit.pop(item.frame, 1.25)
				end
			end
			for currency in items do
				shown[currency] = State.data[currency]
			end
			if income then
				local perSecond = Income.perSecond(State.data)
				income.Text = if perSecond > 0 then Locale.t("perSecond", Format.number(perSecond)) else ""
				income.Visible = perSecond > 0
			end
		end
end

-- One more place in the yard: price on the button; false when there are no more to buy.
function Parts.placeButton(button: Kit.Button, before: string?): boolean
	local data = State.data
	if data.base.extra >= Base.EXTRA or Stats.places(data) >= GameConfig.PLACES then
		return false
	end
	local price = Base.extraPrice(data.base.extra)
	button:set({ text = (before or "") .. Format.number(price), enabled = data.coins >= price })
	return true
end

function Parts.buyPlace()
	if State.request("buyPlace") then
		Sound.play("rebirth")
	end
end

Kit.balance = function(header: Frame): () -> ()
	local height = if Kit.compact then 25 else 34
	local _, update = Parts.money(height, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, if Kit.compact then -48 else -64, 0.5, -1),
		ZIndex = 4,
		Parent = header,
	})
	return update
end

-- "+100", "+5" with their icons, eggs and minutes of the double income too. props: height, color, and those of the row (anchor, position, size, order, align, parent)
function Parts.rewards(reward: { [string]: number }, props: { [any]: any }): Frame
	local height = props.height or 24
	local row = Kit.frame(
		{
			Name = "Rewards",
			Size = props.size or UDim2.fromOffset(0, height),
			AutomaticSize = if props.size then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
			Position = props.position,
			AnchorPoint = props.anchor,
			LayoutOrder = props.order,
			ZIndex = 2,
			Parent = props.parent,
		} :: { [any]: any },
		{ Kit.list(true, height * 0.35, props.align) }
	)
	for i, currency in Parts.Order do
		local amount = reward[currency]
		if amount and amount > 0 then
			local info = Parts.Currency[currency]
			Kit.amount(info.icon, "+" .. Format.number(amount), { height = height, color = info.color, order = i, parent = row })
		end
	end
	if reward.eggs then
		Kit.amount("Egg", "+" .. reward.eggs, { height = height, color = Theme.Pink, order = 5, parent = row })
	end
	if reward.boost then
		Kit.amount("Booster", Locale.t("minutes", reward.boost // 60), { height = height, color = Theme.Yellow, order = 6, parent = row })
	end
	return row
end

-- Bright enough to be read on a dark panel.
function Parts.rarityColor(rarity: string): Color3
	return if rarity == "Secret" then Theme.White else Kit.tint(Rarity.Color[rarity], 0.35)
end

function Parts.rarity(rarity: string, size: number, props: { [any]: any }): TextLabel
	props.TextColor3 = Parts.rarityColor(rarity)
	props.FontFace = Theme.FontNumber
	return Kit.text(Locale.t("rarity" .. rarity), size, props)
end

-- "Fire x1.5"
function Parts.enchant(enchant: Enchants.Enchant): string
	return `{Locale.pick(enchant.name)} ×{enchant.factor}`
end

-- The name of an enchantment on a dark panel or on a card.
function Parts.enchantColor(enchant: Enchants.Enchant): Color3
	return Kit.tint(enchant.color, 0.3)
end

-- Colour of the cards that belong to a world.
local WORLD: { [string]: Color3 } = { Earth = Theme.Lime, Moon = Theme.Grey, Mars = Theme.Orange, Crystal = Theme.Violet, Ice = Theme.Blue, Golden = Theme.Gold }
function Parts.worldColor(id: string): Color3
	local world = Worlds.ById[id]
	return WORLD[id] or (if world then world.color else Theme.Blue)
end

-- "28%", "1.8%", "0.02%"
function Parts.percent(value: number): string
	local digits = if value >= 10 then 0 elseif value >= 1 then 1 else 2
	local text = string.format("%." .. digits .. "f", value)
	if digits > 0 then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return text .. "%"
end

-- The highest egg in the nest.
function Parts.bestEgg(data: any): string?
	for i = #Eggs.List, 1, -1 do
		if (data.eggs[Eggs.List[i].id] or 0) > 0 then
			return Eggs.List[i].id
		end
	end
	return nil
end

function Parts.eggCount(data: any): number
	local count = 0
	for _, amount in data.eggs do
		count += amount
	end
	return count
end

-- A dark panel with a large picture. Returns the panel, the function that shows an item in it, the texts of the name
-- and of the corner, and the card behind the picture.
type Show = (model: string, color: Color3, silhouette: boolean, enchant: string?) -> ()
function Parts.detail(parent: Frame, props: { [any]: any }, lower: number): (Frame, Show, TextLabel, TextLabel, Frame)
	local compact = Kit.compact
	props.Name, props.Parent = "Detail", parent
	local panel = Kit.well(props)
	local backdrop = Kit.card({ color = Theme.Blue, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -lower), Parent = panel })
	local preview = Kit.frame({ Name = "Picture", Size = UDim2.fromScale(1, 1), Parent = backdrop.frame })
	local corner = Kit.text("", if compact then 14 else 19, { Position = UDim2.fromOffset(9, 4), FontFace = Theme.FontNumber, ZIndex = 3, Parent = backdrop.frame })
	local name = Kit.text("", if compact then 19 else 26, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.FontHeavy,
		ZIndex = 3,
		Parent = backdrop.frame,
	})
	local shown = ""
	return panel,
		function(model, color, silhouette, enchant)
			local key = `{model} {silhouette} {enchant}`
			if key ~= shown then
				shown = key
				preview:ClearAllChildren()
				backdrop.paint(color)
				Kit.icon(model, { Size = UDim2.fromScale(1, 1), Parent = preview }, { spin = not silhouette, silhouette = silhouette, enchant = enchant })
			end
		end,
		name,
		corner,
		backdrop.frame
end

local CONFETTI = { Theme.Lime, Theme.Blue, Theme.Gold, Theme.Pink, Theme.Violet, Theme.Red }
function Parts.confetti(parent: Instance)
	for i = 1, 36 do
		local x = math.random()
		local piece = Kit.frame({
			Name = "Confetti",
			Position = UDim2.new(x, 0, 0, -20),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(12, 20)),
			Rotation = math.random(0, 360),
			BackgroundColor3 = CONFETTI[i % #CONFETTI + 1],
			stroke = { Theme.Black, 1.5 },
			ZIndex = 4,
			Parent = parent,
		})
		local seconds = 1.4 + math.random() * 1.6
		Kit.tween(piece, seconds, { Position = UDim2.new(x + (math.random() - 0.5) * 0.2, 0, 1, 30), Rotation = math.random(-720, 720) }, Enum.EasingStyle.Linear)
		task.delay(seconds, function()
			piece:Destroy()
		end)
	end
end

return Parts
