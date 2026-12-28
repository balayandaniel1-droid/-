--!strict
-- Rocket shop and hangar: cards on the left, 3D preview and comparison on the right.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Rockets = require(Shared.Config.Rockets)
local Rarity = require(Shared.Config.Rarity)
local Format = require(Shared.Format)
local Stats = require(Shared.Stats)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Scenes = require(Client.Story.Scenes)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Toast = require(Client.UI.Toast)

local CENTER = Enum.TextXAlignment.Center
type Stat = { text: string, color: Color3, value: (Rockets.Rocket) -> number, share: (number) -> number, show: (number) -> string, change: boolean }
local STATS: { Stat } = {
	{
		text = "statHeight",
		color = Theme.Gold,
		value = function(rocket)
			return Stats.flight(State.data, rocket.id).height
		end,
		share = function(v)
			return (math.log10(v) - 2) / 6 -- 350 m .. 60 000 km
		end,
		show = Format.distance,
		change = true,
	},
	{
		text = "statSpeed",
		color = Theme.Blue,
		value = function(rocket)
			return rocket.speed
		end,
		share = function(v)
			return (math.log10(v) - 1.4) / 3.5 -- 45 .. 76 000 m/s
		end,
		show = Format.speed,
		change = true,
	},
	{
		text = "statFuel",
		color = Theme.Lime,
		value = function(rocket)
			return rocket.fuel
		end,
		share = function(v)
			return v / 30
		end,
		show = function(v)
			return `{v} {Locale.t("sec")}`
		end,
		change = true,
	},
	{
		text = "statLuck",
		color = Theme.Violet,
		value = function(rocket)
			return rocket.luck
		end,
		share = function(v)
			return v / 0.8
		end,
		show = function(v)
			return "+" .. Parts.percent(v * 100)
		end,
		change = false,
	},
}

local AHEAD = 5 -- so many rockets after the best own one are shown
-- number of the best own rocket
local function furthest(data: any): number
	local last = 1
	for i, rocket in Rockets.List do
		if data.rockets[rocket.id] and rocket.currency == "coins" then
			last = i
		end
	end
	return last
end

