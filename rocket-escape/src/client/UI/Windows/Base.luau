--!strict
-- Personal base: level, decorations, visitors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Base = require(Shared.Config.Base)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)

local function site(parent: Frame): () -> ()
	local compact = Kit.compact
	local side = if compact then 216 else 270
	local slot = "1"
	local update: () -> ()

	local panel = Kit.frame({ Size = UDim2.new(0, side, 1, 0), BackgroundColor3 = Theme.Card, corner = 16, Parent = parent })
	local size = if compact then 70 else 130
	Kit.icon("Hangar", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(size * 1.4, size), Parent = panel })
	local level = Kit.text(
		"",
		if compact then 17 else 22,
		{ Position = UDim2.fromOffset(12, size + 4), Size = UDim2.new(1, -24, 0, 28), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Theme.FontHeavy, Parent = panel }
	)
	local slots = Kit.text("", if compact then 12 else 15, {
		Position = UDim2.fromOffset(12, size + (if compact then 28 else 34)),
		Size = UDim2.new(1, -24, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Theme.Muted,
		Parent = panel,
	})
	local upgrade = Kit.button({
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 10, 1, if compact then -54 else -66),
		size = UDim2.new(1, -20, 0, if compact then 42 else 50),
		textSize = if compact then 15 else 18,
		color = Theme.Green,
		icon = "Coin",
		always = true,
		parent = panel,
		onClick = function()
			if State.request("upgradeBase") then
				Sound.play("rebirth")
				Kit.pop(panel, 1.04)
			end
		end,
	})
	local visitors = Kit.button({
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 10, 1, -8),
		size = UDim2.new(1, -20, 0, if compact then 40 else 48),
		textSize = if compact then 13 else 16,
		parent = panel,
		onClick = function()
			State.request("visitors", not State.data.base.visitors)
		end,
	})

	local x = side + 12
	Kit.text(Locale.t("pickSlot"), 14, { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 0, 18), TextColor3 = Theme.Muted, Parent = parent })
	local row = Kit.frame({ Position = UDim2.fromOffset(x, 20), Size = UDim2.new(1, -x, 0, if compact then 50 else 68), Parent = parent }, { Kit.list(true, 6) })
	local places = {}
	for i = 1, 8 do
		local key = tostring(i)
		local card = Parts.card({ name = "Slot" .. i, size = UDim2.new(1 / 8, -6, 1, -6), corner = 10, order = i, parent = row })
		card.FontFace, card.TextSize, card.TextColor3 = Theme.FontHeavy, 24, Theme.Grey
		local mark = Parts.outline(card)
		local shown: string? = nil
		local picture: ViewportFrame? = nil
		card.Activated:Connect(function()
			Sound.play("click")
			slot = key
			update()
		end)
		places[i] = function()
			local base = State.data.base
			local open = i <= Base.Levels[base.level].slots
			local id = base.slots[key]
			local model = if not open then "IconLock" else nil
			for _, decor in Base.Decor do
				if decor.id == id then
					model = decor.model
				end
			end
			if model ~= shown then
				shown = model
				if picture then
					picture:Destroy()
					picture = nil
				end
				if model then
					picture = Kit.icon(model, { Size = UDim2.fromScale(0.84, 0.84), Position = UDim2.fromScale(0.08, 0.08), Parent = card })
				end
			end
			card.Text = if open and not model then "+" else ""
			card.BackgroundColor3 = if open then Theme.Card else Theme.Line
			mark(slot == key and open)
		end
	end
	local top = if compact then 76 else 96
	local grid = Kit.scroll({
		position = UDim2.fromOffset(x, top),
		size = UDim2.new(1, -x, 1, -top),
		grid = if compact then Vector2.new(122, 112) else Vector2.new(146, 150),
		gap = 9,
		parent = parent,
	})
	local cards = {}
	for order, decor in Base.Decor do
		local card = Kit.frame({ Name = decor.id, BackgroundColor3 = Theme.Card, corner = 14, LayoutOrder = order, Parent = grid })
		Kit.icon(decor.model, { Size = UDim2.new(1, -8, 1, if compact then -58 else -74), Position = UDim2.fromOffset(4, 3), Parent = card })
		Kit.text(Locale.pick(decor.name), if compact then 12 else 14, {
			Position = UDim2.new(0, 4, 1, if compact then -55 else -70),
			Size = UDim2.new(1, -8, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = card,
		})
		local button = Kit.button({
			anchor = Vector2.new(0, 1),
			position = UDim2.new(0, 7, 1, -5),
			size = UDim2.new(1, -14, 0, if compact then 32 else 42),
			textSize = if compact then 13 else 15,
			always = true,
			parent = card,
			onClick = function()
				local base = State.data.base
				if base.owned[decor.id] then
					if State.request("placeDecor", slot, if base.slots[slot] == decor.id then "" else decor.id) then
						Sound.play("buy")
					end
				elseif State.request("buyDecor", decor.id) then
					Sound.play("reward")
					Kit.pop(card, 1.08)
				end
			end,
		})
		cards[order] = function()
			local base = State.data.base
			if base.owned[decor.id] then
				local here = base.slots[slot] == decor.id
				button:set({ text = Locale.t(if here then "remove" else "place"), icon = false, color = if here then Theme.Muted else Theme.Blue, enabled = true })
			elseif base.level < decor.level then
				button:set({ text = Locale.t("baseLevel", decor.level), icon = "IconLock", enabled = false })
			else
				button:set({ text = Format.number(decor.price), icon = Parts.priceIcon(decor.currency), color = Theme.Green, enabled = Parts.canPay(decor.currency, decor.price) })
			end
		end
	end
	update = function()
		local base = State.data.base
		local nextLevel = Base.Levels[base.level + 1]
		level.Text = Locale.t("baseLevel", base.level)
		slots.Text = Locale.t("baseSlots", Base.Levels[base.level].slots)
		if nextLevel then
			upgrade:set({ text = Format.number(nextLevel.price), icon = "Coin", enabled = State.data.coins >= nextLevel.price })
		else
			upgrade:set({ text = Locale.t("max"), icon = false, enabled = false })
		end
		visitors:set({ text = Locale.t(if base.visitors then "visitorsOn" else "visitorsOff"), color = if base.visitors then Theme.Blue else Theme.Muted })
		for _, refresh in places do
			refresh()
		end
		for _, refresh in cards do
			refresh()
		end
	end
	return update
end

local function guests(parent: Frame): () -> ()
	local compact = Kit.compact
	local list = Kit.scroll({ gap = 8, parent = parent })
	local empty = Kit.text(
		Locale.t("nobody"),
		18,
		{ Position = UDim2.fromOffset(0, 90), Size = UDim2.new(1, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Theme.Muted, Parent = parent }
	)
	return function()
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		local map = Workspace:FindFirstChild("Map")
		local bases = map and map:FindFirstChild("PersonalBases")
		local count = 0
		for _, base in if bases then bases:GetChildren() else {} do
			local owner = base:GetAttribute("Owner")
			if type(owner) == "number" and owner ~= Players.LocalPlayer.UserId then
				count += 1
				local open = base:GetAttribute("Visitors") ~= false
				local row = Kit.frame({
					Name = base.Name,
					Size = UDim2.new(1, -4, 0, if compact then 48 else 60),
					BackgroundColor3 = Theme.Card,
					corner = 14,
					LayoutOrder = count,
					Parent = list,
				})
				Kit.icon("Hangar", { Size = UDim2.fromOffset(56, 44), Position = UDim2.new(0, 8, 0.5, -22), Parent = row })
				Kit.text(
					tostring(base:GetAttribute("OwnerName") or "?"),
					18,
					{ Position = UDim2.fromOffset(74, 0), Size = UDim2.new(1, -330, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row }
				)
				Kit.text(Locale.t("baseLevel", base:GetAttribute("Level") or 1), 15, {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -170, 0, 0),
					Size = UDim2.new(0, 120, 1, 0),
					TextXAlignment = Enum.TextXAlignment.Right,
					TextColor3 = Theme.Muted,
					Parent = row,
				})
				Kit.button({
					text = Locale.t(if open then "visit" else "closed"),
					enabled = open,
					anchor = Vector2.new(1, 0.5),
					position = UDim2.new(1, -8, 0.5, 0),
					size = UDim2.fromOffset(150, 40),
					textSize = 16,
					parent = row,
					onClick = function()
						if State.request("visit", owner) then
							Sound.play("world")
							Kit.close()
						end
					end,
				})
			end
		end
		empty.Visible = count == 0
	end
end

Kit.window("Base", "winBase", "IconHome", Theme.Blue, {
	{ id = "Base", title = "tabBase", build = site },
	{ id = "Guests", title = "tabGuests", build = guests },
})
return true
