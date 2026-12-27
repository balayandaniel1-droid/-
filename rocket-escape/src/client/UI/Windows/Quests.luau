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

local function page(kind: string): (Frame) -> () -> ()
	return function(parent)
		local compact = Kit.compact
		local height = if compact then 62 else 80
		local list = Kit.scroll({ gap = 9, parent = parent })
		local updates = {}
		for order, quest in (Quests :: any)[kind] do
			local card = Kit.frame({ Name = quest.id, Size = UDim2.new(1, -4, 0, height), BackgroundColor3 = Theme.Card, corner = 14, LayoutOrder = order, Parent = list })
			local size = height - 14
			local box =
				Kit.frame({ Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(7, 7), BackgroundColor3 = Kit.tint(Theme.Blue, 0.82), corner = 11, Parent = card })
			Kit.icon(quest.icon, { Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.05, 0.05), Parent = box })
			local x, right = height + 4, if compact then 130 else 160
			Kit.text(
				Locale.pick(quest.name),
				if compact then 15 else 18,
				{ Position = UDim2.fromOffset(x, 5), Size = UDim2.new(0.42, -x + 40, 0, 22), FontFace = Theme.FontHeavy, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card }
			)
			Kit.text(Locale.pick(quest.desc), if compact then 12 else 14, {
				Position = UDim2.fromOffset(x, if compact then 23 else 29),
				Size = UDim2.new(1, -x - right - 10, 0, 18),
				FontFace = Theme.FontText,
				TextColor3 = Theme.Muted,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = card,
			})
			Parts.rewards(quest.reward, { anchor = Vector2.new(1, 0), position = UDim2.new(1, -right - 8, 0, 5), height = if compact then 20 else 24, parent = card })
			local _, set = Kit.bar({
				position = UDim2.new(0, x, 1, if compact then -19 else -26),
				size = UDim2.new(1, -x - right - 10, 0, if compact then 13 else 17),
				color = Theme.Blue,
				textSize = if compact then 10 else 12,
				parent = card,
			})
			local button = Kit.button({
				anchor = Vector2.new(1, 0.5),
				position = UDim2.new(1, -8, 0.5, 0),
				size = UDim2.fromOffset(right - 12, if compact then 38 else 46),
				textSize = if compact then 14 else 17,
				color = Theme.Green,
				parent = card,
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
				card.Visible = kind ~= "Daily" or progress ~= nil
				local value = math.min(progress or 0, quest.goal)
				if claimed then
					set(1, Locale.t("done"))
					button:set({ text = Locale.t("claimed"), enabled = false })
					card.LayoutOrder = 100 + order
				elseif not progress then
					set(0, "")
					button:set({ text = Locale.t("later"), enabled = false })
				else
					set(value / quest.goal, `{Format.number(value)} / {Format.number(quest.goal)}`)
					button:set({ text = Locale.t("claim"), enabled = value >= quest.goal })
					card.LayoutOrder = if value >= quest.goal then order - 100 else order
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

Kit.window("Quests", "winQuests", "IconScroll", Theme.Green, {
	{ id = "Story", title = "tabStory", build = page("Story") },
	{ id = "Daily", title = "tabDaily", build = page("Daily") },
	{ id = "Achievements", title = "tabAchievements", build = page("Achievements") },
})
return true
