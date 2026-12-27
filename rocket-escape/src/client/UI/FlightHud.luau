--!strict
-- Interface of a flight: countdown with the timing button, instruments, landing, results.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local FlightModel = require(Shared.FlightModel)
local Format = require(Shared.Format)
local GameConfig = require(Shared.Config.GameConfig)
local Worlds = require(Shared.Config.Worlds)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Signal = require(Client.Core.Signal)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Settings = require(Client.Core.Settings)
local Flight = require(Client.Flight.Flight)
local Controls = require(Client.Flight.Controls)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Overlay = require(script.Parent.Overlay)
local Hud = require(script.Parent.Hud)

local FlightHud = { closed = Signal.new() } -- results are closed
local root: Frame? = nil
local content: Frame? = nil
local step: ((number) -> ())? = nil
local pilots: { { user: number, m: number } } = {}

local CENTER = Enum.TextXAlignment.Center
local ALTITUDE = 0.87 -- the rocket climbs at 60 degrees

local function reset(): Frame?
	step = nil
	if content then
		content:Destroy()
		content = nil
	end
	if root then
		content = Kit.frame({ Name = "Content", Size = UDim2.fromScale(1, 1), Parent = root })
	end
	return content
end

---------------------------------------------------------------- countdown
local function countdown()
	local parent = reset()
	if not parent then
		return
	end
	local compact = Kit.compact
	local info = Flight.info
	local number = Kit.text("", if compact then 90 else 150, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.26),
		Size = UDim2.fromOffset(700, 190),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.White,
		outline = 6,
		Parent = parent,
	})
	-- The marker runs to the middle of the scale; lift-off is exactly there.
	local width = if compact then 360 else 480
	local scale = Kit.frame({
		Name = "Timing",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -92 else -140),
		Size = UDim2.fromOffset(width, if compact then 22 else 28),
		BackgroundColor3 = Theme.Ink,
		corner = 14,
		stroke = { Theme.White, 3 },
		Parent = parent,
	})
	local span = 1.6 -- seconds from the edge to the middle
	for _, zone in { { GameConfig.GOOD_WINDOW, Theme.Gold }, { GameConfig.PERFECT_WINDOW, Theme.Green } } :: { { any } } do
		Kit.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(zone[1] / span, 1), BackgroundColor3 = zone[2], Parent = scale })
	end
	local marker = Kit.frame({
		Name = "Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 8, 1, 14),
		BackgroundColor3 = Theme.White,
		corner = 4,
		stroke = { Theme.Ink, 2 },
		ZIndex = 3,
		Parent = scale,
	})
	local button = Kit.button({
		name = "Start",
		text = Locale.t("ignite"),
		color = Theme.Orange,
		textSize = if compact then 24 else 32,
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, if compact then -14 else -34),
		size = UDim2.fromOffset(if compact then 260 else 320, if compact then 62 else 84),
		parent = parent,
		onClick = Flight.press,
	})
	local last, pressed, answered = 99, false, false
	step = function()
		local t = Workspace:GetServerTimeNow() - info.liftoff
		local value = math.ceil(-t)
		if value ~= last then
			last = value
			if value >= 1 and value <= 3 then
				number.Text = tostring(value)
				Sound.play("beep")
				Kit.pop(number, 1.6)
			elseif value == 0 then
				number.Text = Locale.t("liftoff")
				Kit.pop(number, 1.6)
			end
		end
		if t > 1 then
			number.Visible = false
		end
		if not pressed then
			marker.Position = UDim2.fromScale(math.clamp(0.5 + t / span / 2, 0, 1), 0.5)
			if Flight.pressed then
				pressed = true
				button.frame.Visible = false
			elseif t > GameConfig.GOOD_WINDOW then
				scale.Visible = false
				button.frame.Visible = false
			end
		end
		local quality = Flight.quality
		if quality and not answered then
			answered = true
			local good = quality > 0
			number.Visible = true
			number.Text = Locale.t(if quality == 1 then "perfect" elseif good then "good" else "early")
			number.TextSize = if compact then 54 else 84
			number.TextColor3 = if quality == 1 then Theme.Gold elseif good then Theme.Sky else Theme.White
			Kit.pop(number, 1.4)
			Sound.play(if good then "reward" else "click")
			task.delay(1.1, function()
				scale.Visible = false
				number.Visible = false
			end)
		end
		local stage = Flight.stage
		Overlay.flash(if stage then stage.flash else 0)
	end
end

