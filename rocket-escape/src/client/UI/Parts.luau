--!strict
-- Pieces used by several windows: rewards, prices, rarity labels.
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

-- Pills "+100", "+5"
function Parts.rewards(reward: { [string]: number }, props: { [any]: any }): Frame
	local row = Kit.frame(
		{
			Name = "Rewards",
			Size = props.size or UDim2.fromOffset(0, 26),
			AutomaticSize = if props.size then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
			Position = props.position,
			AnchorPoint = props.anchor,
			LayoutOrder = props.order,
			Parent = props.parent,
		} :: { [any]: any },
		{ Kit.list(true, 6, props.align) }
	)
	for i, currency in Parts.Order do
		local amount = reward[currency]
		if amount and amount > 0 then
			Kit.pill(Parts.Currency[currency].icon, "+" .. Format.number(amount), { height = props.height, order = i, parent = row })
		end
	end
	return row
end

function Parts.rarity(rarity: string, props: { [any]: any }): TextLabel
	local label = Kit.text(Locale.t("rarity" .. rarity), props.textSize or 14, {
		BackgroundTransparency = 0,
		BackgroundColor3 = Rarity.Color[rarity],
		TextColor3 = Theme.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(0, props.height or 22),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.order or 0,
		Parent = props.parent,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = label })
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), Parent = label })
	return label
end

-- White card that can be pressed.
function Parts.card(props: { [any]: any }): TextButton
	return Kit.new("TextButton", {
		Name = props.name or "Card",
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position or UDim2.new(),
		BackgroundColor3 = props.color or Theme.Card,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = props.order or 0,
		corner = props.corner or 14,
		Parent = props.parent,
	})
end

-- Outline that shows the selected card.
function Parts.outline(card: GuiObject): (boolean, Color3?) -> ()
	local stroke = Kit.new("UIStroke", { Thickness = 3, Color = Theme.Blue, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	return function(on: boolean, color: Color3?)
		stroke.Transparency = if on then 0 else 1
		stroke.Color = color or Theme.Blue
	end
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
