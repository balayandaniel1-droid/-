--!strict
-- Six planets: the eggs of each of them, the way to the next one, travel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Players = game:GetService("Players")
local Eggs = require(Shared.Config.Eggs)
local Worlds = require(Shared.Config.Worlds)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

local player = Players.LocalPlayer

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local gap = if compact then 9 else 14
	local updates = {}
	for index, world in Worlds.List do
		local column, line = (index - 1) % 3, (index - 1) // 3
		local size = if compact then 88 else 150
		local card = Kit.card({
			color = world.color,
			at = UDim2.new(0, size * 0.52, 0.4, 0),
			Name = world.id,
			Position = UDim2.new(column / 3, column * gap / 3, line / 2, line * gap / 2),
			Size = UDim2.new(1 / 3, -gap * 2 / 3, 0.5, -gap / 2),
			Parent = parent,
		})
		local frame = card.frame
		local foot = if compact then 34 else 54
		local x = size + (if compact then 2 else 6)
		local width = (Kit.inside.X - gap * 2) / 3 - x - 8
		local name = Locale.pick(world.name)
		Kit.text(name, Kit.fit(name, if compact then 18 else 26, width), {
			Position = UDim2.fromOffset(x, if compact then 5 else 10),
			Size = UDim2.new(1, -x - 4, 0, if compact then 22 else 34),
			FontFace = Theme.FontHeavy,
			ZIndex = 2,
			Parent = frame,
		})
		local list: { Eggs.Egg } = {}
		for _, egg in Eggs.List do
			if egg.world == world.id then
				table.insert(list, egg)
			end
		end
		local egg = math.floor(width / #list)
		local top = if compact then 29 else 50
		local icons: { ViewportFrame? } = {}
		local reached: { [number]: boolean } = {}
		-- How far to fly for the next egg of this world.
		local _, set = Kit.bar({
			position = UDim2.new(0, x, 0, top + egg * 1.1 + 4),
			size = UDim2.new(1, -x - 9, 0, if compact then 17 else 26),
			color = Theme.Lime,
			textSize = if compact then 12 else 14,
			parent = frame,
		})
		local button = Kit.button({
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -6),
			size = UDim2.new(1, -14, 0, foot),
			width = width + x - 6,
			textSize = if compact then 18 else 27,
			parent = frame,
			onClick = function()
				if State.request("travel", world.id) then
					Sound.play("world")
					Kit.close()
				end
			end,
		})
		local planet: ViewportFrame? = nil
		local open: boolean? = nil
		table.insert(updates, function()
			local data = State.data
			local owned = data.worlds[world.id] == true
			if owned ~= open then
				open = owned
				if planet then
					planet:Destroy()
				end
				planet = Kit.icon(
					world.planet,
					{ Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(2, if compact then 2 else 8), Parent = frame },
					{ silhouette = not owned }
				)
			end
			local best = if data.stats.launches > 0 then data.stats.bestDistance else -1
			local goal: Eggs.Egg? = nil
			for i, entry in list do
				local here = best >= entry.from
				if not here and not goal then
					goal = entry
				end
				if reached[i] ~= here then
					reached[i] = here
					local old = icons[i]
					if old then
						old:Destroy()
					end
					icons[i] = Kit.icon(entry.model, {
						Size = UDim2.fromOffset(egg + 2, egg * 1.1),
						Position = UDim2.fromOffset(x + (i - 1) * egg, top),
						ZIndex = 2,
						Parent = frame,
					}, { silhouette = not here })
				end
			end
			if goal then
				set(math.max(best, 0) / math.max(goal.from, 1), Format.distance(goal.from))
			else
				set(1, Locale.t("allEggs"))
			end
			local here = player:GetAttribute("World") == world.id
			card.mark(here, Theme.Yellow)
			if here then
				button:set({ text = Locale.t("youAreHere"), icon = false, enabled = false })
			elseif owned then
				button:set({ text = Locale.t("travel"), icon = "Globe", color = Theme.Blue, enabled = true })
			else
				button:set({ text = Locale.t("flyTo", Format.distance(world.levels[1])), icon = "Lock", enabled = false })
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

Kit.window("Worlds", "winWorlds", Theme.Violet, { { id = "Worlds", title = "winWorlds", icon = "Planet", build = build } })
return true
