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

local CENTER = Enum.TextXAlignment.Center

local function inventory(parent: Frame): () -> ()
	local compact = Kit.compact
	local side = if compact then 214 else 290
	local row = if compact then 34 else 48
	local slots = Kit.text("", if compact then 17 else 23, { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0, 260, 0, row), FontFace = Theme.FontHeavy, Parent = parent })
	Kit.button({
		text = Locale.t("equipBest"),
		icon = "Crown",
		color = Theme.Gold,
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -side - 18, 0, 2),
		size = UDim2.fromOffset(if compact then 124 else 180, row - 4),
		textSize = if compact then 16 else 22,
		parent = parent,
		onClick = function()
			if State.request("equipBest") then
				Sound.play("equip")
			end
		end,
	})
	local cell = Kit.cell(Kit.inside.X - side - 10, if compact then 100 else 134, 9, 1.04)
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

	local panel = Kit.well({ Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, side, 1, 0), Parent = parent })
	local lower = if compact then 150 else 224
	local backdrop = Kit.card({ color = Theme.Blue, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -lower), Parent = panel })
	local preview = Kit.frame({ Name = "Picture", Size = UDim2.fromScale(1, 1), Parent = backdrop.frame })
	local rarity = Kit.text("", if compact then 14 else 19, { Position = UDim2.fromOffset(9, 4), FontFace = Theme.FontNumber, ZIndex = 3, Parent = backdrop.frame })
	local name = Kit.text("", if compact then 19 else 26, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		ZIndex = 3,
		Parent = backdrop.frame,
	})
	local bonus = Kit.text("", if compact then 14 else 20, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, if compact then -56 else -136),
		Size = UDim2.new(1, -16, 0, if compact then 72 else 60),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextXAlignment = CENTER,
		TextWrapped = true,
		TextColor3 = Theme.Good,
		Parent = panel,
	})
	local selected: string? = nil
	local update: () -> ()
	local equip = Kit.button({
		anchor = Vector2.new(0, 1),
		position = if compact then UDim2.new(0, 8, 1, -8) else UDim2.new(0, 10, 1, -68),
		size = if compact then UDim2.new(0.56, -11, 0, 42) else UDim2.new(1, -20, 0, 56),
		textSize = if compact then 17 else 24,
		parent = panel,
		onClick = function()
			local uid = selected
			if uid and State.request("equipPet", uid, table.find(State.data.equipped, uid) == nil) then
				Sound.play("equip")
			end
		end,
	})
	local release = Kit.button({
		text = Locale.t("release"),
		anchor = Vector2.new(1, 1),
		position = if compact then UDim2.new(1, -8, 1, -8) else UDim2.new(1, -10, 1, -10),
		size = if compact then UDim2.new(0.44, -11, 0, 42) else UDim2.new(1, -20, 0, 48),
		textSize = if compact then 13 else 21,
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
		Kit.icon(pet.id, { Size = UDim2.new(1, -4, 1, -16), Position = UDim2.fromOffset(2, 2), Parent = frame })
		Kit.text(pet.name, if compact then 12 else 16, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, -4, 1, -3),
			Size = UDim2.new(1, 8, 0, 18),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 2,
			Parent = frame,
		})
		local size = if compact then 27 else 36
		local badge = Kit.icon("Check", { Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(2, 2), ZIndex = 3, Parent = frame })
		cards[uid] = { frame = frame, badge = badge, mark = card.mark }
		frame.Activated:Connect(function()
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
		slots.Text = `{Locale.t("petSlots", #data.equipped, Stats.petSlots(data))}   {#list}/{GameConfig.MAX_PETS}`

		local pet = selected and Pets.ById[data.pets[selected]]
		panel.Visible = pet ~= nil
		if pet and selected then
			if shown ~= selected then
				shown = selected
				preview:ClearAllChildren()
				backdrop.paint(Rarity.Color[pet.rarity])
				Kit.icon(pet.id, { Size = UDim2.fromScale(1, 1), Parent = preview }, { spin = true })
				rarity.Text = Locale.t("rarity" .. pet.rarity)
				rarity.TextColor3 = Parts.rarityColor(pet.rarity)
			end
			local on = table.find(data.equipped, selected) ~= nil
			name.Text = pet.name
			bonus.Text = Parts.petBonus(pet.bonus)
			equip:set({ text = Locale.t(if on then "unequip" else "equip"), color = if on then Theme.Orange else Theme.Lime })
			release:set({ enabled = not on })
		end
	end
	return update
end

local function capsules(parent: Frame): () -> ()
	local compact = Kit.compact
	Kit.text(
		Locale.t("capsuleHint"),
		if compact then 14 else 19,
		{ Size = UDim2.new(1, 0, 0, if compact then 18 else 26), TextXAlignment = CENTER, FontFace = Theme.FontText, Parent = parent }
	)
	local top = if compact then 23 else 36
	local gap = if compact then 9 else 14
	local updates = {}
	for order, capsule in Pets.Capsules do
		local card = Kit.card({
			color = ({ Theme.Blue, Theme.Violet, Theme.Gold })[order],
			at = UDim2.new(0.5, 0, 0, if compact then 46 else 84),
			studs = if compact then 13 else 24,
			Name = capsule.id,
			Position = UDim2.new((order - 1) / 3, (order - 1) * gap / 3, 0, top),
			Size = UDim2.new(1 / 3, -gap * 2 / 3, 1, -top),
			Parent = parent,
		}).frame
		local size = if compact then 86 else 156
		Kit.icon(capsule.model, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(size, size), Parent = card })
		Kit.text(Locale.pick(capsule.name), if compact then 17 else 24, {
			Position = UDim2.fromOffset(0, size - (if compact then 13 else 16)),
			Size = UDim2.new(1, 0, 0, if compact then 20 else 28),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 3,
			Parent = card,
		})
		-- Honest chances of every pet.
		local start, foot = size + (if compact then 9 else 16), if compact then 46 else 70
		local list = Kit.scroll({ position = UDim2.fromOffset(6, start), size = UDim2.new(1, -12, 1, -start - foot), gap = 3, padding = 1, parent = card })
		local height = if compact then 24 else 36
		for i, entry in capsule.pets do
			local pet = Pets.ById[entry[1]]
			local line = Kit.frame({
				Name = pet.id,
				Size = UDim2.new(1, 0, 0, height),
				BackgroundColor3 = Theme.Black,
				BackgroundTransparency = 0.5,
				corner = 5,
				LayoutOrder = i,
				Parent = list,
			})
			Kit.icon(pet.id, { Size = UDim2.fromOffset(height, height), Position = UDim2.fromOffset(3, 0), Parent = line })
			Kit.text(pet.name, if compact then 13 else 18, {
				Position = UDim2.fromOffset(height + 6, 0),
				Size = UDim2.new(1, -height - 54, 1, 0),
				TextColor3 = Parts.rarityColor(pet.rarity),
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = line,
			})
			Kit.text(`{entry[2]}%`, if compact then 14 else 19, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -7, 0, 0),
				Size = UDim2.new(0, 60, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				FontFace = Theme.FontNumber,
				TextColor3 = Theme.Yellow,
				Parent = line,
			})
		end
		local button = Kit.button({
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -6),
			size = UDim2.new(1, -14, 0, if compact then 36 else 56),
			width = Kit.inside.X / 3 - gap - 14,
			textSize = if compact then 20 else 28,
			color = Theme.Lime,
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
				button:set({ text = Locale.pick(Worlds.ById[capsule.world].name), icon = "Lock", enabled = false })
			end
		end)
	end
	return function()
		for _, update in updates do
			update()
		end
	end
end

Kit.window("Pets", "winPets", Theme.Pink, {
	{ id = "Pets", title = "tabPets", icon = "Paw", build = inventory },
	{ id = "Capsules", title = "tabCapsules", head = "tabCapsules", icon = "CapsuleOrbit", build = capsules },
})
return true
