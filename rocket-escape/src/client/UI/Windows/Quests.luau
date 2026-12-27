--!strict
-- Story, daily quests and achievements.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Quests = require(Shared.Config.Quests)
local QuestProgress = require(Shared.QuestProgress)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Toast = require(Client.UI.Toast)

local function page(kind: string, color: Color3): (Frame) -> () -> ()
	return function(parent)
		local compact = Kit.compact
		local height = if compact then 70 else 100
		local list = Kit.scroll({ gap = if compact then 8 else 11, parent = parent })
		local updates = {}
		for order, quest in (Quests :: any)[kind] do
			local card = Kit.card({ color = color, at = false, columns = 40, Name = quest.id, Size = UDim2.new(1, -4, 0, height), LayoutOrder = order, Parent = list })
			local frame = card.frame
			local picture = Kit.frame({ Name = "Picture", Size = UDim2.fromOffset(height, height), ClipsDescendants = true, Parent = frame })
			Kit.rays(picture)
			Kit.icon(quest.icon, { Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.05, 0.05), Parent = picture })
			local x, right = height + 4, if compact then 128 else 180
			Kit.text(Locale.pick(quest.name), if compact then 17 else 24, {
				Position = UDim2.fromOffset(x, if compact then 4 else 8),
				Size = UDim2.new(1, -x - right - 14, 0, if compact then 20 else 28),
				FontFace = Theme.FontHeavy,
				Parent = frame,
			})
			Kit.text(Locale.pick(quest.desc), if compact then 13 else 18, {
				Position = UDim2.fromOffset(x, if compact then 24 else 38),
				Size = UDim2.new(1, -x - right - 14, 0, if compact then 17 else 24),
				FontFace = Theme.FontText,
				Parent = frame,
			})
			local _, set = Kit.bar({
				position = UDim2.new(0, x, 1, if compact then -23 else -32),
				size = UDim2.new(1, -x - right - 14, 0, if compact then 15 else 22),
				color = Theme.Lime,
				textSize = if compact then 13 else 18,
				parent = frame,
			})
			Parts.rewards(quest.reward, {
				anchor = Vector2.new(1, 0),
				position = UDim2.new(1, -7, 0, if compact then 4 else 8),
				size = UDim2.fromOffset(right, if compact then 22 else 30),
				height = if compact then 22 else 30,
				align = "Center",
				parent = frame,
			})
			local button = Kit.button({
				anchor = Vector2.new(1, 1),
				position = UDim2.new(1, -7, 1, if compact then -6 else -9),
				size = UDim2.fromOffset(right, if compact then 33 else 48),
				textSize = if compact then 17 else 24,
				color = Theme.Lime,
				parent = frame,
				onClick = function()
					local ok, reward = State.request("claimQuest", kind, quest.id)
					if ok then
						Sound.play("reward")
						Toast.reward(reward)
					end
				end,
			})
			table.insert(updates, function()
				local progress, claimed = QuestProgress.get(State.data, kind, quest)
				-- Only today's three daily quests are shown; future chapters of the story stay closed.
				frame.Visible = kind ~= "Daily" or progress ~= nil
				local value = math.min(progress or 0, quest.goal)
				card.paint(if claimed or not progress then Theme.Dark elseif value >= quest.goal then Theme.Gold else color)
				if claimed then
					set(1, Locale.t("done"))
					button:set({ text = Locale.t("claimed"), enabled = false })
					frame.LayoutOrder = 100 + order
				elseif not progress then
					set(0, "")
					button:set({ text = Locale.t("later"), icon = "Lock", enabled = false })
				else
					set(value / quest.goal, `{Format.number(value)} / {Format.number(quest.goal)}`)
					button:set({ text = Locale.t("claim"), icon = false, enabled = value >= quest.goal })
					frame.LayoutOrder = if value >= quest.goal then order - 100 else order
				end
			end)
		end
		if kind == "Daily" then
			task.spawn(State.request, "refreshQuests")
		end
		return function()
			for _, update in updates do
				update()
			end
		end
	end
end

Kit.window("Quests", "winQuests", Theme.Gold, {
	{ id = "Story", title = "tabStory", icon = "Scroll", build = page("Story", Theme.Blue) },
	{ id = "Daily", title = "tabDaily", head = "headDaily", icon = "Calendar", build = page("Daily", Theme.Orange) },
	{ id = "Achievements", title = "tabAchievements", head = "tabAchievements", icon = "Medal", build = page("Achievements", Theme.Violet) },
})
return true
