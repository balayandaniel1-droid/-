--!strict
-- Pets of the player: the bag and the yard of the base, eggs with their chances, the altar, the collection.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Enchants = require(Shared.Config.Enchants)
local GameConfig = require(Shared.Config.GameConfig)
local Pets = require(Shared.Config.Pets)
local Rarity = require(Shared.Config.Rarity)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Stats = require(Shared.Stats)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Overlay = require(Client.UI.Overlay)
local Altar = require(Client.UI.Altar)
local Toast = require(Client.UI.Toast)

local CENTER = Enum.TextXAlignment.Center
local RARE = 4 -- pets from this rank on are not sold without a question

local function count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

---------------------------------------------------------------- the bag
local BATCH = 12 -- cards made at once: sixty of them would stop the picture for a moment

local function inventory(parent: Frame): () -> ()
	local compact = Kit.compact
	local side = if compact then 214 else 290
	local row = if compact then 34 else 48
	local info = Kit.text("", if compact then 15 else 22, { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0, 260, 0, row), FontFace = Theme.FontHeavy, Parent = parent })
	local room = Kit.inside.X - side - 14 - (if compact then 268 else 388) - 10
	local tools = Kit.frame(
		{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -side - 14, 0, 2), Size = UDim2.fromOffset(if compact then 268 else 388, row - 4), Parent = parent },
		{ Kit.list(true, 8, "Right") }
	)
	local function tool(order: number, text: string, icon: string, color: Color3, width: number, onClick: () -> ()): Kit.Button
		return Kit.button({
			name = text,
			text = Locale.t(text),
			icon = icon,
			color = color,
			size = UDim2.fromOffset(width, row - 4),
			textSize = if compact then 15 else 21,
			order = order,
			parent = tools,
			onClick = onClick,
		})
	end
	tool(1, "placeBest", "Crown", Theme.Lime, if compact then 108 else 160, function()
		if State.request("placeBest") then
			Sound.play("equip")
		end
	end)
	tool(2, "sellSpare", "Coin", Theme.Gold, if compact then 152 else 220, function()
		local ok, result = State.request("sellSpare")
		if ok then
			Sound.play("coin")
			Toast.show(Locale.t("soldSpare", result.count, Format.number(result.coins)), Theme.Coin, "Coin")
		end
	end)
	local cell = Kit.cell(Kit.inside.X - side - 10, if compact then 100 else 134, 9, 1.12)
	local grid = Kit.scroll({
		position = UDim2.fromOffset(0, row + 5),
		size = UDim2.new(1, -side - 10, 1, -row - 5),
		grid = cell,
		gap = 9,
		parent = parent,
	})
	local empty = Kit.text(Locale.t("noPets"), if compact then 20 else 27, {
		Position = UDim2.fromOffset(20, 110),
		Size = UDim2.new(1, -40, 0, 60),
		TextWrapped = true,
		TextXAlignment = CENTER,
		TextColor3 = Theme.Muted,
		Parent = parent,
	})

	local height = if compact then 38 else 54
	local panel, show, name, rarity, picture =
		Parts.detail(parent, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, side, 1, 0) }, height * 2 + (if compact then 74 else 100))
	local magic = Kit.text("", if compact then 16 else 22, {
		Position = UDim2.fromOffset(9, if compact then 22 else 30),
		Size = UDim2.new(1, -18, 0, if compact then 20 else 28),
		FontFace = Theme.FontHeavy,
		ZIndex = 3,
		Parent = picture,
	})
	local earning = Kit.frame({
		Name = "Income",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -height * 2 - 20),
		Size = UDim2.new(1, 0, 0, if compact then 32 else 44),
		Parent = panel,
	}, { Kit.list(true, 0, "Center") })
	local _, income = Kit.amount("Coin", "", { height = if compact then 32 else 44, color = Theme.Coin, parent = earning })
	local selected: string? = nil
	local update: () -> ()
	local wand = if compact then 40 else 56
	local enchanting = Kit.button({
		name = "Enchant",
		icon = "Magic",
		color = Theme.Violet,
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -4, 0, 4),
		size = UDim2.fromOffset(wand, wand),
		iconSize = wand - 10,
		parent = picture,
		onClick = function()
			local uid = selected
			if uid then
				Altar.choose(uid)
				Kit.open("Pets", "Enchant")
			end
		end,
	}).frame
	enchanting.ZIndex = 4
	local place = Kit.button({
		name = "Place",
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 8, 1, -height - 14),
		size = UDim2.new(1, -16, 0, height),
		width = side - 16,
		textSize = if compact then 18 else 25,
		parent = panel,
		onClick = function()
			local uid = selected
			if not uid then
				return
			end
			if not Income.inYard(State.data, uid) then
				if State.request("placePet", uid, true) then
					Sound.play("equip")
				end
			elseif State.request("putAway", uid) then
				Sound.play("equip", 0.85)
			end
		end,
	})
	local walk = Kit.button({
		name = "Walk",
		icon = "Paw",
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 8, 1, -8),
		size = UDim2.new(0.5, -11, 0, height),
		width = side / 2 - 11,
		textSize = if compact then 15 else 21,
		parent = panel,
		onClick = function()
			local uid = selected
			if uid and State.request("companion", if State.data.companion == uid then "" else uid) then
				Sound.play("equip")
			end
		end,
	})
	local sell = Kit.button({
		name = "Sell",
		icon = "Coin",
		color = Theme.Gold,
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -8, 1, -8),
		size = UDim2.new(0.5, -11, 0, height),
		width = side / 2 - 11,
		textSize = if compact then 16 else 22,
		parent = panel,
		onClick = function()
			local uid = selected
			local pet = uid and Pets.ById[State.data.pets[uid] or ""]
			if
				uid
				and pet
				and ((pet.rank < RARE and Enchants.factor(State.data.enchants[uid]) < Enchants.STRONG) or Overlay.confirm(
					Locale.t("sellAsk", Locale.pick(pet.name)),
					Locale.t("sellWarn"),
					Locale.t("sell"),
					Theme.Red
				))
				and State.request("sellPet", uid)
			then
				Sound.play("coin")
			end
		end,
	})

	type Card = {
		frame: TextButton,
		income: TextLabel,
		picture: { ViewportFrame },
		enchant: string?,
		badge: ViewportFrame?,
		badgeName: string,
		mark: (boolean, Color3?) -> (),
	}
	local cards: { [string]: Card } = {}
	local function add(uid: string, pet: Pets.Pet)
		local card = Kit.card({
			class = "TextButton",
			color = Rarity.Color[pet.rarity],
			at = UDim2.fromScale(0.5, 0.42),
			studs = math.ceil(cell.Y / 21),
			columns = math.ceil(cell.X / 21),
			Name = uid,
			Parent = grid,
		})
		local frame = card.frame
		local line = if compact then 17 else 23
		local function text(value: string, size: number, y: number, color: Color3, font: Font): TextLabel
			return Kit.text(value, size, {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, -4, 1, y),
				Size = UDim2.new(1, 8, 0, line),
				TextXAlignment = CENTER,
				FontFace = font,
				TextColor3 = color,
				ZIndex = 2,
				Parent = frame,
			})
		end
		local title = Locale.pick(pet.name)
		text(title, Kit.fit(title, if compact then 13 else 17, cell.X), -line, Theme.White, Theme.FontHeavy)
		cards[uid] = {
			frame = frame,
			income = text("", if compact then 14 else 19, -2, Theme.Coin, Theme.FontNumber),
			picture = {},
			enchant = "?", -- not drawn yet
			badge = nil,
			badgeName = "",
			mark = card.mark,
		}
		frame.Activated:Connect(function()
			Sound.play("click")
			selected = uid
			update()
		end)
	end
	-- The picture shows the enchantment, its sign stands in the right corner.
	local function draw(card: Card, pet: Pets.Pet, enchant: string?)
		if card.enchant ~= enchant then
			card.enchant = enchant
			for _, item in card.picture do
				item:Destroy()
			end
			local line = if compact then 17 else 23
			card.picture = {
				Kit.icon(pet.model, { Size = UDim2.new(1, -4, 1, -line * 2 + 8), Position = UDim2.fromOffset(2, 1), Parent = card.frame }, { enchant = enchant }),
			}
			local info = Enchants.ById[enchant or ""]
			if info then
				local size = if compact then 27 else 36
				table.insert(
					card.picture,
					Kit.icon(
						info.icon,
						{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = card.frame }
					)
				)
			end
		end
	end
	local function badge(card: Card, icon: string)
		if card.badgeName ~= icon then
			card.badgeName = icon
			if card.badge then
				card.badge:Destroy()
				card.badge = nil
			end
			if icon ~= "" then
				local size = if compact then 27 else 36
				card.badge = Kit.icon(icon, { Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(2, 2), ZIndex = 3, Parent = card.frame })
			end
		end
	end

	-- After the pets of the yard: one more place for coins.
	local more =
		Kit.card({ color = Theme.Lime, at = UDim2.fromScale(0.5, 0.4), studs = math.ceil(cell.Y / 21), columns = math.ceil(cell.X / 21), Name = "MorePlace", Parent = grid })
	Kit.text("+1", if compact then 40 else 56, {
		Size = UDim2.new(1, 0, 0.5, 0),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		Parent = more.frame,
	})
	local place1 = Locale.t("place1")
	Kit.text(place1, Kit.fit(place1, if compact then 14 else 19, cell.X), {
		Position = UDim2.fromScale(0, 0.46),
		Size = UDim2.new(1, 0, 0.18, 0),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		Parent = more.frame,
	})
	local moreButton = Kit.button({
		name = "BuyPlace",
		icon = "Coin",
		color = Theme.Gold,
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -5),
		size = UDim2.new(1, -10, 0, if compact then 30 else 42),
		width = cell.X - 10,
		textSize = if compact then 15 else 21,
		always = true,
		parent = more.frame,
		onClick = Parts.buyPlace,
	})

	local waiting = false
	update = function()
		local data = State.data
		local list = {}
		for uid, id in data.pets do
			local pet = Pets.ById[id]
			if pet then
				table.insert(list, { uid = uid, pet = pet, on = Income.inYard(data, uid), income = Stats.petIncome(data, uid) })
			end
		end
		table.sort(list, function(a: any, b: any): boolean
			if a.on ~= b.on then
				return a.on
			elseif a.income ~= b.income then
				return a.income > b.income
			end
			return (tonumber(a.uid) or 0) < (tonumber(b.uid) or 0)
		end)
		for uid, card in table.clone(cards) do
			if not data.pets[uid] then
				card.frame:Destroy()
				cards[uid] = nil
			end
		end
		if not selected or not data.pets[selected] then
			selected = if list[1] then list[1].uid else nil
		end
		local made = 0
		for i, entry in list do
			if not cards[entry.uid] and made < BATCH then
				made += 1
				add(entry.uid, entry.pet)
			end
			local card = cards[entry.uid]
			if card then
				card.frame.LayoutOrder = i * 2
				card.income.Text = Locale.t("perSecond", Format.number(entry.income))
				draw(card, entry.pet, data.enchants[entry.uid])
				badge(card, if entry.on then "Home" elseif data.companion == entry.uid then "Paw" else "")
				card.mark(entry.uid == selected)
			elseif not waiting then
				waiting = true
				task.delay(0.05, function()
					waiting = false
					if grid.Parent and State.data then
						update()
					end
				end)
			end
		end
		empty.Visible = #list == 0
		info.Text = Locale.t("petPlaces", #data.yard, Stats.places(data), #list, GameConfig.MAX_PETS)
		more.frame.LayoutOrder = #data.yard * 2 + 1
		more.frame.Visible = Parts.placeButton(moreButton)
		local size = Kit.fit(info.Text, if compact then 15 else 22, room)
		if size < 13 then
			-- A narrow phone: two short lines.
			info.Text = string.gsub(info.Text, "   ", "\n")
			size = 13
		end
		info.TextSize = size

		local pet = selected and Pets.ById[data.pets[selected]]
		panel.Visible = pet ~= nil
		if pet and selected then
			local enchant = Enchants.ById[data.enchants[selected] or ""]
			show(pet.model, Rarity.Color[pet.rarity], false, enchant and enchant.id)
			magic.Text = if enchant then Parts.enchant(enchant) else ""
			magic.TextColor3 = if enchant then Parts.enchantColor(enchant) else Theme.White
			rarity.Text = Locale.t("rarity" .. pet.rarity)
			rarity.TextColor3 = Parts.rarityColor(pet.rarity)
			name.Text = Locale.pick(pet.name)
			income.Text = Locale.t("perSecond", Format.number(Stats.petIncome(data, selected)))
			local on = Income.inYard(data, selected)
			if on then
				place:set({ text = Locale.t("putAway"), icon = "Bag", color = Theme.Orange })
			else
				place:set({ text = Locale.t("putOnBase"), icon = "Home", color = Theme.Lime })
			end
			walk:set({
				text = Locale.t(if data.companion == selected then "walkStop" else "walk"),
				color = if data.companion == selected then Theme.Orange else Theme.Blue,
				enabled = not on,
			})
			sell:set({ text = Format.number(Stats.sellPrice(data, selected)), enabled = not on })
			sell.frame.Visible = not pet.guardian
			enchanting.Visible = not pet.guardian
			walk.frame.Size = UDim2.new(if pet.guardian then 1 else 0.5, if pet.guardian then -16 else -11, 0, height)
			if pet.guardian then
				magic.Text = Locale.t("guardianShort")
				magic.TextColor3 = Parts.rarityColor(pet.rarity)
			end
		end
	end
	return update
end

---------------------------------------------------------------- eggs
local function eggs(parent: Frame): () -> ()
	local compact = Kit.compact
	local side = if compact then 262 else 370
	local gap = if compact then 8 else 12
	-- Five eggs in a row: one row is one world.
	local width = Kit.inside.X - side - 10
	local x = (width - 14 - gap * (Eggs.LEVELS - 1)) // Eggs.LEVELS
	local cell = Vector2.new(x, math.floor(x * 1.1))
	local grid = Kit.scroll({ size = UDim2.new(1, -side - 10, 1, 0), grid = cell, gap = gap, parent = parent })
	local panel = Kit.well({ Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, side, 1, 0), Parent = parent })
	local top = if compact then 66 else 100
	local picture = Kit.frame({ Name = "Picture", Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(top, top), Parent = panel })
	local name = Kit.text("", if compact then 18 else 26, {
		Position = UDim2.fromOffset(top + 6, if compact then 1 else 4),
		Size = UDim2.new(1, -top - 10, 0, if compact then 24 else 34),
		FontFace = Theme.FontHeavy,
		Parent = panel,
	})
	local place = Kit.text("", if compact then 15 else 21, {
		Position = UDim2.fromOffset(top + 6, if compact then 25 else 39),
		Size = UDim2.new(1, -top - 10, 0, if compact then 20 else 28),
		TextColor3 = Theme.Yellow,
		Parent = panel,
	})
	Kit.text(Locale.t("enchantEggs"), if compact then 14 else 19, {
		Position = UDim2.fromOffset(top + 6, if compact then 45 else 68),
		Size = UDim2.new(1, -top - 10, 0, if compact then 18 else 26),
		TextColor3 = Kit.tint(Theme.Violet, 0.45),
		Parent = panel,
	})
	local foot = if compact then 42 else 62
	local list = Kit.frame({ Name = "Chances", Position = UDim2.fromOffset(6, top + 4), Size = UDim2.new(1, -12, 1, -top - foot - 16), Parent = panel })
	local rows: { { frame: Frame, icon: ViewportFrame?, key: string, name: TextLabel, chance: TextLabel } } = {}
	for i = 1, 6 do
		local frame = Kit.frame({
			Name = "Row" .. i,
			Position = UDim2.fromScale(0, (i - 1) / 6),
			Size = UDim2.new(1, 0, 1 / 6, -3),
			BackgroundColor3 = Theme.Dark,
			corner = 5,
			Parent = list,
		})
		rows[i] = {
			frame = frame,
			icon = nil,
			key = "",
			name = Kit.text("", if compact then 15 else 21, {
				Position = UDim2.fromOffset(if compact then 34 else 52, 0),
				Size = UDim2.new(1, if compact then -92 else -136, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd,
				FontFace = Theme.FontHeavy,
				Parent = frame,
			}),
			chance = Kit.text("", if compact then 16 else 22, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -7, 0, 0),
				Size = UDim2.new(0, 70, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				FontFace = Theme.FontNumber,
				TextColor3 = Theme.Yellow,
				Parent = frame,
			}),
		}
	end
	local selected: Eggs.Egg? = nil
	local button = Kit.button({
		name = "Open",
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -7),
		size = UDim2.new(1, -14, 0, foot),
		width = side - 14,
		textSize = if compact then 20 else 28,
		parent = panel,
		onClick = function()
			local egg = selected
			if egg then
				Kit.close()
				Overlay.hatch(egg.id)
			end
		end,
	})

	local update: () -> ()
	local cards = {}
	for index, egg in Eggs.List do
		local card = Kit.card({
			class = "TextButton",
			color = Parts.worldColor(egg.world),
			at = UDim2.fromScale(0.5, 0.42),
			studs = math.ceil(cell.Y / 21),
			columns = math.ceil(cell.X / 21),
			Name = egg.id,
			LayoutOrder = index,
			Parent = grid,
		})
		local frame = card.frame
		local badge = Kit.badge(frame)
		Kit.text(Format.distance(egg.from), if compact then 13 else 18, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -4, 1, -2),
			Size = UDim2.new(1, 8, 0, if compact then 16 else 22),
			TextXAlignment = CENTER,
			FontFace = Theme.FontNumber,
			ZIndex = 2,
			Parent = frame,
		})
		frame.Activated:Connect(function()
			Sound.play("click")
			selected = egg
			update()
		end)
		local icon: ViewportFrame? = nil
		local known: boolean? = nil
		cards[index] = function()
			local data = State.data
			local reached = data.stats.launches > 0 and data.stats.bestDistance >= egg.from
			if reached ~= known then
				known = reached
				if icon then
					icon:Destroy()
				end
				icon = Kit.icon(
					egg.model,
					{ Size = UDim2.new(1, -4, 1, if compact then -15 else -20), Position = UDim2.fromOffset(2, 1), Parent = frame },
					{ silhouette = not reached }
				)
			end
			badge(data.eggs[egg.id] or 0)
			card.mark(selected == egg)
		end
	end

	local shown = ""
	update = function()
		local data = State.data
		local best = Parts.bestEgg(data)
		if not selected then
			-- What can be opened now, otherwise what to fly for.
			selected = if best then Eggs.ById[best] else Eggs.List[if data.stats.launches > 0 then Eggs.at(data.stats.bestDistance).index + 1 else 1] or Eggs.List[#Eggs.List]
		end
		for _, card in cards do
			card()
		end
		local egg = selected :: Eggs.Egg
		local reached = data.stats.launches > 0 and data.stats.bestDistance >= egg.from
		if shown ~= `{egg.id} {reached}` then
			shown = `{egg.id} {reached}`
			picture:ClearAllChildren()
			Kit.icon(egg.model, { Size = UDim2.fromScale(1, 1), Parent = picture }, { silhouette = not reached })
			local title = Locale.pick(egg.name)
			name.Text = title
			name.TextSize = Kit.fit(title, if compact then 18 else 26, side - top - 14)
			place.Text = Locale.t("eggFrom", Format.distance(egg.from))
		end
		for i, entry in Eggs.chances(egg, Stats.luck(data)) do
			local line, pet = rows[i], entry.pet
			local found = data.found[pet.id] == true
			local key = `{pet.id} {found}`
			if key ~= line.key then
				line.key = key
				if line.icon then
					line.icon:Destroy()
				end
				local size = if compact then 28 else 42
				line.icon = Kit.icon(pet.model, {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 3, 0.5, 0),
					Size = UDim2.fromOffset(size, size),
					Parent = line.frame,
				}, { silhouette = not found })
				line.name.Text = if found then Locale.pick(pet.name) else Locale.t("rarity" .. pet.rarity)
				line.name.TextColor3 = Parts.rarityColor(pet.rarity)
			end
			line.chance.Text = Parts.percent(entry.chance)
		end
		local owned = data.eggs[egg.id] or 0
		if owned > 0 then
			button:set({ text = if owned > 1 then Locale.t("openEggs", owned) else Locale.t("openEgg"), icon = "Egg", color = Theme.Lime, enabled = true })
		else
			button:set({ text = Locale.t("flyTo", Format.distance(egg.from)), icon = "Rocket", enabled = false })
		end
	end
	return update
