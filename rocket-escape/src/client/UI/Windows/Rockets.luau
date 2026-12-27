--!strict
-- Rocket shop and hangar: cards on the left, 3D preview and comparison on the right.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Rockets = require(Shared.Config.Rockets)
local Rarity = require(Shared.Config.Rarity)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Toast = require(Client.UI.Toast)

local STATS: { { key: string, text: string, share: (number) -> number } } = {
	{
		key = "speed",
		text = "statSpeed",
		share = function(v: number)
			return (math.log10(v) - 1.4) / 3.5 -- 45 .. 76 000 m/s
		end,
	},
	{
		key = "power",
		text = "statPower",
		share = function(v: number)
			return v / 1.3
		end,
	},
	{
		key = "fuel",
		text = "statFuel",
		share = function(v: number)
			return v / 30
		end,
	},
	{
		key = "control",
		text = "statControl",
		share = function(v: number)
			return v / 78
		end,
	},
}

local function build(parent: Frame, hangar: boolean): () -> ()
	local compact = Kit.compact
	local side = if compact then 236 else 300
	local filter = "All"
	local selected: string? = nil
	local cards: { [string]: { frame: GuiObject, update: () -> () } } = {}
	local update: () -> ()

	local chips: { Kit.Chip } = { { id = "All", text = Locale.t("all"), color = Theme.Ink } }
	for _, rarity in Rarity.Order do
		table.insert(chips, { id = rarity, text = Locale.t("rarity" .. rarity), color = Rarity.Color[rarity] })
	end
	local _, pick = Kit.chips(chips, { size = UDim2.new(1, -side - 14, 0, 36), parent = parent }, function(id)
		filter = id
		update()
	end)
	pick("All")
	local grid = Kit.scroll({
		position = UDim2.fromOffset(0, 42),
		size = UDim2.new(1, -side - 14, 1, -42),
		grid = if compact then Vector2.new(150, 150) else Vector2.new(188, 186),
		gap = 12,
		parent = parent,
	})

	-- Right side: the selected rocket.
	local panel = Kit.frame({
		Name = "Detail",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, side, 1, 0),
		BackgroundColor3 = Theme.Card,
		corner = 16,
		Parent = parent,
	})
	local previewHeight = if compact then 92 else 156
	local preview =
		Kit.frame({ Name = "Preview", Size = UDim2.new(1, -16, 0, previewHeight), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = Theme.Panel, corner = 12, Parent = panel })
	local name = Kit.text(
		"",
		if compact then 18 else 22,
		{ Position = UDim2.fromOffset(12, previewHeight + 12), Size = UDim2.new(1, -24, 0, 26), FontFace = Theme.FontHeavy, TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel }
	)
	local about = Kit.text("", 13, {
		Position = UDim2.fromOffset(12, previewHeight + 36),
		Size = UDim2.new(1, -24, 0, if compact then 18 else 34),
		TextWrapped = not compact,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = Theme.FontText,
		TextColor3 = Theme.Muted,
		Parent = panel,
	})
	local bars = {}
	local top = previewHeight + (if compact then 58 else 76)
	local step = if compact then 22 else 32
	for i, stat in STATS do
		local y = top + (i - 1) * step
		Kit.text(Locale.t(stat.text), 13, { Position = UDim2.fromOffset(12, y), Size = UDim2.new(0.5, 0, 0, 16), Parent = panel })
		local value =
			Kit.text("", 13, { Position = UDim2.new(0.4, 0, 0, y), Size = UDim2.new(0.6, -12, 0, 16), TextXAlignment = Enum.TextXAlignment.Right, RichText = true, Parent = panel })
		local _, set = Kit.bar({ position = UDim2.fromOffset(12, y + (if compact then 15 else 18)), size = UDim2.new(1, -24, 0, if compact then 5 else 9), parent = panel })
		bars[i] = { value = value, set = set }
	end
	local shownPreview: string? = nil
	local button: Kit.Button
	button = Kit.button({
		name = "Action",
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -10),
		size = UDim2.new(1, -24, 0, if compact then 42 else 50),
		textSize = if compact then 18 else 20,
		color = Theme.Green,
		always = true,
		parent = panel,
		onClick = function()
			local id = selected
			local data = State.data
			if not id or not data or data.rocket == id then
				return
			end
			if data.rockets[id] then
				if State.request("equipRocket", id) then
					Sound.play("buy")
				end
			elseif State.request("buyRocket", id) then
				Sound.play("rare")
				Kit.pop(preview)
				Toast.show(Locale.t("boughtRocket", Rockets.ById[id].name), Theme.Green, id)
			end
		end,
	})

	local function detail()
		local data = State.data
		local rocket = Rockets.ById[selected or data.rocket]
		local current = Rockets.ById[data.rocket]
		if shownPreview ~= rocket.id then
			shownPreview = rocket.id
			preview:ClearAllChildren()
			Kit.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = preview })
			preview.BackgroundColor3 = Kit.tint(Rarity.Color[rocket.rarity], 0.78)
			Kit.icon(rocket.id, { Size = UDim2.fromScale(1, 1), Parent = preview }, { spin = true })
			local tag = Parts.rarity(rocket.rarity, { parent = preview })
			tag.Position = UDim2.fromOffset(8, 8)
		end
		name.Text = rocket.name
		about.Text = Locale.pick(rocket.desc)
		for i, stat in STATS do
			local mine, own = (rocket :: any)[stat.key], (current :: any)[stat.key]
			local text = if stat.key == "speed"
				then Format.speed(mine)
				elseif stat.key == "fuel" then `{mine} {Locale.t("sec")}`
				else tostring(math.floor(mine * (if stat.key == "power" then 100 else 1)))
			if rocket.id ~= current.id and mine ~= own then
				local better = mine > own
				text ..= `  <font color="#{if better then "1E9E45" else "D9332F"}">{if better then "+" else "−"}{Format.number(math.abs(mine / own - 1) * 100)}%</font>`
			end
			bars[i].value.Text = text
			bars[i].set(stat.share(mine))
		end
		if data.rocket == rocket.id then
			button:set({ text = Locale.t("equipped"), icon = false, enabled = false })
		elseif data.rockets[rocket.id] then
			button:set({ text = Locale.t("equip"), icon = false, color = Theme.Blue, enabled = true })
		elseif rocket.rebirth > data.rebirths then
			button:set({ text = Locale.t("needRebirths", rocket.rebirth), icon = "IconLock", enabled = false })
		else
			button:set({ text = Format.number(rocket.price), icon = Parts.priceIcon(rocket.currency), color = Theme.Green, enabled = Parts.canPay(rocket.currency, rocket.price) })
		end
	end

	for order, rocket in Rockets.List do
		local color = Rarity.Color[rocket.rarity]
		local card = Parts.card({ name = rocket.id, color = Kit.tint(color, 0.72), order = order, parent = grid })
		local mark = Parts.outline(card)
		local picture = Kit.frame({ Size = UDim2.new(1, 0, 1, -56), Position = UDim2.fromOffset(0, 6), Parent = card })
		local icon: ViewportFrame? = nil
		local locked: boolean? = nil
		local title = Kit.text(rocket.name, 16, {
			Position = UDim2.new(0, 6, 1, -52),
			Size = UDim2.new(1, -12, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = Theme.FontHeavy,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = card,
		})
		local foot = Kit.frame(
			{ Position = UDim2.new(0, 8, 1, -31), Size = UDim2.new(1, -16, 0, 24), corner = 8, BackgroundColor3 = color, Parent = card },
			{ Kit.list(true, 4, "Center") }
		)
		local footIcon: ViewportFrame? = nil
		local footText = Kit.text("", 15, { Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Theme.White, LayoutOrder = 2, Parent = foot })
		local footKind = ""
		card.Activated:Connect(function()
			Sound.play("click")
			selected = rocket.id
			update()
		end)
		cards[rocket.id] = {
			frame = card,
			update = function()
				local data = State.data
				local owned = data.rockets[rocket.id] == true
				local lock = not owned and rocket.rebirth > data.rebirths
				if lock ~= locked then
					locked = lock
					if icon then
						icon:Destroy()
					end
					-- A rocket that is not available yet is shown as a silhouette.
					icon = Kit.icon(rocket.id, { Size = UDim2.fromScale(1, 1), Parent = picture }, { silhouette = lock })
				end
				title.TextColor3 = Theme.Ink
				local kind = if data.rocket == rocket.id then "on" elseif owned then "own" elseif lock then "lock" else "price"
				if kind ~= footKind then
					footKind = kind
					if footIcon then
						footIcon:Destroy()
						footIcon = nil
					end
					if kind == "price" or kind == "lock" then
						footIcon =
							Kit.icon(if kind == "lock" then "IconLock" else Parts.priceIcon(rocket.currency), { Size = UDim2.fromOffset(20, 20), LayoutOrder = 1, Parent = foot })
					end
				end
				footText.Text = if kind == "on"
					then Locale.t("equipped")
					elseif kind == "own" then Locale.t("owned")
					elseif kind == "lock" then Locale.t("rebirthShort", rocket.rebirth)
					else Format.number(rocket.price)
				foot.BackgroundColor3 = if kind == "on"
					then Theme.Blue
					elseif kind == "own" then Theme.Muted
					elseif kind == "lock" then Theme.Ink
					elseif Parts.canPay(rocket.currency, rocket.price) then Theme.Green
					else Theme.Grey
				card.Visible = (filter == "All" or filter == rocket.rarity) and (not hangar or owned)
				mark(selected == rocket.id)
			end,
		}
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
			card.update()
		end
		detail()
	end
	return update
end

Kit.window("Rockets", "winRockets", "StarterRocket", Theme.Blue, {
	{
		id = "Shop",
		title = "tabShop",
		build = function(parent)
			return build(parent, false)
		end,
	},
	{
		id = "Hangar",
		title = "tabHangar",
		build = function(parent)
			return build(parent, true)
		end,
	},
})
return true
