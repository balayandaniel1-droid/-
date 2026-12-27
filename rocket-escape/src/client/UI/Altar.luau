--!strict
-- Page "Magic" of the pets window: a pet, the eight enchantments with their chances, the button of the altar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Enchants = require(Shared.Config.Enchants)
local Pets = require(Shared.Config.Pets)
local Rarity = require(Shared.Config.Rarity)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Stats = require(Shared.Stats)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Overlay = require(script.Parent.Overlay)

local CENTER = Enum.TextXAlignment.Center
local COLUMNS = 4
local MOST = 14 -- pets in the strip: those that work on the base and the best of the others

local Altar = {}
local selected: string? = nil -- the pet on the altar

function Altar.choose(uid: string)
	selected = uid
end

-- The pets of the strip, the chosen one is always among them.
local function candidates(data: any): { string }
	local list = {}
	for uid, id in data.pets do
		if Pets.ById[id] and not Pets.ById[id].guardian then
			table.insert(list, { uid = uid, on = Income.inYard(data, uid), income = Stats.petIncome(data, uid) })
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		if a.on ~= b.on then
			return a.on
		elseif a.income ~= b.income then
			return a.income > b.income
		end
		return a.uid < b.uid
	end)
	local uids = {}
	for i, entry in list do
		if i <= MOST or entry.uid == selected then
			table.insert(uids, entry.uid)
		end
	end
	return uids
end

