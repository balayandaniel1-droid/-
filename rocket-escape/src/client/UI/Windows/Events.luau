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
	local gap = if compact then 9 else 14
	local list = Kit.frame({ Name = "List", Size = UDim2.new(0.62, -gap, 1, 0), Parent = parent })
	local count = #Events.List
	local updates = {}
	for order, event in Events.List do
		local card = Kit.card({
			color = event.color,
			at = false,
			columns = 24,
			Name = event.id,
			Position = UDim2.new(0, 0, (order - 1) / count, (order - 1) * gap / count),
			Size = UDim2.new(1, 0, 1 / count, -gap * (count - 1) / count),
			Parent = list,
		})
		local frame = card.frame
		local size = if compact then 68 else 116
		local picture = Kit.frame({ Name = "Picture", Size = UDim2.new(0, size, 1, 0), ClipsDescendants = true, Parent = frame })
		Kit.rays(picture)
		Kit.icon(event.icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size - 4, size - 4), Parent = picture })
		Kit.text(Locale.pick(event.name), if compact then 18 else 26, {
			Position = UDim2.fromOffset(size + 6, if compact then 5 else 12),
			Size = UDim2.new(1, -size - 86, 0, if compact then 21 else 30),
			FontFace = Theme.FontHeavy,
			Parent = frame,
		})
		Kit.text(Locale.pick(event.desc), if compact then 13 else 18, {
			Position = UDim2.fromOffset(size + 6, if compact then 27 else 44),
			Size = UDim2.new(1, -size - 12, 1, if compact then -30 else -48),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			FontFace = Theme.FontText,
			Parent = frame,
		})
		local state = Kit.text("", if compact then 19 else 27, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -9, 0, if compact then 5 else 12),
			Size = UDim2.fromOffset(90, if compact then 21 else 30),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = Theme.FontNumber,
			TextColor3 = Theme.Yellow,
			Parent = frame,
		})
		table.insert(updates, function()
			local current, left = EventsWindow.current()
			local on = current == event
			card.paint(if on or not current then event.color else event.color:Lerp(Theme.Dark, 0.65))
			card.mark(on, Theme.Yellow)
			state.Text = if on then Format.clock(left) else ""
		end)
	end
	local side = Kit.well({ Name = "Race", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.38, 0, 1, 0), Parent = parent })
	Kit.title(Locale.t("raceTitle"), if compact then 16 else 23, { Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, if compact then 20 else 28), Parent = side })
	Kit.text(Locale.t("raceHint"), if compact then 12 else 16, {
		Position = UDim2.fromOffset(10, if compact then 28 else 40),
		Size = UDim2.new(1, -20, 0, if compact then 62 else 84),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = Theme.FontText,
		TextColor3 = Theme.Muted,
		Parent = side,
	})
	local top = if compact then 94 else 130
	local rows = Kit.frame({ Position = UDim2.fromOffset(8, top), Size = UDim2.new(1, -16, 1, -top - 8), Parent = side })
	local lines = {}
	for i = 1, 5 do
		local row = Kit.frame({
			Name = "Row" .. i,
			Position = UDim2.fromScale(0, (i - 1) / 5),
			Size = UDim2.new(1, 0, 0.2, -4),
			BackgroundColor3 = Theme.Dark,
			corner = 5,
			Parent = rows,
		})
		local size = if compact then 14 else 20
		local name = Kit.text("", size, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -66, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local score = Kit.text("", size, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 0),
			Size = UDim2.new(0, 60, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			FontFace = Theme.FontNumber,
			TextColor3 = Theme.Yellow,
			Parent = row,
		})
		lines[i] = { name = name, score = score }
	end
	return function()
		for _, update in updates do
			update()
		end
		for i, line in lines do
			local entry = EventsWindow.race[i]
			line.name.Text = `{i}. {if entry then entry.name else "—"}`
			line.score.Text = if entry then `{entry.score}%` else ""
		end
	end
end

Kit.window("Events", "winEvents", Theme.Violet, { { id = "Events", title = "winEvents", icon = "Star", build = build } }, 900, 560)
return EventsWindow
