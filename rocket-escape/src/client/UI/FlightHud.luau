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
	Hud.hide(false)
	Kit.blur(false)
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
	local number = Kit.text("", if compact then 130 else 210, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(900, 220),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = Theme.Yellow,
		outline = if compact then 5 else 8,
		Parent = parent,
	})
	-- The marker runs to the middle of the scale; lift-off is exactly there.
	local scale = Kit.well({
		Name = "Timing",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -90 else -136),
		Size = UDim2.fromOffset(if compact then 340 else 480, if compact then 24 else 34),
		stroke = { Theme.Black, 3 },
		Parent = parent,
	})
	local span = 1.6 -- seconds from the edge to the middle
	for _, zone in { { GameConfig.GOOD_WINDOW, Theme.Gold }, { GameConfig.PERFECT_WINDOW, Theme.Lime } } :: { { any } } do
		local skin = Theme.skin(zone[2])
		Kit.frame({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromScale(zone[1] / span, 1),
			gradient = { skin.edge, skin.bottom },
			Parent = scale,
		})
	end
	local marker = Kit.frame({
		Name = "Marker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(0, 9, 1, 14),
		BackgroundColor3 = Theme.White,
		corner = 4,
		stroke = { Theme.Black, 2.5 },
		ZIndex = 3,
		Parent = scale,
	})
	local button = Kit.button({
		name = "Start",
		text = Locale.t("ignite"),
		icon = "Flame",
		color = Theme.Red,
		textSize = if compact then 28 else 42,
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, if compact then -14 else -32),
		size = UDim2.fromOffset(if compact then 290 else 420, if compact then 60 else 88),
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
				number.TextSize = if compact then 74 else 120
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
			number.TextSize = if compact then 74 else 120
			number.TextColor3 = if quality == 1 then Theme.Good elseif good then Theme.Yellow else Theme.White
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
	orb = { "pickOrb", Theme.Good },
	booster = { "pickBooster", Theme.Orange },
	cloud = { "pickCloud", Theme.Coin },
	gem = { "pickGem", Theme.Gem },
	artifact = { "pickArtifact", Theme.Pink },
	rock = { "pickRock", Theme.Bad },
}
local floaters: Frame? = nil

