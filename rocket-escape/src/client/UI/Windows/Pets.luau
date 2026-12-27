--!strict
-- Pet inventory and capsules with open chances.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Pets = require(Shared.Config.Pets)
local Worlds = require(Shared.Config.Worlds)
local Rarity = require(Shared.Config.Rarity)
local GameConfig = require(Shared.Config.GameConfig)
local Stats = require(Shared.Stats)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Overlay = require(Client.UI.Overlay)

local function inventory(parent: Frame): () -> ()
	local compact = Kit.compact
	local side = if compact then 220 else 280
	local bar = Kit.frame({ Size = UDim2.new(1, -side - 14, 0, 38), Parent = parent }, { Kit.list(true, 8) })
	local slots = Kit.text("", 16, { Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = bar })
	local storage = Kit.text("", 14, { Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Theme.Muted, LayoutOrder = 2, Parent = bar })
	Kit.button({
		text = Locale.t("equipBest"),
		color = Theme.Orange,
		size = UDim2.fromOffset(170, 36),
		textSize = 15,
		order = 3,
		parent = bar,
		onClick = function()
			if State.request("equipBest") then
				Sound.play("reward")
			end
		end,
	})
	local grid = Kit.scroll({
		position = UDim2.fromOffset(0, 44),
		size = UDim2.new(1, -side - 14, 1, -44),
		grid = if compact then Vector2.new(98, 106) else Vector2.new(128, 136),
		gap = 10,
		parent = parent,
	})
	local empty = Kit.text(Locale.t("noPets"), 18, {
		Position = UDim2.fromOffset(20, 110),
		Size = UDim2.new(1, -side - 54, 0, 60),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Theme.Muted,
		Parent = parent,
	})

	local panel = Kit.frame({
		Name = "Detail",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, side, 1, 0),
		BackgroundColor3 = Theme.Card,
		corner = 16,
		Parent = parent,
	})
	local preview =
		Kit.frame({ Size = UDim2.new(1, -16, 1, if compact then -156 else -210), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = Theme.Panel, corner = 12, Parent = panel })
	local name = Kit.text("", if compact then 18 else 22, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, if compact then -118 else -164),
		Size = UDim2.new(1, -24, 0, 26),
		FontFace = Theme.FontHeavy,
		Parent = panel,
	})
	local bonus = Kit.text("", if compact then 13 else 16, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, if compact then -58 else -112),
		Size = UDim2.new(1, -24, 0, if compact then 58 else 52),
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		TextColor3 = Kit.darker(Theme.Green, 0.35),
		Parent = panel,
	})
	local selected: string? = nil
	local update: () -> ()
	local equip = Kit.button({
		anchor = Vector2.new(0, 1),
		position = if compact then UDim2.new(0, 10, 1, -8) else UDim2.new(0, 12, 1, -58),
		size = if compact then UDim2.new(0.62, -14, 0, 42) else UDim2.new(1, -24, 0, 48),
		textSize = if compact then 15 else 19,
		parent = panel,
		onClick = function()
			local uid = selected
			if uid and State.request("equipPet", uid, table.find(State.data.equipped, uid) == nil) then
				Sound.play("buy")
			end
		end,
	})
	local release = Kit.button({
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -10, 1, -8),
		size = if compact then UDim2.new(0.38, -8, 0, 42) else UDim2.new(1, -22, 0, 42),
		textSize = if compact then 13 else 16,
		color = Theme.Red,
		parent = panel,
		onClick = function()
			local uid = selected
			local pet = uid and Pets.ById[State.data.pets[uid] or ""]
			-- Rare pets ask twice.
			if
				uid
				and pet
				and ((table.find(Rarity.Order, pet.rarity) or 1) < 3 or Overlay.confirm(Locale.t("releaseAsk", pet.name), Locale.t("releaseWarn"), Locale.t("release"), Theme.Red))
			then
				if State.request("releasePet", uid) then
					selected = nil
					Sound.play("coin")
					update()
				end
			end
		end,
	})

	local cards: { [string]: { frame: TextButton, badge: GuiObject, mark: (boolean, Color3?) -> () } } = {}
	local shown: string? = nil
	local function add(uid: string, pet: Pets.Pet)
		local card = Parts.card({ name = uid, color = Kit.tint(Rarity.Color[pet.rarity], 0.68), parent = grid })
		Kit.icon(pet.id, { Size = UDim2.new(1, -8, 1, -26), Position = UDim2.fromOffset(4, 3), Parent = card })
		Kit.text(pet.name, if compact then 11 else 13, {
			Position = UDim2.new(0, 4, 1, -23),
			Size = UDim2.new(1, -8, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = card,
		})
		local badge = Kit.frame({
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.fromOffset(6, 6),
			BackgroundColor3 = Theme.Green,
			corner = 11,
			stroke = { Theme.White, 2 },
			Parent = card,
		})
		cards[uid] = { frame = card, badge = badge, mark = Parts.outline(card) }
		card.Activated:Connect(function()
			Sound.play("click")
			selected = uid
			update()
		end)
	end

	update = function()
		local data = State.data
		local list = {}
		for uid, id in data.pets do
			local pet = Pets.ById[id]
			if pet then
				table.insert(list, { uid = uid, pet = pet, on = table.find(data.equipped, uid) ~= nil, rank = table.find(Rarity.Order, pet.rarity) or 0 })
			end
		end
		table.sort(list, function(a: any, b: any): boolean
			if a.on ~= b.on then
				return a.on
			elseif a.rank ~= b.rank then
				return a.rank > b.rank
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
		for i, entry in list do
			if not cards[entry.uid] then
				add(entry.uid, entry.pet)
			end
			local card = cards[entry.uid]
			card.frame.LayoutOrder = i
			card.badge.Visible = entry.on
			card.mark(entry.uid == selected)
		end
		empty.Visible = #list == 0
		slots.Text = Locale.t("petSlots", #data.equipped, Stats.petSlots(data))
		storage.Text = `{#list}/{GameConfig.MAX_PETS}`

		local pet = selected and Pets.ById[data.pets[selected]]
		panel.Visible = pet ~= nil
		if pet and selected then
			if shown ~= selected then
				shown = selected
				preview:ClearAllChildren()
				Kit.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = preview })
				preview.BackgroundColor3 = Kit.tint(Rarity.Color[pet.rarity], 0.75)
				Kit.icon(pet.id, { Size = UDim2.fromScale(1, 1), Parent = preview }, { spin = true })
				Parts.rarity(pet.rarity, { parent = preview }).Position = UDim2.fromOffset(8, 8)
			end
			local on = table.find(data.equipped, selected) ~= nil
			name.Text = pet.name
			bonus.Text = Parts.petBonus(pet.bonus)
			equip:set({ text = Locale.t(if on then "unequip" else "equip"), color = if on then Theme.Muted else Theme.Blue })
			release:set({ text = Locale.t("release"), enabled = not on })
		end
	end
	return update
end

local function capsules(parent: Frame): () -> ()
	local compact = Kit.compact
	Kit.text(
		Locale.t("capsuleHint"),
		14,
		{ Size = UDim2.new(1, 0, 0, 20), TextColor3 = Theme.Muted, FontFace = Theme.FontText, TextXAlignment = Enum.TextXAlignment.Center, Parent = parent }
	)
	local row = Kit.frame({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26), Parent = parent }, { Kit.list(true, 12) })
	local updates = {}
	for order, capsule in Pets.Capsules do
		local color = ({ Theme.Blue, Color3.fromHex("FF6FC1"), Theme.Coin })[order]
		local card = Kit.frame({ Name = capsule.id, Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Theme.Card, corner = 16, LayoutOrder = order, Parent = row })
		local size = if compact then 62 else 92
		local head = Kit.frame({ Size = UDim2.new(1, -16, 0, size), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = Kit.tint(color, 0.7), corner = 12, Parent = card })
		Kit.icon(
			capsule.model,
			{ Size = UDim2.fromOffset(size - 6, size - 6), Position = UDim2.new(if compact then 0.2 else 0.5, 0, 0, 3), AnchorPoint = Vector2.new(0.5, 0), Parent = head }
		)
		if compact then
			Kit.text(
				Locale.pick(capsule.name),
				14,
				{ Position = UDim2.fromScale(0.4, 0), Size = UDim2.new(0.6, -6, 1, 0), TextWrapped = true, FontFace = Theme.FontHeavy, Parent = head }
			)
		else
			Kit.text(Locale.pick(capsule.name), 19, {
				Position = UDim2.fromOffset(8, size + 14),
				Size = UDim2.new(1, -16, 0, 24),
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = Theme.FontHeavy,
				Parent = card,
			})
		end
		-- Honest chances of every pet.
		local top = if compact then size + 14 else size + 42
		local list = Kit.scroll({
			position = UDim2.fromOffset(8, top),
			size = UDim2.new(1, -16, 1, -top - (if compact then 48 else 62)),
			gap = if compact then 2 else 4,
			padding = 0,
			parent = card,
		})
		for i, entry in capsule.pets do
			local pet = Pets.ById[entry[1]]
			local line = Kit.frame({
				Size = UDim2.new(1, 0, 0, if compact then 21 else 32),
				BackgroundColor3 = Kit.tint(Rarity.Color[pet.rarity], 0.8),
				corner = 8,
				LayoutOrder = i,
				Parent = list,
			})
			Kit.icon(pet.id, { Size = UDim2.fromOffset(if compact then 20 else 30, if compact then 20 else 30), Position = UDim2.fromOffset(4, 1), Parent = line })
			Kit.text(
				pet.name,
				if compact then 12 else 14,
				{ Position = UDim2.fromOffset(if compact then 28 else 40, 0), Size = UDim2.new(1, -90, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = line }
			)
			Kit.text(`{entry[2]}%`, if compact then 12 else 14, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 0),
				Size = UDim2.new(0, 50, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = Kit.darker(Rarity.Color[pet.rarity], 0.35),
				Parent = line,
			})
		end
		local button = Kit.button({
			anchor = Vector2.new(0, 1),
			position = UDim2.new(0, 8, 1, -8),
			size = UDim2.new(1, -16, 0, if compact then 36 else 48),
			textSize = if compact then 15 else 17,
			color = Theme.Green,
			always = true,
			parent = card,
			onClick = function()
				Overlay.hatch(capsule.id)
			end,
		})
		table.insert(updates, function()
			local data = State.data
			if data.worlds[capsule.world] then
				button:set({ text = Format.number(capsule.price), icon = "Coin", enabled = data.coins >= capsule.price })
			else
				button:set({ text = Locale.pick(Worlds.ById[capsule.world].name), icon = "IconLock", enabled = false })
			end
		end)
	end
	return function()
		for _, update in updates do
			update()
		end
	end
end

Kit.window("Pets", "winPets", "IconPaw", Theme.Orange, {
	{ id = "Pets", title = "tabPets", build = inventory },
	{ id = "Capsules", title = "tabCapsules", build = capsules },
})
return true
