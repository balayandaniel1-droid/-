--!strict
-- Pieces used by several windows: money, rewards, prices, rarity labels.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Format)
local Rarity = require(Shared.Config.Rarity)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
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

-- Money of the player: icon and number, without a panel. Returns the row and a function that updates it.
local shown: { [string]: number } = {}
function Parts.money(height: number, props: { [any]: any }): (Frame, () -> ())
	props.Name = "Money"
	props.Size = props.Size or UDim2.fromOffset(0, height)
	props.AutomaticSize = if props.Size.X.Offset == 0 then Enum.AutomaticSize.X else Enum.AutomaticSize.None
	local row = Kit.frame(props, { Kit.list(true, height * 0.45, "Center") })
	local items = {}
	for order, currency in Parts.Order do
		local info = Parts.Currency[currency]
		local frame, label = Kit.amount(info.icon, "0", { name = currency, height = height, color = info.color, order = order, parent = row })
		items[currency] = { frame = frame, label = label }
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

-- "+100", "+5" with their icons. props: height, color, and those of the row (anchor, position, size, order, align, parent)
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

local BONUS = { "coins", "fuel", "speed", "research", "magnet" }
function Parts.petBonus(bonus: { [string]: number }): string
	local parts = {}
	for _, kind in BONUS do
		if bonus[kind] then
			table.insert(parts, `+{math.floor(bonus[kind] * 100 + 0.5)}% {Locale.t("bonus_" .. kind)}`)
		end
	end
	return table.concat(parts, "\n")
end

return Parts