---------------------------------------------------------------- flight
local PICK_TEXT: { [string]: { any } } = {
	ring = { "pickRing", Theme.Sky },
	orb = { "pickOrb", Theme.Green },
	booster = { "pickBooster", Theme.Orange },
	cloud = { "pickCloud", Theme.Gold },
	gem = { "pickGem", Theme.Gem },
	artifact = { "pickArtifact", Theme.Violet },
	rock = { "pickRock", Theme.Red },
}
local floaters: Frame? = nil

local function instruments()
	local parent = reset()
	if not parent then
		return
	end
	local compact = Kit.compact
	local info = Flight.info
	local top = if compact then 8 else 16
	-- Centre: distance and fuel.
	local distance = Kit.text("0 m", if compact then 34 else 48, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top - 4),
		Size = UDim2.fromOffset(420, if compact then 40 else 56),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.White,
		outline = 3,
		Parent = parent,
	})
	local fuelBar, setFuel = Kit.bar({
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0, top + (if compact then 40 else 56)),
		size = UDim2.fromOffset(if compact then 260 else 360, if compact then 20 else 26),
		back = Theme.Ink,
		color = Theme.Green,
		textSize = if compact then 12 else 15,
		parent = parent,
	})
	local fill = fuelBar:FindFirstChild("Fill") :: Frame
	-- Left: height, speed, time.
	local left = Kit.frame(
		{ Name = "Left", Position = UDim2.fromOffset(16, Kit.topInset() + 8), Size = UDim2.fromOffset(200, 130), Parent = parent },
		{ Kit.list(false, if compact then 4 else 7) }
	)
	local function row(order: number, key: string, icon: string): TextLabel
		local frame = Kit.frame({
			Name = key,
			Size = UDim2.fromOffset(if compact then 148 else 190, if compact then 28 else 36),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.25,
			corner = 10,
			LayoutOrder = order,
			Parent = left,
		})
		Kit.icon(icon, { Size = UDim2.fromOffset(if compact then 24 else 32, if compact then 24 else 32), Position = UDim2.fromOffset(4, 2), Parent = frame })
		return Kit.text(
			"",
			if compact then 15 else 19,
			{ Position = UDim2.fromOffset(if compact then 34 else 44, 0), Size = UDim2.new(1, -48, 1, 0), TextColor3 = Theme.White, Parent = frame }
		)
	end
	local altitude = row(1, "Altitude", "FloatingIsland")
	local speed = row(2, "Speed", "SpaceRing")
	local shield = if info.stats.shield > 0 then row(3, "Shield", "HoloGlobe") else nil
	-- Right: what has been earned.
	local right = Kit.frame(
		{ Name = "Right", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, Kit.topInset() + 8), Size = UDim2.fromOffset(200, 170), Parent = parent },
		{ Kit.list(false, if compact then 4 else 7, "Right") }
	)
	local height = if compact then 28 else 36
	local coinPill, coins = Kit.pill("Coin", "0", { height = height, order = 1, parent = right })
	local ringPill, rings = Kit.pill("SpaceRing", "0", { height = height, order = 2, parent = right })
	local gemPill, gems = Kit.pill("Gem", "0", { height = height, order = 3, parent = right })
	gemPill.Visible = false
	local land = Kit.button({
		text = Locale.t("land"),
		color = Theme.Red,
		textSize = if compact then 15 else 18,
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -18, 1, -18),
		size = UDim2.fromOffset(if compact then 120 else 150, if compact then 44 else 52),
		parent = parent,
		onClick = Flight.land,
	})
	floaters = Kit.frame({ Name = "Floaters", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(500, 60), Parent = parent })
	local others = Kit.frame(
		{ Name = "Pilots", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -18), Size = UDim2.fromOffset(200, 150), Parent = parent },
		{ Kit.list(false, 3, "Left", "Bottom") }
	)
	-- Ring and stick under the finger.
	local pad = Kit.frame({
		Name = "Stick",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(120, 120),
		BackgroundColor3 = Theme.White,
		BackgroundTransparency = 0.8,
		Visible = false,
		corner = 60,
		Parent = parent,
	})
	local knob =
		Kit.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(54, 54), BackgroundColor3 = Theme.White, BackgroundTransparency = 0.3, corner = 27, Parent = pad })
	local hint = Kit.text(Locale.t(if UserInputService.TouchEnabled then "steerTouch" else "steerKeys"), if compact then 17 else 22, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -30),
		Size = UDim2.fromOffset(600, 34),
		TextXAlignment = CENTER,
		TextColor3 = Theme.White,
		outline = 2,
		Parent = parent,
	})
	hint.Visible = State.data ~= nil and State.data.stats.launches < 3

	local world = Worlds.ById[info.world]
	local started = os.clock()
	local shownPilots = pilots
	pilots = {}
	local lastCoins, lastRings = 0, 0
	step = function()
		local sim = Flight.sim
		if not sim then
			return
		end
		distance.Text = Format.distance(sim.m)
		altitude.Text = Format.distance(sim.m * ALTITUDE)
		speed.Text = Format.speed(sim.v)
		local share = sim.fuel / info.stats.fuel
		setFuel(share, if sim.fuel > 0 then `{math.ceil(share * 100)}%` else Locale.t("noFuel"))
		fill.BackgroundColor3 = if sim.boost > 0 then Theme.Orange elseif share < 0.25 then Theme.Red else Theme.Green
		if shield then
			shield.Text = tostring(sim.shield)
		end
		local reward = FlightModel.reward(sim, if world then world.coins else 1)
		coins.Text = Format.number(reward.coins)
		if sim.coins > lastCoins then
			lastCoins = sim.coins
			Kit.pop(coinPill, 1.12)
		end
		local count = sim.count.ring or 0
		rings.Text = `{count}  +{math.floor(FlightModel.ringBonus(sim) * 100 + 0.5)}%`
		if count > lastRings then
			lastRings = count
			Kit.pop(ringPill, 1.2)
		end
		if sim.gems > 0 then
			gemPill.Visible = true
			gems.Text = tostring(sim.gems)
		end
		local at, drag = Controls.touchPoint()
		pad.Visible = at ~= nil
		if at then
			pad.Position = UDim2.fromOffset(at.X / Kit.scale, at.Y / Kit.scale)
			knob.Position = UDim2.fromScale(0.5 + drag.X * 0.45, 0.5 - drag.Y * 0.45)
		end
		if hint.Visible and os.clock() - started > 6 then
			hint.Visible = false
		end
		if Flight.phase == "landing" then
			land.frame.Visible = false
		end
		if pilots ~= shownPilots then
			shownPilots = pilots
			for _, child in others:GetChildren() do
				if child:IsA("TextLabel") then
					child:Destroy()
				end
			end
			for order, pilot in pilots do
				local who = Players:GetPlayerByUserId(pilot.user)
				if who and who ~= Players.LocalPlayer and order <= 6 then
					Kit.text(
						`{who.DisplayName}  {Format.distance(pilot.m)}`,
						if compact then 13 else 16,
						{ TextColor3 = Theme.White, outline = 1.5, LayoutOrder = order, Parent = others }
					)
				end
			end
		end
	end