function Altar.build(parent: Frame): () -> ()
	local compact = Kit.compact
	local side = if compact then 214 else 290
	local gap = if compact then 7 else 10
	local width = Kit.inside.X - side - 10
	local strip = if compact then 62 else 92

	-- The enchantments.
	local x = (width - gap * (COLUMNS - 1)) // COLUMNS
	local rows = math.ceil(#Enchants.List / COLUMNS)
	local y = (Kit.inside.Y - strip - gap * rows) // rows
	local line = if compact then 18 else 25
	local tiles = {}
	for i, enchant in Enchants.List do
		local card = Kit.card({
			color = enchant.color:Lerp(Theme.Dark, 0.25),
			at = UDim2.fromScale(0.5, 0.4),
			Name = enchant.id,
			Position = UDim2.fromOffset(((i - 1) % COLUMNS) * (x + gap), ((i - 1) // COLUMNS) * (y + gap)),
			Size = UDim2.fromOffset(x, y),
			Parent = parent,
		})
		local size = math.min(x - 8, y - line * 2 - 4)
		Kit.icon(enchant.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(size, size), Parent = card.frame })
		local title = Locale.pick(enchant.name)
		Kit.text(title, Kit.fit(title, if compact then 15 else 21, x), {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -line - 1),
			Size = UDim2.new(1, 0, 0, line),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 2,
			Parent = card.frame,
		})
		local function low(text: string, align: Enum.TextXAlignment, color: Color3): TextLabel
			return Kit.text(text, if compact then 15 else 21, {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 6, 1, -2),
				Size = UDim2.new(1, -12, 0, line),
				TextXAlignment = align,
				FontFace = Theme.FontNumber,
				TextColor3 = color,
				ZIndex = 2,
				Parent = card.frame,
			})
		end
		low(`×{enchant.factor}`, Enum.TextXAlignment.Left, Theme.Coin)
		tiles[i] = { mark = card.mark, chance = low("", Enum.TextXAlignment.Right, Theme.White) }
	end

	-- The pets.
	local shelf = Kit.scroll({
		name = "Shelf",
		horizontal = true,
		position = UDim2.fromOffset(0, Kit.inside.Y - strip),
		size = UDim2.fromOffset(width, strip),
		gap = gap,
		parent = parent,
	})
	local empty = Kit.text(Locale.t("noPets"), if compact then 17 else 24, {
		Position = UDim2.fromOffset(0, Kit.inside.Y - strip),
		Size = UDim2.fromOffset(width, strip),
		TextWrapped = true,
		TextXAlignment = CENTER,
		TextColor3 = Theme.Muted,
		Parent = parent,
	})

	-- The chosen pet.
	local height = if compact then 46 else 66
	local high = if compact then 26 else 36
	local panel, show, name, rarity = Parts.detail(
		parent,
		{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, side, 1, 0) },
		height + high * 2 + (if compact then 30 else 42)
	)
	local function row(name: string, level: number): Frame
		return Kit.frame({
			Name = name,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -height - 12 - high * level),
			Size = UDim2.new(1, 0, 0, high),
			Parent = panel,
		}, { Kit.list(true, 4, "Center") })
	end
	local now = row("Now", 1)
	local _, income = Kit.amount("Coin", "", { height = high, color = Theme.Coin, parent = row("Income", 0) })
	local update: () -> ()
	local button = Kit.button({
		name = "Enchant",
		icon = "Gem",
		text = Locale.t("enchantFor", Enchants.COST),
		color = Theme.Violet,
		anchor = Vector2.new(0, 1),
		position = UDim2.new(0, 8, 1, -8),
		size = UDim2.new(1, -16, 0, height),
		width = side - 16,
		textSize = if compact then 20 else 28,
		parent = panel,
		onClick = function()
			if selected then
				Overlay.enchant(selected)
			end
		end,
	})

	local cards: { [string]: { frame: TextButton, look: string, mark: (boolean, Color3?) -> () } } = {}
	local function card(uid: string, order: number, data: any)
		local pet = Pets.ById[data.pets[uid]]
		local look = Enchants.join(pet.id, data.enchants[uid])
		local entry = cards[uid]
		if not entry or entry.look ~= look then
			if entry then
				entry.frame:Destroy()
			end
			local plate = Kit.card({
				class = "TextButton",
				color = Rarity.Color[pet.rarity],
				Name = uid,
				Size = UDim2.fromOffset(strip - 8, strip - 10),
				Parent = shelf,
			})
			Kit.icon(pet.id, { Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -4, 1, -4), Parent = plate.frame }, { enchant = data.enchants[uid] })
			local enchant = Enchants.ById[data.enchants[uid] or ""]
			if enchant then
				local size = if compact then 22 else 32
				Kit.icon(
					enchant.icon,
					{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -1, 0, 1), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = plate.frame }
				)
			end
			plate.frame.Activated:Connect(function()
				Sound.play("click")
				selected = uid
				update()
			end)
			entry = { frame = plate.frame, look = look, mark = plate.mark }
			cards[uid] = entry
		end
		entry.frame.LayoutOrder = order
		entry.mark(uid == selected)
	end

	local shown = "?"
	update = function()
		local data = State.data
		if not selected or not data.pets[selected] then
			selected = nil
			selected = candidates(data)[1]
		end
		local uids = candidates(data)
		for uid, entry in table.clone(cards) do
			if not table.find(uids, uid) then
				entry.frame:Destroy()
				cards[uid] = nil
			end
		end
		for order, uid in uids do
			card(uid, order, data)
		end
		empty.Visible = #uids == 0

		local current = if selected then data.enchants[selected] else nil
		for i, entry in Enchants.chances(current) do
			tiles[i].chance.Text = if entry.chance > 0 then Parts.percent(entry.chance) else ""
			tiles[i].mark(entry.enchant.id == current, Theme.White)
		end
		local pet = selected and Pets.ById[data.pets[selected]]
		panel.Visible = pet ~= nil
		if pet and selected then
			show(pet.id, Rarity.Color[pet.rarity], false, current)
			rarity.Text = Locale.t("rarity" .. pet.rarity)
			rarity.TextColor3 = Parts.rarityColor(pet.rarity)
			name.Text = Locale.pick(pet.name)
			income.Text = Locale.t("perSecond", Format.number(Stats.petIncome(data, selected)))
			local enough = Parts.canPay("gems", Enchants.COST)
			local key = `{current} {enough}`
			if key ~= shown then
				shown = key
				for _, item in now:GetChildren() do
					if item:IsA("GuiObject") then
						item:Destroy()
					end
				end
				local enchant = Enchants.ById[current or ""]
				if not enough then
					Kit.text(Locale.t("gemsFrom"), if compact then 14 else 20, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Theme.Gem, Parent = now })
				elseif enchant then
					Kit.amount(enchant.icon, Parts.enchant(enchant), { height = high, color = Parts.enchantColor(enchant), parent = now })
				else
					Kit.text(Locale.t("enchantNone"), if compact then 15 else 21, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, TextColor3 = Theme.Muted, Parent = now })
				end
				button:set({ enabled = enough })
			end
		end
	end
	return update
end

return Altar
