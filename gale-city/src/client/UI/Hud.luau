--!strict
-- Everything on the screen while playing: money, map, task, buttons on foot and in the car, order, alarm.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local City = require(ReplicatedStorage.Shared.City)
local Format = require(ReplicatedStorage.Shared.Format)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Story = require(ReplicatedStorage.Shared.Config.Story)
local Chase = require(Client.Drive.Chase)
local Driver = require(Client.Drive.Driver)
local Input = require(Client.Drive.Input)
local Jobs = require(Client.World.Jobs)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)
local Map = require(script.Parent.Map)
local Theme = require(script.Parent.Theme)
local Toast = require(script.Parent.Toast)
local Kit = require(script.Parent.Kit)

local Hud = {}
local CENTER = Enum.TextXAlignment.Center
local root: Frame
local build = 0
local shownCoins = 0

local function touch(): boolean
	return UserInputService.TouchEnabled
end

-- A button that works as long as a finger is on it.
local function pedal(name: string, text: string, color: Color3, size: UDim2, position: UDim2, parent: Instance, set: (boolean) -> ())
	local plate = Kit.plate({
		class = "TextButton",
		color = color,
		studs = 4,
		Name = name,
		AnchorPoint = Vector2.new(1, 1),
		Position = position,
		Size = size,
		BackgroundTransparency = 0.15,
		Parent = parent,
	})
	local face = plate.frame
	Kit.text(text, 21, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, ZIndex = 3, Parent = face })
	local finger: InputObject? = nil
	local scale = Kit.new("UIScale", { Parent = face })
	face.InputBegan:Connect(function(input: InputObject)
		if not finger and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			finger = input
			scale.Scale = 0.92
			set(true)
		end
	end)
	-- Lifted anywhere on the screen.
	local connection = UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == finger then
			finger = nil
			scale.Scale = 1
			set(false)
		end
	end)
	face.Destroying:Once(function()
		connection:Disconnect()
		set(false)
	end)
end

