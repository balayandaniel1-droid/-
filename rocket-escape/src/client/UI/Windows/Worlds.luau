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

local player = Players.LocalPlayer

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local gap = if compact then 9 else 14
	local updates = {}
	for index, world in Worlds.List do
		local column, line = (index - 1) % 3, (index - 1) // 3
		local size = if compact then 92 else 164
		local card = Kit.card({
			color = world.color,
			at = UDim2.new(0, size * 0.52, 0.42, 0),
			Name = world.id,
			Position = UDim2.new(column / 3, column * gap / 3, line / 2, line * gap / 2),
			Size = UDim2.new(1 / 3, -gap * 2 / 3, 0.5, -gap / 2),
			Parent = parent,
		})
		local frame = card.frame
		local planet: ViewportFrame? = nil
		local open: boolean? = nil
		local foot = if compact then 34 else 54
		local x = size + (if compact then 2 else 6)
		local name = Locale.pick(world.name)
		-- One line on a phone; on a big screen a long name takes two.
		local long = not compact and (utf8.len(name) or 0) > 12
		Kit.text(name, if long then 21 else Kit.fit(name, if compact then 18 else 25, Kit.inside.X / 3 - gap - x), {
			Position = UDim2.fromOffset(x, if compact then 6 else 8),
			Size = UDim2.new(1, -x - 4, 0, if compact then 22 else 50),
			FontFace = Theme.FontHeavy,
			TextWrapped = long,
			ZIndex = 2,
			Parent = frame,
		})
		Kit.amount(
			"Coin",
			Format.multiplier(world.coins),
			{ position = UDim2.fromOffset(x, if compact then 29 else 60), height = if compact then 25 else 36, color = Theme.Coin, parent = frame }
		)
		-- How far to fly to open the world.
		local _, set = Kit.bar({
			position = UDim2.new(0, x, 0, if compact then 62 else 106),
			size = UDim2.new(1, -x - 10, 0, if compact then 17 else 26),
			color = Theme.Blue,
			textSize = if compact then 12 else 17,
			parent = frame,
		})
		local goal = frame:FindFirstChild("Bar") :: Frame
		local button = Kit.button({
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -6),
			size = UDim2.new(1, -14, 0, foot),
			textSize = if compact then 18 else 27,
			parent = frame,
			onClick = function()
				if State.data.worlds[world.id] then
					if State.request("travel", world.id) then
						Sound.play("world")
						Kit.close()
					end
				elseif State.request("openWorld", world.id) then
					Sound.play("rebirth")
					Kit.pop(frame, 1.06)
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
				planet = Kit.icon(
					world.planet,
					{ Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(2, if compact then 2 else 8), Parent = frame },
					{ silhouette = not owned }
				)
			end
			card.mark(here, Theme.Yellow)
			goal.Visible = not owned
			local best = data.stats.bestDistance
			set(best / math.max(world.distance, 1), `{Format.distance(math.min(best, world.distance))} / {Format.distance(world.distance)}`)
			if here then
				button:set({ text = Locale.t("youAreHere"), icon = false, enabled = false })
			elseif owned then
				button:set({ text = Locale.t("travel"), icon = "Rocket", color = Theme.Blue, enabled = true })
			else
				button:set({
					text = Format.number(world.price),
					icon = if best >= world.distance then "Coin" else "Lock",
					color = Theme.Lime,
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

Kit.window("Worlds", "winWorlds", Theme.Violet, { { id = "Worlds", title = "winWorlds", icon = "Planet", build = build } })
return true