local function instruments()
	local parent = reset()
	if not parent then
		return
	end
	local compact = Kit.compact
	local info = Flight.info
	-- Centre: distance and fuel.
	local distance = Kit.text("", if compact then 44 else 64, {
		Name = "Distance",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if compact then 4 else 10),
		Size = UDim2.fromOffset(420, if compact then 46 else 66),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		Parent = parent,
	})
	local width, height = if compact then 240 else 360, if compact then 21 else 30
	local fuelBar, setFuel = Kit.bar({
		name = "Fuel",
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0, if compact then 53 else 80),
		size = UDim2.fromOffset(width, height),
		color = Theme.Lime,
		textSize = if compact then 15 else 21,
		parent = parent,
	})
	Kit.icon("Fuel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(height * 1.8, height * 1.8),
		ZIndex = 3,
		Parent = fuelBar,
	})
	-- Left: height, speed, shield. Right: what has been earned. Icons and numbers, no panels.
	local top = Kit.topInset() + (if compact then 6 else 24)
	local size, textSize = if compact then 31 else 44, if compact then 21 else 30
	local function column(name: string, right: boolean): Frame
		return Kit.frame({
			Name = name,
			AnchorPoint = Vector2.new(if right then 1 else 0, 0),
			Position = UDim2.new(if right then 1 else 0, if right then -14 else 14, 0, top),
			Size = UDim2.fromOffset(220, 200),
			Parent = parent,
		}, { Kit.list(false, if compact then 4 else 8, if right then "Right" else "Left") })
	end
	local left, right = column("Left", false), column("Right", true)
	local function amount(name: string, icon: string, color: Color3?, order: number, side: Frame): (Frame, TextLabel)
		return Kit.amount(icon, "0", { name = name, height = size, textSize = textSize, color = color, order = order, parent = side })
	end
	local _, altitude = amount("Altitude", "Peak", nil, 1, left)
	local _, speed = amount("Speed", "Gauge", nil, 2, left)
	local shieldRow, shield = amount("Shield", "Shield", Theme.Sky, 3, left)
	shieldRow.Visible = info.stats.shield > 0
	local coinRow, coins = amount("Coins", "Coin", Theme.Coin, 1, right)
	local ringRow, rings = amount("Rings", "Ring", Theme.Sky, 2, right)
	local gemRow, gems = amount("Gems", "Gem", Theme.Gem, 3, right)
	gemRow.Visible = false
	local land = Kit.button({
		name = "Land",
		text = Locale.t("land"),
		icon = "Down",
		color = Theme.Red,
		textSize = if compact then 17 else 24,
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -14, 1, -16),
		size = UDim2.fromOffset(if compact then 122 else 176, if compact then 44 else 62),
		parent = parent,
		onClick = Flight.land,
	})
	floaters = Kit.frame({ Name = "Floaters", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(600, 60), Parent = parent })
	local others = Kit.frame(
		{ Name = "Pilots", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -18), Size = UDim2.fromOffset(220, 150), Parent = parent },
		{ Kit.list(false, 3, "Left", "Bottom") }
	)
	-- Ring and stick under the finger.
	local pad = Kit.frame({
		Name = "Stick",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(124, 124),
		BackgroundColor3 = Theme.Black,
		BackgroundTransparency = 0.6,
		Visible = false,
		corner = 62,
		stroke = { Theme.White, 3 },
		Parent = parent,
	})
	local knob = Kit.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(56, 56),
		gradient = { Theme.White, Theme.Grey },
		corner = 28,
		stroke = { Theme.Black, 3 },
		Parent = pad,
	})
	local touch = UserInputService.TouchEnabled
	local hint = Kit.frame({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -24 else -40),
		Size = UDim2.fromOffset(600, if compact then 40 else 56),
		Visible = State.data ~= nil and State.data.stats.launches < 3,
		Parent = parent,
	}, { Kit.list(true, 8, "Center") })
	Kit.icon(if touch then "Hand" else "Stick", { Size = UDim2.fromOffset(if compact then 44 else 60, if compact then 44 else 60), LayoutOrder = 1, Parent = hint })
	Kit.text(Locale.t(if touch then "steerTouch" else "steerKeys"), if compact then 23 else 32, {
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Theme.FontHeavy,
		LayoutOrder = 2,
		Parent = hint,
	})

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
		setFuel(
			share,
			if sim.fuel > 0 then `{math.ceil(share * 100)}%` else Locale.t("noFuel"),
			if sim.boost > 0 then Theme.Gold elseif share < 0.25 then Theme.Red else Theme.Lime
		)
		shield.Text = tostring(sim.shield)
		local reward = FlightModel.reward(sim, if world then world.coins else 1)
		coins.Text = Format.number(reward.coins)
		if sim.coins > lastCoins then
			lastCoins = sim.coins
			Kit.pop(coinRow, 1.15)
		end
		local count = sim.count.ring or 0
		rings.Text = `{count}  +{math.floor(FlightModel.ringBonus(sim) * 100 + 0.5)}%`
		if count > lastRings then
			lastRings = count
			Kit.pop(ringRow, 1.25)
		end
		if sim.gems > 0 then
			gemRow.Visible = true
			gems.Text = tostring(sim.gems)
		end
		local at, drag = Controls.touchPoint()
		pad.Visible = at ~= nil
		if at then
			-- The finger is measured from the corner of the screen, the frame from the corner of the safe area.
			local corner = parent.AbsolutePosition
			pad.Position = UDim2.fromOffset((at.X - corner.X) / Kit.scale, (at.Y - corner.Y) / Kit.scale)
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
					Kit.text(`{who.DisplayName}  {Format.distance(pilot.m)}`, if compact then 15 else 21, { FontFace = Theme.FontNumber, LayoutOrder = order, Parent = others })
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
	local label = Kit.text(Locale.t(if absorbed then "pickShield" else entry[1]), if Kit.compact then 34 else 50, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = if absorbed then Theme.Sky else entry[2],
		Parent = parent,
	})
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
local CONFETTI = { Theme.Lime, Theme.Blue, Theme.Gold, Theme.Pink, Theme.Violet, Theme.Red }
local function confetti(parent: Instance)
	for i = 1, 36 do
		local x = math.random()
		local piece = Kit.frame({
			Name = "Confetti",
			Position = UDim2.new(x, 0, 0, -20),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(12, 20)),
			Rotation = math.random(0, 360),
			BackgroundColor3 = CONFETTI[i % #CONFETTI + 1],
			stroke = { Theme.Black, 1.5 },
			ZIndex = 4,
			Parent = parent,
		})
		local seconds = 1.4 + math.random() * 1.6
		Kit.tween(piece, seconds, { Position = UDim2.new(x + (math.random() - 0.5) * 0.2, 0, 1, 30), Rotation = math.random(-720, 720) }, Enum.EasingStyle.Linear)
		task.delay(seconds, function()
			piece:Destroy()
		end)
	end
end