local function build(parent: Frame, hangar: boolean): () -> ()
	local compact = Kit.compact
	local side = if compact then 226 else 310
	local filter = "All"
	local selected: string? = nil
	local cards: { () -> () } = {}
	local update: () -> ()

	local chips: { Kit.Chip } = { { id = "All", text = Locale.t("all"), color = Theme.Lime } }
	for _, rarity in Rarity.Order do
		table.insert(chips, { id = rarity, text = Locale.t("rarity" .. rarity), color = Rarity.Color[rarity] })
	end
	local row = if compact then 31 else 40
	local _, pick = Kit.chips(chips, { size = UDim2.new(1, -side - 10, 0, row), parent = parent }, function(id)
		filter = id
		update()
	end)
	pick("All")
	local cell = Kit.cell(Kit.inside.X - side - 10, if compact then 134 else 184, 9, 1.03)
	local grid = Kit.scroll({
		position = UDim2.fromOffset(0, row + 3),
		size = UDim2.new(1, -side - 10, 1, -row - 3),
		grid = cell,
		gap = 9,
		parent = parent,
	})

	-- Buying and choosing, from the card and from the panel on the right.
	local preview: Frame
	local function act(id: string)
		local data = State.data
		if data.rocket == id then
			return
		end
		if data.rockets[id] then
			if State.request("equipRocket", id) then
				Sound.play("equip")
			end
		elseif data.fleet[id] then
			if State.request("buyRocket", id) then
				Sound.play("rare")
				Kit.pop(preview)
				Toast.show(Locale.t("boughtRocket", Rockets.ById[id].name), Theme.Lime, id)
			end
		elseif State.request("buyRocket", id) then
			-- for the first time: it lands before the player
			Kit.close()
			Scenes.rocket(id)
			Kit.open("Rockets")
		end
	end

	-- Right side: the selected rocket.
	local panel = Kit.well({ Name = "Detail", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, side, 1, 0), Parent = parent })
	local previewHeight = if compact then 108 else 190
	local backdrop = Kit.card({
		color = Theme.Blue,
		at = UDim2.fromScale(0.5, 0.52),
		Name = "Preview",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0, previewHeight),
		Parent = panel,
	})
	preview = Kit.frame({ Name = "Picture", Size = UDim2.fromScale(1, 1), Parent = backdrop.frame })
	local rarity = Kit.text("", if compact then 14 else 19, { Position = UDim2.fromOffset(9, 4), FontFace = Theme.FontNumber, ZIndex = 3, Parent = backdrop.frame })
	local name = Kit.text("", if compact then 20 else 27, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		ZIndex = 3,
		Parent = backdrop.frame,
	})
	local bars = {}
	local top, step = previewHeight + (if compact then 20 else 28), if compact then 27 else 40
	for i, stat in STATS do
		local y = top + (i - 1) * step
		Kit.text(Locale.t(stat.text), if compact then 13 else 17, { Position = UDim2.fromOffset(10, y), Size = UDim2.new(0.5, 0, 0, 16), ZIndex = 2, Parent = panel })
		local value = Kit.text("", if compact then 13 else 17, {
			Position = UDim2.new(0.35, 0, 0, y),
			Size = UDim2.new(0.65, -10, 0, 16),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = Theme.FontNumber,
			RichText = true,
			ZIndex = 2,
			Parent = panel,
		})
		local _, set = Kit.bar({
			position = UDim2.fromOffset(10, y + (if compact then 14 else 20)),
			size = UDim2.new(1, -20, 0, if compact then 7 else 11),
			color = stat.color,
			parent = panel,
		})
		bars[i] = { value = value, set = set }
	end
	local button = Kit.button({
		name = "Action",
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -8),
		size = UDim2.new(1, -16, 0, if compact then 43 else 58),
		textSize = if compact then 21 else 28,
		color = Theme.Lime,
		always = true,
		parent = panel,
		onClick = function()
			if selected then
				act(selected)
			end
		end,
	})

	local shownPreview: string? = nil
	local function detail()
		local data = State.data
		local rocket = Rockets.ById[selected or data.rocket]
		local current = Rockets.ById[data.rocket]
		if shownPreview ~= rocket.id then
			shownPreview = rocket.id
			preview:ClearAllChildren()
			backdrop.paint(Rarity.Color[rocket.rarity])
			Kit.icon(rocket.id, { Size = UDim2.fromScale(1, 1), Parent = preview }, { spin = true })
			rarity.Text = Locale.t("rarity" .. rocket.rarity)
			rarity.TextColor3 = Parts.rarityColor(rocket.rarity)
		end
		name.Text = rocket.name
		for i, stat in STATS do
			local mine, own = stat.value(rocket), stat.value(current)
			local text = stat.show(mine)
			if stat.change and rocket.id ~= current.id and mine ~= own then
				local better = mine > own
				local change = `{if better then "+" else "−"}{Format.number(math.abs(mine / own - 1) * 100)}%`
				text = `<font color="#{(if better then Theme.Good else Theme.Bad):ToHex()}">{change}</font>  {text}`
			end
			bars[i].value.Text = text
			bars[i].set(stat.share(mine))
		end
		if data.rocket == rocket.id then
			button:set({ text = Locale.t("equipped"), icon = "Check", enabled = false })
		elseif data.rockets[rocket.id] then
			button:set({ text = Locale.t("equip"), icon = false, color = Theme.Blue, enabled = true })
		elseif rocket.rebirth > data.rebirths then
			button:set({ text = Locale.t("rebirthShort", rocket.rebirth), icon = "Rebirth", enabled = false })
		else
			button:set({ text = Format.number(rocket.price), icon = Parts.priceIcon(rocket.currency), color = Theme.Lime, enabled = Parts.canPay(rocket.currency, rocket.price) })
		end
	end

	for i, rocket in Rockets.List do
		local card = Kit.card({
			class = "TextButton",
			color = Rarity.Color[rocket.rarity],
			at = UDim2.fromScale(0.5, 0.42),
			studs = math.ceil(cell.Y / 21),
			columns = math.ceil(cell.X / 21),
			Name = rocket.id,
			LayoutOrder = i,
			Parent = grid,
		})
		local frame = card.frame
		local foot = if compact then 32 else 42
		local picture = Kit.frame({ Name = "Picture", Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 1, -foot - 14), Parent = frame })
		Kit.text(rocket.name, if compact then 16 else 21, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 2, 1, -foot - 3),
			Size = UDim2.new(1, -4, 0, 22),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 3,
			Parent = frame,
		})
		local price = Kit.button({
			name = "Price",
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -5),
			size = UDim2.new(1, -12, 0, foot - 5),
			textSize = if compact then 17 else 22,
			always = true,
			parent = frame,
			onClick = function()
				selected = rocket.id
				update()
				act(rocket.id)
			end,
		})
		frame.Activated:Connect(function()
			Sound.play("click")
			selected = rocket.id
			update()
		end)
		local icon: ViewportFrame? = nil
		local locked: boolean? = nil
		table.insert(cards, function()
			local data = State.data
			local owned = data.rockets[rocket.id] == true
			local lock = not owned and rocket.rebirth > data.rebirths
			-- A rocket that is far ahead is a silhouette too: a surprise, and its model need not be loaded yet.
			local dark = lock or (not owned and i > furthest(data) + AHEAD)
			if dark ~= locked then
				locked = dark
				if icon then
					icon:Destroy()
				end
				icon = Kit.icon(rocket.id, { Size = UDim2.fromScale(1, 1), Parent = picture }, { silhouette = dark })
			end
			if data.rocket == rocket.id then
				price:set({ text = Locale.t("equipped"), icon = false, enabled = false })
			elseif owned then
				price:set({ text = Locale.t("equip"), icon = false, color = Theme.Blue, enabled = true })
			elseif lock then
				price:set({ text = Locale.t("rebirthShort", rocket.rebirth), icon = "Rebirth", enabled = false })
			else
				price:set({
					text = Format.number(rocket.price),
					icon = Parts.priceIcon(rocket.currency),
					color = Theme.Lime,
					enabled = Parts.canPay(rocket.currency, rocket.price),
				})
			end
			frame.Visible = (filter == "All" or filter == rocket.rarity) and (not hangar or owned)
			card.mark(selected == rocket.id)
		end)
	end

	update = function()
		local data = State.data
		if not data then
			return
		end
		if not selected then
			-- The shop opens on the next rocket worth buying.
			selected = data.rocket
			if not hangar then
				for _, rocket in Rockets.List do
					if not data.rockets[rocket.id] and rocket.rebirth <= data.rebirths then
						selected = rocket.id
						break
					end
				end
			end
		end
		for _, card in cards do
			card()
		end
		detail()
	end
	return update
end

Kit.window("Rockets", "winRockets", Theme.Lime, {
	{
		id = "Shop",
		title = "tabShop",
		head = "tabShop",
		icon = "Cart",
		build = function(parent)
			return build(parent, false)
		end,
	},
	{
		id = "Hangar",
		title = "hudRockets",
		head = "tabHangar",
		icon = "Rocket",
		build = function(parent)
			return build(parent, true)
		end,
	},
})
return true
