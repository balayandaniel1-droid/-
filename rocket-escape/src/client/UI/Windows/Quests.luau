--!strict
-- Story, contracts, daily quests and achievements.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Quests = require(Shared.Config.Quests)
local QuestProgress = require(Shared.QuestProgress)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Client = script.Parent.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local Toast = require(Client.UI.Toast)

type Card = { frame: Frame, update: (order: number) -> () }

local function build(kind: string, quest: Quests.Quest, color: Color3, list: Instance): Card
	local compact = Kit.compact
	local height = if compact then 76 else 108
	local card = Kit.card({ color = color, at = false, columns = 40, Name = quest.id, Size = UDim2.new(1, -4, 0, height), Parent = list })
	local frame = card.frame
	local picture = Kit.frame({ Name = "Picture", Size = UDim2.fromOffset(height, height), ClipsDescendants = true, Parent = frame })
	Kit.rays(picture)
	Kit.icon(quest.icon, { Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.05, 0.05), Parent = picture })
	local x, right = height + 4, if compact then 222 else 320
	Kit.text(Locale.pick(quest.name), if compact then 18 else 26, {
		Position = UDim2.fromOffset(x, if compact then 5 else 9),
		Size = UDim2.new(1, -x - right - 14, 0, if compact then 21 else 30),
		FontFace = Theme.FontHeavy,
		Parent = frame,
	})
	Kit.text(Locale.pick(quest.desc), if compact then 14 else 19, {
		Position = UDim2.fromOffset(x, if compact then 27 else 41),
		Size = UDim2.new(1, -x - right - 14, 0, if compact then 18 else 26),
		FontFace = Theme.FontText,
		Parent = frame,
	})
	local _, set = Kit.bar({
		position = UDim2.new(0, x, 1, if compact then -25 else -35),
		size = UDim2.new(1, -x - right - 14, 0, if compact then 17 else 24),
		color = Theme.Lime,
		textSize = if compact then 14 else 19,
		parent = frame,
	})
	local button = Kit.button({
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -7, 1, if compact then -6 else -9),
		size = UDim2.fromOffset(right, if compact then 36 else 52),
		textSize = if compact then 19 else 27,
		color = Theme.Lime,
		parent = frame,
		onClick = function()
			local ok, reward = State.request("claimQuest", kind, quest.id)
			if ok then
				Sound.play("rare")
				Toast.reward(reward)
			end
		end,
	})
	local rewards: Frame? = nil
	local shown = ""
	return {
		frame = frame,
		update = function(order)
			-- The coins of the reward grow with the income of the pets.
			local minutes = quest.reward.minutes
			local coins = (quest.reward.coins or 0) + (if minutes then Income.earnings(State.data, minutes * 60) else 0)
			if shown ~= Format.number(coins) then
				shown = Format.number(coins)
				if rewards then
					rewards:Destroy()
				end
				local reward = table.clone(quest.reward)
				reward.coins, reward.minutes = coins, nil
				local kinds = 0
				for _, amount in reward do
					kinds += if amount > 0 then 1 else 0
				end
				local tall = (if compact then 24 else 34) - (if kinds > 2 then 4 else 0)
				rewards = Parts.rewards(reward, {
					anchor = Vector2.new(1, 0),
					position = UDim2.new(1, -7, 0, if compact then 6 else 9),
					size = UDim2.fromOffset(right, if compact then 24 else 34),
					height = tall,
					align = "Center",
					parent = frame,
				})
			end
			local progress, claimed = QuestProgress.get(State.data, kind, quest)
			local done = progress ~= nil and progress >= quest.goal
			card.paint(if claimed or not progress then Theme.Dark elseif done then Theme.Gold else color)
			if claimed then
				set(1, Locale.t("done"))
				button:set({ text = Locale.t("claimed"), enabled = false })
				frame.LayoutOrder = 100 + order
			elseif not progress then
				set(0, "")
				button:set({ text = Locale.t("later"), icon = "Lock", enabled = false })
				frame.LayoutOrder = order
			else
				set(math.min(progress / quest.goal, 1), `{Format.number(math.min(progress, quest.goal))} / {Format.number(quest.goal)}`)
				button:set({ text = Locale.t("claim"), icon = false, enabled = done })
				frame.LayoutOrder = if done then order - 100 else order
			end
		end,
	}
end

local function page(kind: string, color: Color3): (Frame) -> () -> ()
	return function(parent)
		local list = Kit.scroll({ gap = if Kit.compact then 8 else 11, parent = parent })
		local cards: { [string]: Card } = {}
		local filled = false
		if kind == "Daily" then
			task.spawn(State.request, "refreshQuests")
		end
		return function()
			local quests, open = QuestProgress.list(State.data, kind), {} :: { [string]: boolean }
			for _, quest in quests do
				open[quest.id] = true
			end
			for id, card in cards do
				if not open[id] then
					card.frame:Destroy()
					cards[id] = nil
				end
			end
			for order, quest in quests do
				local card = cards[quest.id]
				if not card then
					card = build(kind, quest, if quest == Quests.Chest then Theme.Pink else color, list)
					cards[quest.id] = card
					if filled then
						Kit.pop(card.frame, 0.6)
					end
				end
				card.update(order)
			end
			filled = true
		end
	end
end

Kit.window("Quests", "winQuests", Theme.Gold, {
	{ id = "Story", title = "tabStory", icon = "Scroll", build = page("Story", Theme.Blue) },
	{ id = "Contracts", title = "tabContracts", head = "headContracts", icon = "Contract", build = page("Contracts", Theme.Teal) },
	{ id = "Daily", title = "tabDaily", head = "headDaily", icon = "Calendar", build = page("Daily", Theme.Orange) },
	{ id = "Achievements", title = "tabAchievements", head = "tabAchievements", icon = "Medal", build = page("Achievements", Theme.Violet) },
})
return true