-- One pad with two halves: the thumb slides from left to right without being lifted.
local function wheel(parent: Instance, width: number, height: number, position: UDim2)
	local pad = Kit.new("TextButton", {
		Name = "Wheel",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = position,
		Size = UDim2.fromOffset(width, height),
		Parent = parent,
	})
	local halves = {}
	for i, turn in { -90, 90 } do
		local plate = Kit.plate({
			color = Theme.Dark,
			studs = 4,
			Name = if i == 1 then "Left" else "Right",
			AnchorPoint = Vector2.new(i - 1, 0),
			Position = UDim2.fromScale(i - 1, 0),
			Size = UDim2.new(0.5, -5, 1, 0),
			Parent = pad,
		})
		Kit.icon(
			"Up",
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(height * 0.62, height * 0.62),
				Rotation = turn,
				ZIndex = 3,
				Parent = plate.frame,
			}
		)
		halves[i] = plate
	end
	local finger: InputObject? = nil
	local function set(input: InputObject?)
		local left, right = false, false
		if input then
			left = input.Position.X < pad.AbsolutePosition.X + pad.AbsoluteSize.X / 2
			right = not left
		end
		if left ~= Input.touch.left then
			halves[1].paint(if left then Theme.Lime else Theme.Dark)
		end
		if right ~= Input.touch.right then
			halves[2].paint(if right then Theme.Lime else Theme.Dark)
		end
		Input.touch.left, Input.touch.right = left, right
	end
	pad.InputBegan:Connect(function(input: InputObject)
		if not finger and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			finger = input
			set(input)
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input: InputObject)
		if finger and (input == finger or (finger.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
			set(input)
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == finger then
			finger = nil
			set(nil)
		end
	end)
	pad.Destroying:Once(function()
		moved:Disconnect()
		ended:Disconnect()
	end)
end

local function create()
	build += 1
	local mine = build
	root:ClearAllChildren()
	local compact = Kit.compact
	local k = if compact then 1 else 1.3
	local top = Kit.topInset() + 4
	local layer = Kit.frame({ Name = "Layer", Size = UDim2.fromScale(1, 1), Parent = root })

	-- money and the two windows
	local coins, coinText = Kit.amount(
		"Coin",
		"0",
		{ name = "Coins", height = 34 * k, anchor = Vector2.new(1, 0), position = UDim2.new(1, -10, 0, if compact then 6 else 12), color = Theme.Coin, parent = layer }
	)
	coins.ZIndex = 2
	local menu = Kit.frame({
		Name = "Menu",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 48 * k),
		Size = UDim2.fromOffset(110 * k, 60 * k),
		Parent = layer,
	}, { Kit.list(true, 10, "Right") })
	Kit.tile({
		name = "Garage",
		icon = "Car",
		text = Locale.t("garage"),
		color = Theme.Orange,
		size = 46 * k,
		order = 1,
		textSize = 12 * k,
		parent = menu,
		onClick = function()
			Kit.open("Garage")
		end,
	})
	Kit.tile({
		name = "Settings",
		icon = "Gear",
		text = Locale.t("settings"),
		color = Theme.Blue,
		size = 46 * k,
		order = 2,
		textSize = 12 * k,
		parent = menu,
		onClick = function()
			Kit.open("Settings")
		end,
	})

	local mapSize = math.floor(if compact then 112 else 170)
	local map = Map.new(layer, mapSize, UDim2.fromOffset(10, top + 4), Vector2.zero)

	-- the task of Mira
	local task_ = Kit.frame({ Name = "Task", Position = UDim2.fromOffset(mapSize + 22, top + 4), Size = UDim2.fromOffset(250 * k, 44 * k), Parent = layer })
	Kit.icon("Flag", { Size = UDim2.fromOffset(30 * k, 30 * k), Parent = task_ })
	local taskText = Kit.text("", 15 * k, { Name = "Text", Position = UDim2.fromOffset(34 * k, 0), Size = UDim2.new(1, -34 * k, 0, 36 * k), TextWrapped = true, Parent = task_ })
	taskText.TextYAlignment = Enum.TextYAlignment.Top

	-- the order: where to, how far, time
	local order = Kit.frame({
		Name = "Order",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 30, 0, if compact then 6 else 14),
		Size = UDim2.fromOffset(330 * k, 52 * k),
		Visible = false,
		Parent = layer,
	})
	local goalText =
		Kit.text("", 21 * k, { Name = "Goal", Size = UDim2.new(1, 0, 0, 26 * k), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, TextColor3 = Theme.Yellow, Parent = order })
	local wayText = Kit.text("", 17 * k, { Name = "Way", Position = UDim2.fromOffset(0, 26 * k), Size = UDim2.new(1, 0, 0, 22 * k), TextXAlignment = CENTER, Parent = order })

	-- the alarm
	local alarm = Kit.frame({
		Name = "Alarm",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 30, 0, 62 * k),
		Size = UDim2.fromOffset(190 * k, 52 * k),
		Visible = false,
		Parent = layer,
	})
	local sirens = {}
	for i = 1, 3 do
		sirens[i] = Kit.icon("Siren", { Position = UDim2.new(0.5, (i - 2.5) * 34 * k + 17 * k - 15 * k, 0, 0), Size = UDim2.fromOffset(30 * k, 30 * k), Parent = alarm })
	end
	local _, setAlarm = Kit.bar({ position = UDim2.fromOffset(0, 33 * k), size = UDim2.new(1, 0, 0, 15 * k), color = Theme.Violet, textSize = 11 * k, parent = alarm })
	local hold = Kit.frame({
		Name = "Hold",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.fromOffset(200 * k, 20 * k),
		Visible = false,
		Parent = layer,
	})
	local _, setHold = Kit.bar({ size = UDim2.new(1, 0, 0, 20 * k), color = Theme.Red, textSize = 13 * k, parent = hold })

	-- on foot
	local foot = Kit.frame({ Name = "Foot", Size = UDim2.fromScale(1, 1), Parent = layer })
	local walk = Kit.button({
		name = "Walk",
		text = Locale.t("enter"),
		icon = "Door",
		color = Theme.Lime,
		textSize = 22 * k,
		size = UDim2.fromOffset(236 * k, 58 * k),
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -18),
		parent = foot,
		onClick = function()
			if Driver.near() then
				Driver.enter()
			else
				State.request("call")
			end
		end,
	})

	-- in the car
	local car = Kit.frame({ Name = "Drive", Size = UDim2.fromScale(1, 1), Visible = false, Parent = layer })
	if touch() then
		local side = 88 * k
		wheel(car, side * 2 + 14, side, UDim2.new(0, 12, 1, -14))
		pedal("Gas", Locale.t("gas"), Theme.Lime, UDim2.fromOffset(92 * k, 116 * k), UDim2.new(1, -12, 1, -14), car, function(on)
			Input.touch.gas = on
		end)
		pedal("Brake", Locale.t("brake"), Theme.Red, UDim2.fromOffset(92 * k, 78 * k), UDim2.new(1, -114 * k, 1, -14), car, function(on)
			Input.touch.brake = on
		end)
		pedal("Drift", Locale.t("drift"), Theme.Violet, UDim2.fromOffset(92 * k, 54 * k), UDim2.new(1, -114 * k, 1, -102 * k), car, function(on)
			Input.touch.drift = on
		end)
	end
	local exit = Kit.button({
		name = "Exit",
		text = Locale.t("exit"),
		icon = "Door",
		color = Theme.Dark,
		textSize = 14 * k,
		size = UDim2.fromOffset(92 * k, 32 * k),
		anchor = Vector2.new(1, 1),
		position = if touch() then UDim2.new(1, -12, 1, -140 * k) else UDim2.new(1, -12, 1, -14),
		parent = car,
		onClick = function()
			Driver.exit()
		end,
	})
	local speed = Kit.text(
		"0",
		40 * k,
		{
			Name = "Speed",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -22 * k),
			Size = UDim2.fromOffset(150 * k, 40 * k),
			TextXAlignment = CENTER,
			FontFace = Theme.FontNumber,
			outline = 3,
			Parent = car,
		}
	)
	Kit.text(
		Locale.t("kmh"),
		14 * k,
		{
			Name = "Unit",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8 * k),
			Size = UDim2.fromOffset(100 * k, 16 * k),
			TextXAlignment = CENTER,
			TextColor3 = Theme.Muted,
			Parent = car,
		}
	)
	local driftText = Kit.text(
		"",
		30 * k,
		{
			Name = "Points",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.36),
			Size = UDim2.fromOffset(300 * k, 34 * k),
			TextXAlignment = CENTER,
			FontFace = Theme.FontNumber,
			TextColor3 = Theme.Orange,
			outline = 3,
			Parent = car,
		}
	)
	local work = Kit.frame({
		Name = "Work",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -72 * k),
		Size = UDim2.fromOffset(310 * k, 44 * k),
		Parent = car,
	}, { Kit.list(true, 10, "Center") })
	local buttons = {}
	for i, kind in { "taxi", "courier" } do
		buttons[i] = Kit.button({
			name = kind,
			text = Locale.t(kind),
			icon = if kind == "taxi" then "Taxi" else "Box",
			color = if kind == "taxi" then Theme.Gold else Theme.Orange,
			textSize = 18 * k,
			size = UDim2.fromOffset(145 * k, 42 * k),
			order = i,
			parent = work,
			onClick = function()
				State.request("job", kind)
			end,
		})
	end
	local cancel = Kit.button({
		name = "Cancel",
		text = "X",
		color = Theme.Red,
		textSize = 17 * k,
		size = UDim2.fromOffset(32 * k, 30 * k),
		anchor = Vector2.new(0, 0),
		position = UDim2.new(1, 4, 0, 0),
		parent = order,
		onClick = function()
			State.request("cancel")
		end,
	})

	local function update()
		if mine ~= build or not State.data then
			return
		end
		local data = State.data
		if data.coins > shownCoins and shownCoins > 0 then
			Kit.pop(coins, 1.25)
			Sound.play("coin")
		end
		shownCoins = data.coins
		coinText.Text = Format.number(data.coins)
		local current = Story[data.story]
		taskText.Text = if current then Locale.pick(current.text) .. (if current.count > 1 then ` ({data.progress}/{current.count})` else "") else Locale.t("storyEnd")
		local driving = Driver.driving
		foot.Visible, car.Visible = not driving, driving
		local job = Jobs.current
		-- one thing at a time: the order and the patrol push the task aside
		task_.Visible = job == nil and not Chase.active()
		work.Visible = job == nil and not Chase.active()
		order.Visible = job ~= nil
		cancel.frame.Visible = driving
		if job and Jobs.goal then
			goalText.Text = Locale.t(`{job.stage}_{job.kind}`, Locale.pick(Jobs.goal.name))
			goalText.TextSize = Kit.fit(goalText.Text, 21 * k, 330 * k)
		end
	end
	Hud.update = update
	update()

	local near: boolean? = nil
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function()
		if mine ~= build then
			connection:Disconnect()
			return
		end
		if not Driver.driving then
			local now = Driver.near()
			if now ~= near then
				near = now
				walk:set({ text = Locale.t(if now then "enter" else "call"), icon = if now then "Door" else "Car", color = if now then Theme.Lime else Theme.Blue })
			end
			alarm.Visible, hold.Visible = false, false
		else
			speed.Text = tostring(math.floor(math.abs(Driver.body.speed) * GameConfig.KMH + 0.5))
			local points = math.floor(Driver.drift)
			driftText.Text = if points >= 25 then Locale.t("driftDone", points) else ""
			alarm.Visible = Chase.active()
			if Chase.active() then
				local wanted = Chase.wanted()
				for i, icon in sirens do
					icon.ImageColor3 = if i <= wanted then Theme.White else Color3.fromRGB(70, 74, 90)
					icon.ImageTransparency = if i <= wanted then 0 else 0.45
				end
				setAlarm(Chase.level / GameConfig.ALARM.max, if Chase.seen then "" else Locale.t("hide"))
			end
			hold.Visible = Chase.holding > 0.08
			if hold.Visible then
				setHold(Chase.holding, "!")
			end
		end
		local job = Jobs.current
		if job and Jobs.goal then
			local b = Driver.body
			local close = (b.x - Jobs.goal.x) ^ 2 + (b.z - Jobs.goal.z) ^ 2 < GameConfig.STOP_RADIUS ^ 2
			local text = if close then Locale.t("stopHere") else Locale.t("left", math.floor(Jobs.left / 3))
			if job.stage == "carry" then
				local rest = math.ceil(job.par - (os.clock() - Jobs.began))
				if not close then
					text ..= "   " .. (if rest > 0 then Format.clock(rest) else "0:00")
				end
				wayText.TextColor3 = if rest > 0 then Theme.White else Theme.Bad
			else
				wayText.TextColor3 = Theme.White
			end
			wayText.Text = text
		end
	end)
	map.ZIndex = 1
	exit.frame.ZIndex = 2