function FlightHud.results(result: any)
	local parent = reset()
	if not parent then
		return
	end
	Overlay.flash(0)
	Hud.hide(true)
	Kit.blur(true)
	local compact = Kit.compact
	local shade = Kit.cover({ Name = "Results", BackgroundColor3 = Theme.Black, BackgroundTransparency = 0.55, AutoButtonColor = false, Text = "", Parent = parent })
	-- Below the buttons of Roblox.
	local top = Kit.topInset() + 4
	local height = math.min(Kit.height - top - 8, if compact then 360 else 500)
	local box, _, body = Kit.box({
		title = Locale.t(if result.record then "newRecord" else "flightDone"),
		color = if result.record then Theme.Gold else Theme.Lime,
		align = CENTER,
		size = UDim2.fromOffset(if compact then 560 else 760, height),
		position = UDim2.new(0.5, 0, 0.5, if compact then top - (Kit.height - height) / 2 else 0),
		parent = shade,
	})
	local distance = Kit.text("", if compact then 56 else 78, {
		Name = "Distance",
		Position = UDim2.fromOffset(0, -4),
		Size = UDim2.new(1, 0, 0, if compact then 58 else 80),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = Theme.Yellow,
		Parent = body,
	})
	Kit.text(Locale.t("resultLine", Format.clock(result.time), result.rings, result.coins), if compact then 15 else 21, {
		Position = UDim2.fromOffset(0, if compact then 53 else 76),
		Size = UDim2.new(1, 0, 0, if compact then 19 else 26),
		TextXAlignment = CENTER,
		Parent = body,
	})
	-- How much is left to the next world.
	local y = if compact then 78 else 110
	for _, world in Worlds.List do
		if not State.data.worlds[world.id] then
			local size = if compact then 38 else 54
			local best = math.max(State.data.stats.bestDistance, result.distance)
			local bar, set = Kit.bar({
				position = UDim2.fromOffset(size + 30, y + (if compact then 7 else 10)),
				size = UDim2.new(1, -size * 2 - 40, 0, if compact then 21 else 30),
				color = Theme.Blue,
				textSize = if compact then 15 else 20,
				parent = body,
			})
			Kit.icon(world.planet, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -size / 2, 0.5, 0), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = bar })
			Kit.icon("Rocket", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, size / 3, 0.5, 0), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = bar })
			set(best / math.max(world.distance, 1), `{Locale.pick(world.name)}: {Format.distance(math.min(best, world.distance))} / {Format.distance(world.distance)}`)
			break
		end
	end
	-- The rewards count up one after another.
	local bottom = if compact then 52 else 72
	local start = y + (if compact then 42 else 62)
	local row = Kit.frame(
		{ Name = "Rewards", Position = UDim2.fromOffset(0, start), Size = UDim2.new(1, 0, 1, -start - bottom - 10), Parent = body },
		{ Kit.list(true, 12, "Center") }
	)
	local counters = {}
	for order, currency in Parts.Order do
		local amount = result.reward[currency] or 0
		if amount > 0 or currency == "coins" then
			local currencyInfo = Parts.Currency[currency]
			local card = Kit.card({
				color = ({ Theme.Gold, Theme.Blue, Theme.Lime })[order],
				Name = currency,
				Size = UDim2.new(1 / 3, -8, 1, 0),
				LayoutOrder = order,
				Parent = row,
			}).frame
			Kit.icon(currencyInfo.icon, { Position = UDim2.fromScale(0, 0.03), Size = UDim2.fromScale(1, 0.76), Parent = card })
			local label = Kit.text("0", if compact then 28 else 42, {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, if compact then 32 else 48),
				TextXAlignment = CENTER,
				FontFace = Theme.FontNumber,
				ZIndex = 2,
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
	Kit.button({
		name = "Close",
		text = Locale.t("collect"),
		icon = "Check",
		color = Theme.Lime,
		textSize = if compact then 25 else 34,
		anchor = Vector2.new(0, 1),
		position = UDim2.fromScale(0, 1),
		size = UDim2.new(0.5, -6, 0, bottom),
		parent = body,
		onClick = close,
	})
	Kit.button({
		name = "Again",
		text = Locale.t("again"),
		icon = "Rocket",
		color = Theme.Orange,
		textSize = if compact then 25 else 34,
		anchor = Vector2.new(1, 1),
		position = UDim2.fromScale(1, 1),
		size = UDim2.new(0.5, -6, 0, bottom),
		parent = body,
		onClick = function()
			close()
			Hud.launch()
		end,
	})
	Kit.pop(box, 0.75)
	Sound.play(if result.record then "rare" else "reward")
	if result.record and Settings.effects() then
		confetti(shade)
	end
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
				counter.label.Text = "+" .. Format.number(counter.amount * k)
				RunService.Heartbeat:Wait()
			until k >= 1 or closed
		end
	end)
end

function FlightHud.start()
	root = Kit.screen("Flight", 15)
	-- The cloud between the sky and space, and the one on the way home: below all the buttons.
	local veil = Kit.cover({ Name = "Cloud", BackgroundColor3 = Theme.White, BackgroundTransparency = 1, Parent = Kit.screen("Veil", 5) })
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
