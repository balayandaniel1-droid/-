--!strict
-- Personal base: level, decorations, visitors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Base = require(Shared.Config.Base)
local Format = require(Shared.Format)
local Stats = require(Shared.Stats)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)

local CENTER = Enum.TextXAlignment.Center

local function site(parent: Frame): () -> ()
	local compact = Kit.compact
	local side = if compact then 190 else 270
	local slot = "1"
	local update: () -> ()

	-- Left: level of the base.
	local panel = Kit.card({ color = Theme.Blue, at = UDim2.fromScale(0.5, 0.26), studs = 14, Size = UDim2.new(0, side, 1, 0), Parent = parent }).frame
	local lower = if compact then 152 else 232
	Kit.icon("Home", { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -lower), Parent = panel })
	local level = Kit.text("", if compact then 21 else 30, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, if compact then -124 else -184),
		Size = UDim2.new(1, 0, 0, if compact then 25 else 36),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		Parent = panel,
	})
	local slots = Kit.text("", if compact then 13 else 19, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, if compact then -104 else -156),
		Size = UDim2.new(1, 0, 0, if compact then 18 else 26),
		TextXAlignment = CENTER,
		Parent = panel,
	})
	local upgrade = Kit.button({
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, if compact then -54 else -78),
		size = UDim2.new(1, -16, 0, if compact then 44 else 64),
		textSize = if compact then 20 else 28,
		color = Theme.Lime,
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
	-- One more place for a pet, next to the switch for visitors.
	local more = Kit.button({
		name = "BuyPlace",
		icon = "Paw",
		color = Theme.Gold,
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 8, 1, -8),
		size = UDim2.new(0.55, -11, 0, if compact then 38 else 58),
		textSize = if compact then 14 else 20,
		always = true,
		parent = panel,
		onClick = Parts.buyPlace,
	})
	local visitors = Kit.button({
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -8, 1, -8),
		size = UDim2.new(0.45, -11, 0, if compact then 38 else 58),
		textSize = if compact then 13 else 17,
		parent = panel,
		onClick = function()
			State.request("visitors", not State.data.base.visitors)
		end,
	})

	-- Right: places on the base and things to put on them.
	local x = side + (if compact then 10 else 16)
	local size = if compact then 48 else 74
	local first = if compact then 19 else 30
	Kit.title(Locale.t("pickSlot"), if compact then 15 else 22, { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 0, first), Parent = parent })
	local row = Kit.frame({ Name = "Places", Position = UDim2.fromOffset(x, first + 4), Size = UDim2.new(1, -x, 0, size), Parent = parent })
	local places = {}
	for i = 1, 8 do
		local key = tostring(i)
		local card = Kit.plate({
			class = "TextButton",
			color = Theme.Dark,
			studs = math.ceil(size / 14),
			columns = 7,
			Name = "Slot" .. i,
			Position = UDim2.new((i - 1) / 8, 2, 0, 0),
			Size = UDim2.new(1 / 8, -7, 1, 0),
			Parent = row,
		})
		local shown: string? = nil
		local picture: ViewportFrame? = nil
		card.frame.Activated:Connect(function()
			Sound.play("click")
			slot = key
			update()
		end)
		local plus = Kit.text("+", if compact then 32 else 46, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, Parent = card.frame })
		places[i] = function()
			local base = State.data.base
			local open = i <= Base.Levels[base.level].slots
			local id = base.slots[key]
			local model = if not open then "Lock" else nil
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
					picture = Kit.icon(model, { Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.05, 0.05), Parent = card.frame })
				end
			end
			plus.Visible = open and not model
			card.paint(if not open then Theme.Dark elseif model then Theme.Blue else Theme.Lime)
			card.mark(slot == key and open, Theme.Yellow)
		end
	end
	local top = first + size + (if compact then 10 else 16)
	local cell = Kit.cell(Kit.inside.X - x + 2, if compact then 110 else 148, 8, 1.1)
	local grid = Kit.scroll({ position = UDim2.fromOffset(x - 2, top), size = UDim2.new(1, -x + 2, 1, -top), grid = cell, gap = 8, parent = parent })
	local cards = {}
	for order, decor in Base.Decor do
		local card = Kit.card({
			color = Theme.Violet,
			at = UDim2.fromScale(0.5, 0.4),
			studs = math.ceil(cell.Y / 21),
			columns = math.ceil(cell.X / 21),
			Name = decor.id,
			LayoutOrder = order,
			Parent = grid,
		})
		local frame = card.frame
		local foot = if compact then 33 else 46
		Kit.icon(decor.model, { Size = UDim2.new(1, -4, 1, -foot - 14), Position = UDim2.fromOffset(2, 3), Parent = frame })
		Kit.text(Locale.pick(decor.name), if compact then 13 else 18, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -2, 1, -foot - 3),
			Size = UDim2.new(1, 4, 0, if compact then 17 else 24),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 2,
			Parent = frame,
		})
		local button = Kit.button({
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -5),
			size = UDim2.new(1, -11, 0, foot - 5),
			textSize = if compact then 15 else 21,
			always = true,
			parent = frame,
			onClick = function()
				local base = State.data.base
				if base.owned[decor.id] then
					if State.request("placeDecor", slot, if base.slots[slot] == decor.id then "" else decor.id) then
						Sound.play("equip")
					end
				elseif State.request("buyDecor", decor.id) then
					Sound.play("reward")
					Kit.pop(frame, 1.08)
				end
			end,
		})
		cards[order] = function()
			local base = State.data.base
			if base.owned[decor.id] then
				local here = base.slots[slot] == decor.id
				button:set({ text = Locale.t(if here then "remove" else "place"), icon = false, color = if here then Theme.Orange else Theme.Blue, enabled = true })
			elseif base.level < decor.level then
				button:set({ text = Locale.t("baseLevel", decor.level), icon = "Lock", enabled = false })
			else
				button:set({ text = Format.number(decor.price), icon = Parts.priceIcon(decor.currency), color = Theme.Lime, enabled = Parts.canPay(decor.currency, decor.price) })
			end
		end
	end
	update = function()
		local base = State.data.base
		local nextLevel = Base.Levels[base.level + 1]
		level.Text = Locale.t("baseLevel", base.level)
		-- Places for pets now and after the next level.
		slots.Text = Locale.t("baseStands", Stats.places(State.data))
			.. if nextLevel then ` → {Stats.places(State.data) + nextLevel.stands - Base.Levels[base.level].stands}` else ""
		more.frame.Visible = Parts.placeButton(more, "+1: ")
		if nextLevel then
			upgrade:set({ text = Format.number(nextLevel.price), icon = "Coin", enabled = State.data.coins >= nextLevel.price })
		else
			upgrade:set({ text = Locale.t("max"), icon = "Crown", enabled = false })
		end
		visitors:set({ text = Locale.t(if base.visitors then "guestsOn" else "guestsOff"), icon = "People", color = if base.visitors then Theme.Violet else Theme.Dark })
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
		if compact then 20 else 27,
		{ Position = UDim2.fromScale(0, 0.4), Size = UDim2.new(1, 0, 0, 30), TextXAlignment = CENTER, TextColor3 = Theme.Muted, Parent = parent }
	)
	local height = if compact then 52 else 74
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
				local row = Kit.plate({
					color = Theme.Blue,
					studs = 5,
					columns = 60,
					Name = base.Name,
					Size = UDim2.new(1, -4, 0, height),
					LayoutOrder = count,
					Parent = list,
				}).frame
				Kit.icon("Home", { Size = UDim2.fromOffset(height - 6, height - 6), Position = UDim2.fromOffset(6, 3), Parent = row })
				Kit.text(tostring(base:GetAttribute("OwnerName") or "?"), if compact then 20 else 28, {
					Position = UDim2.fromOffset(height + 8, 0),
					Size = UDim2.new(1, -height - 300, 1, 0),
					FontFace = Theme.FontHeavy,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = row,
				})
				local width = if compact then 128 else 180
				Kit.text(Locale.t("baseLevel", base:GetAttribute("Level") or 1), if compact then 16 else 22, {
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -width - 24, 0, 0),
					Size = UDim2.new(0, 120, 1, 0),
					TextXAlignment = Enum.TextXAlignment.Right,
					FontFace = Theme.FontNumber,
					TextColor3 = Theme.Yellow,
					Parent = row,
				})
				Kit.button({
					text = Locale.t(if open then "visit" else "closed"),
					enabled = open,
					color = Theme.Lime,
					anchor = Vector2.new(1, 0.5),
					position = UDim2.new(1, -8, 0.5, 0),
					size = UDim2.fromOffset(width, height - 14),
					textSize = if compact then 18 else 26,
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

Kit.window("Base", "winBase", Theme.Blue, {
	{ id = "Base", title = "tabBase", icon = "Home", build = site },
	{ id = "Guests", title = "tabGuests", head = "tabGuests", icon = "People", build = guests },
})
return true
