--!strict
-- Six planets: requirements, price, travel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Players = game:GetService("Players")
local Worlds = require(Shared.Config.Worlds)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)

local player = Players.LocalPlayer

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local gap = 10
	local updates = {}
	for index, world in Worlds.List do
		local column, line = (index - 1) % 3, (index - 1) // 3
		local card = Kit.frame({
			Name = world.id,
			Position = UDim2.new(column / 3, column * gap / 3, line / 2, line * gap / 2),
			Size = UDim2.new(1 / 3, -gap * 2 / 3, 0.5, -gap / 2),
			BackgroundColor3 = Kit.tint(world.color, 0.72),
			corner = 16,
			Parent = parent,
		})
		local mark = Parts.outline(card)
		local size = if compact then 66 else 94
		local planet: ViewportFrame? = nil
		local open: boolean? = nil
		Kit.text(Locale.pick(world.name), if compact then 15 else 16, {
			Position = UDim2.fromOffset(size + 12, if compact then 6 else 12),
			Size = UDim2.new(1, -size - 18, 0, 24),
			FontFace = Theme.FontHeavy,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = card,
		})
		Kit.text(Locale.pick(world.desc), if compact then 11 else 13, {
			Position = UDim2.fromOffset(size + 12, if compact then 27 else 38),
			Size = UDim2.new(1, -size - 18, 0, if compact then 28 else 36),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			FontFace = Theme.FontText,
			TextColor3 = Kit.darker(Theme.Muted, 0.3),
			Parent = card,
		})
		local bonus = Kit.pill("Coin", Format.multiplier(world.coins), { height = if compact then 20 else 26, parent = card })
		bonus.Position = UDim2.fromOffset(size + 12, if compact then 56 else 80)
		local footer = if compact then 38 else 50
		local goal = Kit.frame({ Position = UDim2.new(0, 10, 1, -footer - (if compact then 24 else 42)), Size = UDim2.new(1, -20, 0, if compact then 14 else 20), Parent = card })
		local _, set = Kit.bar({ size = UDim2.fromScale(1, 1), color = Theme.Blue, back = Theme.White, textSize = if compact then 10 else 13, parent = goal })
		local button = Kit.button({
			position = UDim2.new(0, 10, 1, -footer - 4),
			size = UDim2.new(1, -20, 0, footer - 4),
			textSize = if compact then 15 else 18,
			parent = card,
			onClick = function()
				if State.data.worlds[world.id] then
					if State.request("travel", world.id) then
						Sound.play("world")
						Kit.close()
					end
				elseif State.request("openWorld", world.id) then
					Sound.play("rebirth")
					Kit.pop(card, 1.06)
				end
			end,
		})
		table.insert(updates, function()
			local data = State.data
			local owned = data.worlds[world.id] == true
			local here = player:GetAttribute("World") == world.id
			if owned ~= open then
				open = owned
				if planet then
					planet:Destroy()
				end
				planet = Kit.icon(world.planet, { Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(6, 6), Parent = card }, { silhouette = false });
				(planet :: ViewportFrame).ImageTransparency = if owned then 0 else 0.45
			end
			mark(here, Theme.Green)
			goal.Visible = not owned
			local best = data.stats.bestDistance
			set(best / math.max(world.distance, 1), `{Format.distance(math.min(best, world.distance))} / {Format.distance(world.distance)}`)
			if here then
				button:set({ text = Locale.t("youAreHere"), icon = false, enabled = false })
			elseif owned then
				button:set({ text = Locale.t("travel"), icon = false, color = Theme.Blue, enabled = true })
			else
				button:set({
					text = Format.number(world.price),
					icon = if best >= world.distance then "Coin" else "IconLock",
					color = Theme.Green,
					enabled = best >= world.distance and data.coins >= world.price,
				})
			end
		end)
	end
	player:GetAttributeChangedSignal("World"):Connect(function()
		if Kit.openWindow() == "Worlds" then
			Kit.refresh()
		end
	end)
	return function()
		for _, update in updates do
			update()
		end
	end
end

Kit.window("Worlds", "winWorlds", "PlanetEarth", Theme.Blue, { { id = "Worlds", title = "winWorlds", build = build } })
return true
