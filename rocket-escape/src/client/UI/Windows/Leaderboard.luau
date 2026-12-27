--!strict
-- Five leaderboards; the same data is shown on the boards of the spaceport.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Players = game:GetService("Players")
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local Locale = require(Client.Core.Locale)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

local Leaderboard = {
	tables = {} :: { [string]: { { user: number, name: string, value: number } } },
	list = {
		{ id = "Distance", text = "boardDistance", icon = "SpaceRing" },
		{ id = "Launches", text = "boardLaunches", icon = "StarterRocket" },
		{ id = "Coins", text = "boardCoins", icon = "Coin" },
		{ id = "Rebirths", text = "boardRebirths", icon = "IconRebirth" },
		{ id = "RareRockets", text = "boardRareRockets", icon = "SolarFlare" },
	},
}

function Leaderboard.value(board: string, value: number): string
	return if board == "Distance" then Format.distance(value) else Format.number(value)
end

local MEDAL = { Color3.fromHex("FFC53D"), Color3.fromHex("B4C0D9"), Color3.fromHex("DB8C4F") }
function Leaderboard.medal(place: number): Color3
	return MEDAL[place] or Theme.Muted
end

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local current = "Distance"
	local update: () -> ()
	local chips: { Kit.Chip } = {}
	for _, board in Leaderboard.list do
		table.insert(chips, { id = board.id, text = Locale.t(board.text), color = Theme.Blue })
	end
	local _, pick = Kit.chips(chips, { parent = parent }, function(id)
		current = id
		update()
	end)
	pick(current)
	local list = Kit.scroll({ position = UDim2.fromOffset(0, 42), size = UDim2.new(1, 0, 1, -42), gap = 6, parent = parent })
	update = function()
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for place, entry in Leaderboard.tables[current] or {} do
			local mine = entry.user == Players.LocalPlayer.UserId
			local row = Kit.frame({
				Name = "Row" .. place,
				Size = UDim2.new(1, -4, 0, if compact then 36 else 46),
				BackgroundColor3 = if mine then Kit.tint(Theme.Gold, 0.5) else Theme.Card,
				corner = 11,
				LayoutOrder = place,
				Parent = list,
			})
			Kit.text(tostring(place), if compact then 15 else 18, {
				Position = UDim2.new(0, 8, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.fromOffset(if compact then 28 else 34, if compact then 26 else 32),
				BackgroundTransparency = 0,
				BackgroundColor3 = Leaderboard.medal(place),
				TextColor3 = Theme.White,
				TextXAlignment = Enum.TextXAlignment.Center,
				corner = 8,
				Parent = row,
			})
			Kit.text(
				entry.name,
				if compact then 15 else 18,
				{ Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -220, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row }
			)
			Kit.text(Leaderboard.value(current, entry.value), if compact then 15 else 18, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 0),
				Size = UDim2.new(0, 160, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = Theme.Blue,
				Parent = row,
			})
		end
	end
	return update
end

Kit.window("Leaderboard", "winLeaderboard", "IconTrophy", Theme.Coin, { { id = "Leaderboard", title = "winLeaderboard", build = build } }, 760, 560)
return Leaderboard