end

---------------------------------------------------------------- collection
local function collection(parent: Frame): () -> ()
	local compact = Kit.compact
	local top = if compact then 28 else 40
	local _, set = Kit.bar({ position = UDim2.fromOffset(4, 1), size = UDim2.new(1, -8, 0, top - 6), color = Theme.Pink, textSize = if compact then 16 else 22, parent = parent })
	-- Six pets in a row: one row is one world.
	local gap = if compact then 8 else 12
	local x = (Kit.inside.X - 14 - gap * 5) // 6
	local cell = Vector2.new(x, math.floor(x * 1.02))
	local grid = Kit.scroll({ position = UDim2.fromOffset(0, top), size = UDim2.new(1, 0, 1, -top), grid = cell, gap = gap, parent = parent })
	local cards = {}
	for index, pet in Pets.List do
		local card = Kit.card({
			color = Rarity.Color[pet.rarity],
			at = UDim2.fromScale(0.5, 0.42),
			studs = math.ceil(cell.Y / 21),
			columns = math.ceil(cell.X / 21),
			Name = pet.id,
			LayoutOrder = index,
			Parent = grid,
		})
		local label = Kit.text("", if compact then 14 else 19, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -4, 1, -3),
			Size = UDim2.new(1, 8, 0, if compact then 18 else 25),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 2,
			Parent = card.frame,
		})
		local icon: ViewportFrame? = nil
		local known: boolean? = nil
		cards[index] = function()
			local found = State.data.found[pet.id] == true
			if found ~= known then
				known = found
				if icon then
					icon:Destroy()
				end
				icon = Kit.icon(
					pet.model,
					{ Size = UDim2.new(1, -4, 1, if compact then -14 else -20), Position = UDim2.fromOffset(2, 1), Parent = card.frame },
					{ silhouette = not found }
				)
				card.paint(if found then Rarity.Color[pet.rarity] else Rarity.Color[pet.rarity]:Lerp(Theme.Dark, 0.72))
				local title = if found then Locale.pick(pet.name) else "???"
				label.Text = title
				label.TextSize = Kit.fit(title, if compact then 14 else 19, cell.X)
			end
		end
	end
	return function()
		for _, card in cards do
			card()
		end
		local found = count(State.data.found)
		set(found / #Pets.List, Locale.t("foundBonus", found, #Pets.List, math.floor(found * Pets.FOUND_BONUS * 100 + 0.5)))
	end
end

Kit.window("Pets", "winPets", Theme.Pink, {
	{ id = "Pets", title = "tabPets", icon = "Paw", build = inventory },
	{ id = "Eggs", title = "tabEggs", head = "tabEggs", icon = "Egg", build = eggs },
	{ id = "Enchant", title = "tabEnchant", head = "headEnchant", icon = "Magic", build = Altar.build },
	{ id = "Found", title = "tabFound", head = "headFound", icon = "Star", build = collection },
})

return {}