end

local function float(kind: string, absorbed: boolean)
	local entry = PICK_TEXT[kind]
	local parent = floaters
	if not entry or not parent or not parent.Parent then
		return
	end
	local label = Kit.text(
		Locale.t(if absorbed then "pickShield" else entry[1]),
		if Kit.compact then 24 else 34,
		{ Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, TextColor3 = if absorbed then Theme.Sky else entry[2], outline = 3, Parent = parent }
	)
	Kit.pop(label, 1.5)
	Kit.tween(label, 0.8, { Position = UDim2.fromOffset(0, -70) })
	task.delay(0.55, function()
		Kit.tween(label, 0.25, { TextTransparency = 1 })
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			Kit.tween(stroke, 0.25, { Transparency = 1 })
		end
		task.wait(0.27)
		label:Destroy()
	end)
	if kind == "rock" and not absorbed and Settings.effects() then
		Overlay.flash(0.4, Theme.Red, 0.5)
	end
end

---------------------------------------------------------------- results
function FlightHud.results(result: any)
	local parent = reset()
	if not parent then
		return
	end
	Overlay.flash(0)
	local compact = Kit.compact
	local shade = Kit.new(
		"TextButton",
		{ Name = "Results", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.5, AutoButtonColor = false, Text = "", Parent = parent }
	)
	local width, height = if compact then 470 else 540, if compact then 350 else 440
	local box = Kit.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.Panel,
		corner = 22,
		stroke = { Theme.Ink, 4 },
		Parent = shade,
	})
	local head = if compact then 50 else 64
	local header = Kit.frame({ Size = UDim2.new(1, 0, 0, head), BackgroundColor3 = if result.record then Theme.Orange else Theme.Blue, corner = 19, Parent = box })
	Kit.frame({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), BackgroundColor3 = header.BackgroundColor3, Parent = header })
	Kit.text(
		Locale.t(if result.record then "newRecord" else "flightDone"),
		if compact then 26 else 32,
		{ Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, TextColor3 = Theme.White, outline = 2.5, ZIndex = 2, Parent = header }
	)
	local distance = Kit.text(
		"0 m",
		if compact then 46 else 62,
		{ Position = UDim2.fromOffset(0, head + 6), Size = UDim2.new(1, 0, 0, if compact then 54 else 74), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, Parent = box }
	)
	Kit.text(
		Locale.t("resultLine", Format.clock(result.time), result.rings, result.coins),
		if compact then 14 else 17,
		{ Position = UDim2.fromOffset(0, head + (if compact then 60 else 82)), Size = UDim2.new(1, 0, 0, 22), TextXAlignment = CENTER, TextColor3 = Theme.Muted, Parent = box }
	)
	-- The three rewards count up one after another.
	local row = Kit.frame(
		{ Position = UDim2.fromOffset(20, head + (if compact then 90 else 122)), Size = UDim2.new(1, -40, 0, if compact then 92 else 122), Parent = box },
		{ Kit.list(true, 12, "Center") }
	)
	local counters = {}
	for order, currency in Parts.Order do
		local amount = result.reward[currency] or 0
		if amount > 0 or currency == "coins" then
			local card = Kit.frame({ Name = currency, Size = UDim2.new(1 / 3, -8, 1, 0), BackgroundColor3 = Theme.Card, corner = 14, LayoutOrder = order, Parent = row })
			Kit.icon(Parts.Currency[currency].icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(1, 0, 1, -40), Parent = card })
			local label = Kit.text("0", if compact then 20 else 26, {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, -5),
				Size = UDim2.new(1, 0, 0, 32),
				TextXAlignment = CENTER,
				FontFace = Theme.FontHeavy,
				Parent = card,
			})
			table.insert(counters, { card = card, label = label, amount = amount })
		end
	end
	local closed = false
	local function close()
		if not closed then
			closed = true
			reset()
			FlightHud.closed:fire()
		end
	end
	local bottom = if compact then 54 else 66
	Kit.button({
		name = "Close",
		text = Locale.t("collect"),
		color = Theme.Green,
		textSize = if compact then 19 else 24,
		position = UDim2.new(0, 20, 1, -bottom - 14),
		size = UDim2.new(0.5, -26, 0, bottom),
		parent = box,
		onClick = close,
	})
	Kit.button({
		name = "Again",
		text = Locale.t("again"),
		icon = "StarterRocket",
		color = Theme.Orange,
		textSize = if compact then 19 else 24,
		position = UDim2.new(0.5, 6, 1, -bottom - 14),
		size = UDim2.new(0.5, -26, 0, bottom),
		parent = box,
		onClick = function()
			close()
			Hud.launch()
		end,
	})
	Kit.pop(box, 0.75)
	Sound.play(if result.record then "rare" else "reward")
	task.spawn(function()
		local began = os.clock()
		while not closed do
			local k = math.min((os.clock() - began) / 0.9, 1)
			distance.Text = Format.distance(result.distance * (1 - (1 - k) ^ 3))
			if k >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		for _, counter in counters do
			if closed then
				return
			end
			began = os.clock()
			Sound.play("coin")
			Kit.pop(counter.card, 1.12)
			repeat
				local k = math.min((os.clock() - began) / 0.45, 1)
				counter.label.Text = Format.number(counter.amount * k)
				RunService.Heartbeat:Wait()
			until k >= 1 or closed
		end
	end)
end

function FlightHud.start()
	root = Kit.screen("Flight", 15)
	-- The cloud between the sky and space, and the one on the way home: below all the buttons.
	local veil = Kit.frame({ Name = "Cloud", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.White, BackgroundTransparency = 1, Parent = Kit.screen("Veil", 5) })
	Flight.changed:connect(function(phase)
		if phase == "countdown" then
			countdown()
		elseif phase == "flight" then
			instruments()
		elseif phase == "idle" then
			Overlay.flash(0)
			reset()
		end
	end)
	Flight.picked:connect(float)
	Flight.finished:connect(FlightHud.results)
	State.on("pilots", function(list)
		pilots = list
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
			Flight.press()
		end
	end)
	RunService.PreRender:Connect(function(dt)
		if veil.BackgroundTransparency ~= 1 - Flight.veil then
			veil.BackgroundTransparency = 1 - Flight.veil
			veil.BackgroundColor3 = Flight.veilColor
		end
		if step then
			step(dt)
		end
	end)
end

return FlightHud