end

Hud.update = function() end

function Hud.start()
	-- inside its own frame: create() empties it, the scale of the screen stays
	root = Kit.frame({ Name = "Hud", Size = UDim2.fromScale(1, 1), Parent = Kit.screen("Hud", 5) })
	create()
	Kit.resized:connect(create)
	local language = Locale.language()
	State.changed:connect(function(fields)
		if fields.settings and Locale.language() ~= language then
			language = Locale.language()
			create()
			Kit.forget()
		end
		Hud.update()
	end)
	Jobs.changed:connect(function()
		Hud.update()
	end)
	Kit.windowChanged:connect(function(name)
		root.Visible = name == nil
		Hud.update()
	end)
	local function controls(driving: boolean)
		-- the stick and the jump button of Roblox would lie under our pedals
		GuiService.TouchControlsEnabled = not driving
		Hud.update()
	end
	Driver.changed:connect(controls)
	controls(Driver.driving)

	State.on("paid", function(info)
		Toast.coins(info.coins, Locale.t(if info.quick then "paidQuick" else "paid"))
		if info.kind == "taxi" and info.series > 1 then
			Toast.show(Locale.t("series", info.series), Theme.White, "Star")
		end
	end)
	Chase.began:connect(function()
		Toast.show(Locale.t("alarm"), Theme.Violet, "Siren")
		Hud.update()
	end)
	Chase.escaped:connect(function(coins)
		Toast.coins(coins, Locale.t("escaped"))
		Hud.update()
	end)
	Chase.caught:connect(function(info)
		Toast.show(Locale.t("caught", Format.number(info.fine)), Theme.Red, "Siren")
		if info.job then
			Toast.show(Locale.t("jobLost"), Theme.Red)
		end
		Hud.update()
	end)
	Chase.flash:connect(function()
		Toast.show(Locale.t("camera"), Theme.Yellow)
		local white = Kit.cover({ Name = "Flash", BackgroundColor3 = Theme.White, BackgroundTransparency = 0.35, Parent = root })
		Kit.tween(white, 0.35, { BackgroundTransparency = 1 })
		task.delay(0.4, function()
			white:Destroy()
		end)
	end)
	Driver.style:connect(function(kind, points, coins)
		Toast.coins(coins, if kind == "jump" then Locale.t("jumpDone") else Locale.t("driftDone", points))
	end)
	UserInputService.InputBegan:Connect(function(input, taken)
		if taken then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.F or key == Enum.KeyCode.ButtonY then
			if Driver.driving then
				Driver.exit()
			elseif Driver.near() then
				Driver.enter()
			end
		end
	end)
	-- unused stops are named on the signs only
	assert(#City.stops > 0 and Players.LocalPlayer)
end

return Hud
