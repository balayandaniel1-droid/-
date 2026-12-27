--!strict
-- Server events: what is going on now and what can happen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Workspace = game:GetService("Workspace")
local Events = require(Shared.Config.Events)
local Format = require(Shared.Format)
local Client = script.Parent.Parent.Parent
local Locale = require(Client.Core.Locale)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)

local EventsWindow = { race = {} :: { { name: string, score: number, gems: number? } } }

function EventsWindow.current(): (any, number)
	local id = Workspace:GetAttribute("EventId")
	for _, event in Events.List do
		if event.id == id then
			local ends = Workspace:GetAttribute("EventEnds")
			return event, math.max(0, (if type(ends) == "number" then ends else 0) - Workspace:GetServerTimeNow())
		end
	end
	return nil, 0
end

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local height = if compact then 62 else 86
	local list = Kit.scroll({ size = UDim2.new(0.64, -8, 1, 0), gap = 9, parent = parent })
	local updates = {}
	for order, event in Events.List do
		local card = Kit.frame({ Name = event.id, Size = UDim2.new(1, -4, 0, height), BackgroundColor3 = Theme.Card, corner = 14, LayoutOrder = order, Parent = list })
		local mark = Parts.outline(card)
		Kit.icon(event.icon, { Size = UDim2.fromOffset(height - 10, height - 10), Position = UDim2.fromOffset(6, 5), Parent = card })
		Kit.text(Locale.pick(event.name), if compact then 16 else 20, {
			Position = UDim2.fromOffset(height + 6, if compact then 6 else 12),
			Size = UDim2.new(1, -height - 110, 0, 24),
			FontFace = Theme.FontHeavy,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = card,
		})
		Kit.text(Locale.pick(event.desc), if compact then 12 else 14, {
			Position = UDim2.fromOffset(height + 6, if compact then 28 else 38),
			Size = UDim2.new(1, -height - 104, 0, if compact then 30 else 40),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			FontFace = Theme.FontText,
			TextColor3 = Theme.Muted,
			Parent = card,
		})
		local state = Kit.text("", if compact then 15 else 19, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(84, 30),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = Theme.FontHeavy,
			Parent = card,
		})
		table.insert(updates, function()
			local current, left = EventsWindow.current()
			local on = current == event
			card.BackgroundColor3 = if on then Kit.tint(event.color, 0.65) else Theme.Card
			mark(on, event.color)
			state.Text = if on then Format.clock(left) else ""
		end)
	end
	local side = Kit.frame({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.36, -4, 1, 0),
		BackgroundColor3 = Theme.Card,
		corner = 16,
		Parent = parent,
	})
	Kit.text(
		Locale.t("raceTitle"),
		if compact then 15 else 19,
		{ Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 24), FontFace = Theme.FontHeavy, TextTruncate = Enum.TextTruncate.AtEnd, Parent = side }
	)
	Kit.text(Locale.t("raceHint"), if compact then 11 else 13, {
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(1, -28, 0, if compact then 42 else 54),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = Theme.FontText,
		TextColor3 = Theme.Muted,
		Parent = side,
	})
	local top = if compact then 80 else 98
	local rows = Kit.frame({ Position = UDim2.fromOffset(10, top), Size = UDim2.new(1, -20, 1, -top - 8), ClipsDescendants = true, Parent = side }, { Kit.list(false, 5) })
	return function()
		for _, update in updates do
			update()
		end
		for _, child in rows:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for i = 1, 6 do
			local entry = EventsWindow.race[i]
			local row =
				Kit.frame({ Name = "Row" .. i, Size = UDim2.new(1, 0, 0, if compact then 24 else 34), BackgroundColor3 = Theme.Panel, corner = 8, LayoutOrder = i, Parent = rows })
			Kit.text(
				`{i}. {if entry then entry.name else "—"}`,
				if compact then 12 else 15,
				{ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -70, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row }
			)
			Kit.text(if entry then `{entry.score}%` else "", if compact then 12 else 15, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 0),
				Size = UDim2.new(0, 60, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = Theme.Blue,
				Parent = row,
			})
		end
	end
end

Kit.window("Events", "winEvents", "IconStar", Theme.Violet, { { id = "Events", title = "winEvents", build = build } }, 860, 520)
return EventsWindow
