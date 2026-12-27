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
		{ id = "Distance", text = "boardHeight", icon = "SpaceRing" },
		{ id = "Launches", text = "boardLaunches", icon = "Rocket" },
		{ id = "Coins", text = "boardCoins", icon = "Coin" },
		{ id = "Rebirths", text = "boardRebirths", icon = "Rebirth" },
		{ id = "Income", text = "boardIncome", icon = "StoneGolem" },
	},
}

function Leaderboard.value(board: string, value: number): string
	return if board == "Distance" then Format.distance(value) elseif board == "Income" then Locale.t("perSecond", Format.number(value)) else Format.number(value)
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
		table.insert(chips, { id = board.id, text = Locale.t(board.text), color = Theme.Orange })
	end
	local top = if compact then 31 else 40
	local _, pick = Kit.chips(chips, { size = UDim2.new(1, 0, 0, top), parent = parent }, function(id)
		current = id
		update()
	end)
	pick(current)
	local list = Kit.scroll({ position = UDim2.fromOffset(0, top + 3), size = UDim2.new(1, 0, 1, -top - 3), gap = 6, parent = parent })
	local height = if compact then 36 else 50
	update = function()
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for place, entry in Leaderboard.tables[current] or {} do
			local mine = entry.user == Players.LocalPlayer.UserId
			local color = if mine then Theme.Lime elseif place <= 3 then Leaderboard.medal(place) else Theme.Dark
			local row = Kit.plate({ color = color, studs = 3, columns = 60, Name = "Row" .. place, Size = UDim2.new(1, -4, 0, height), LayoutOrder = place, Parent = list }).frame
			local size = if compact then 18 else 25
			Kit.text(
				tostring(place),
				size * 1.15,
				{ Size = UDim2.new(0, height * 1.3, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Theme.FontNumber, Parent = row }
			)
			Kit.text(
				entry.name,
				size,
				{ Position = UDim2.fromOffset(height * 1.35, 0), Size = UDim2.new(1, -height - 200, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row }
			)
			Kit.text(Leaderboard.value(current, entry.value), size, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 0),
				Size = UDim2.new(0, 170, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				FontFace = Theme.FontNumber,
				TextColor3 = Theme.Yellow,
				Parent = row,
			})
		end
	end
	return update
end

Kit.window("Leaderboard", "winLeaderboard", Theme.Orange, { { id = "Leaderboard", title = "winLeaderboard", icon = "Trophy", build = build } }, 800, 580)
return Leaderboard
