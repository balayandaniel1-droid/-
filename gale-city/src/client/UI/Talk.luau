--!strict
-- Mira speaks: her picture, a few words, one button. At every new task of the story.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent
local Format = require(ReplicatedStorage.Shared.Format)
local Story = require(ReplicatedStorage.Shared.Config.Story)
local Driver = require(Client.Drive.Driver)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Kit = require(script.Parent.Kit)

local Talk = {}
local root: Frame
local shown = 0

local function say(number: number)
	local current = Story[number]
	shown = number
	root:ClearAllChildren()
	if not current then
		return
	end
	local compact = Kit.compact
	local k = if compact then 1 else 1.35
	-- in the car the words do not cover the street: a small card at the top without a button
	local small = Driver.driving
	local width = math.min(if small then 430 * k else 560 * k, Kit.width - 40)
	local height = if small then 84 * k else 132 * k
	local card = Kit.frame({
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, if small then 0 else 1),
		Position = if small then UDim2.new(0.5, 30, 0, if compact then 62 else 90) else UDim2.new(0.5, 0, 1, -88 * k),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.06,
		corner = 14,
		stroke = { Theme.Black, 3 },
		Parent = root,
	})
	local face = height * 1.12
	Kit.icon("Mira", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, 0), Size = UDim2.fromOffset(face, face), ZIndex = 2, Parent = card })
	Kit.text(
		Locale.pick({ en = "Mira", ru = "Мира" }),
		17 * k,
		{ Name = "Name", Position = UDim2.fromOffset(face + 4, 6 * k), Size = UDim2.fromOffset(120, 20 * k), FontFace = Theme.FontHeavy, TextColor3 = Theme.Yellow, Parent = card }
	)
	Kit.text(Locale.pick(if small then current.text else current.say), (if small then 16 else 15) * k, {
		Name = "Say",
		Position = UDim2.fromOffset(face + 4, 27 * k),
		Size = UDim2.new(1, -face - 16, 0, (if small then 40 else 66) * k),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = card,
	})
	Kit.pop(card, 0.8)
	Sound.play("open", 1.2)
	local function close()
		if shown == number then
			root:ClearAllChildren()
		end
	end
	if small then
		task.delay(6, close)
	else
		Kit.amount(
			"Coin",
			"+" .. Format.number(current.coins),
			{ height = 24 * k, anchor = Vector2.new(0, 1), position = UDim2.new(0, face + 4, 1, -7 * k), color = Theme.Coin, parent = card }
		)
		Kit.button({
			name = "Ok",
			text = Locale.t("ok"),
			color = Theme.Lime,
			textSize = 16 * k,
			size = UDim2.fromOffset(120 * k, 32 * k),
			anchor = Vector2.new(1, 1),
			position = UDim2.new(1, -9, 1, -8),
			parent = card,
			onClick = close,
		})
	end
end

function Talk.start()
	root = Kit.frame({ Name = "Talk", Size = UDim2.fromScale(1, 1), Parent = Kit.screen("Talk", 12) })
	State.on("story", function(done)
		Sound.play("reward")
		Toast.coins(done.coins, Locale.t("storyDone"))
		task.wait(1.6)
		if State.data.story ~= shown then
			say(State.data.story)
		end
	end)
	Kit.windowChanged:connect(function(name)
		root.Visible = name == nil
	end)
	Kit.resized:connect(function()
		root:ClearAllChildren()
	end)
	-- getting into the car answers the card
	Driver.changed:connect(function()
		root:ClearAllChildren()
	end)
	say(State.data.story)
end

return Talk
