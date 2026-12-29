--!strict
-- Interface of a flight: countdown, height and levels on the way up, results with the egg.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local FlightModel = require(Shared.FlightModel)
local Format = require(Shared.Format)
local GameConfig = require(Shared.Config.GameConfig)
local Eggs = require(Shared.Config.Eggs)
local Worlds = require(Shared.Config.Worlds)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Signal = require(Client.Core.Signal)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Settings = require(Client.Core.Settings)
local Flight = require(Client.Flight.Flight)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenes = require(Client.Story.Scenes)
local Overlay = require(script.Parent.Overlay)
local Hud = require(script.Parent.Hud)

local FlightHud = { closed = Signal.new() } -- results are closed
local root: Frame? = nil
local content: Frame? = nil
local step: ((number) -> ())? = nil -- every frame
local onEgg: ((Eggs.Egg) -> ())? = nil -- a ring is passed

local CENTER = Enum.TextXAlignment.Center

local function reset(): Frame?
	step, onEgg = nil, nil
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
	-- What this flight is for: the next egg.
	local best = State.data.stats.bestDistance
	local egg = Eggs.List[Eggs.at(best).index + 1]
	local size = if compact then 62 else 90
	local goal = Kit.frame({
		Name = "Goal",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -18 else -40),
		Size = UDim2.fromOffset(700, size),
		Parent = parent,
	}, { Kit.list(true, 8, "Center") })
	if best > 0 and egg then
		Kit.icon(egg.model, { Size = UDim2.fromOffset(size, size), LayoutOrder = 1, Parent = goal }, { silhouette = true })
		local lines = Kit.frame({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = goal }, { Kit.list(false, 0, "Left", "Center") })
		for order, line in { Locale.t("goalEgg", Format.distance(egg.from)), Locale.t("yourRecord", Format.distance(best)) } do
			local textSize = (if compact then 24 else 34) - (order - 1) * (if compact then 6 else 9)
			Kit.text(line, textSize, {
				Size = UDim2.fromOffset(0, math.ceil(textSize * 1.2)),
				AutomaticSize = Enum.AutomaticSize.X,
				FontFace = Theme.FontHeavy,
				TextColor3 = if order == 1 then Theme.White else Theme.Yellow,
				LayoutOrder = order,
				Parent = lines,
			})
		end
	else
		Kit.text(Locale.t("justWatch"), if compact then 26 else 38, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			Parent = goal,
		})
	end
	local last = 99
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
		if t > 1.1 then
			number.Visible = false
			goal.Visible = false
		end
		local stage = Flight.stage
		Overlay.flash(if stage then stage.flash else 0)
	end
end

---------------------------------------------------------------- the way up
-- Letters that jump out in the upper half of the screen and rise.
local function float(parent: Frame, text: string, color: Color3)
	local label = Kit.text(text, if Kit.compact then 38 else 56, {
		Name = "Float",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(700, 60),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = color,
		Parent = parent,
	})
	Kit.pop(label, 1.5)
	Kit.tween(label, 0.9, { Position = UDim2.new(0.5, 0, 0.42, -50) })
	task.delay(0.65, function()
		Kit.tween(label, 0.25, { TextTransparency = 1 })
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			Kit.tween(stroke, 0.25, { Transparency = 1 })
		end
		task.wait(0.27)
		label:Destroy()
	end)
end

-- "New world: Mars" with its planet; found: the player has never been so high.
local function banner(parent: Frame, world: Worlds.World, found: boolean)
	local compact = Kit.compact
	local size = if compact then 84 else 124
	local row = Kit.frame({
		Name = "WorldBanner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(800, size),
		Parent = parent,
	}, { Kit.list(true, 6, "Center") })
	Kit.icon(world.planet, { Size = UDim2.fromOffset(size, size), LayoutOrder = 1, Parent = row })
	local lines = Kit.frame({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = row }, { Kit.list(false, -2, "Left", "Center") })
	local function line(order: number, text: string, textSize: number, color: Color3)
		Kit.text(text, textSize, {
			Size = UDim2.fromOffset(0, math.ceil(textSize * 1.15)),
			AutomaticSize = Enum.AutomaticSize.X,
			FontFace = Theme.FontNumber,
			TextColor3 = color,
			LayoutOrder = order,
			Parent = lines,
		})
	end
	if found then
		line(1, Locale.t("newWorld"), if compact then 25 else 36, Theme.Yellow)
	end
	line(2, Locale.pick(world.name), if compact then 46 else 68, Theme.White)
	Kit.pop(row, 0.3)
	task.delay(if found then 1.7 else 1.1, function()
		local scale = row:FindFirstChildOfClass("UIScale")
		if scale then
			Kit.tween(scale, 0.15, { Scale = 0 })
		end
		task.wait(0.16)
		row:Destroy()
	end)
end

-- The five eggs of a world one above the other, the rocket climbs past them.
-- Returns two functions: an egg is reached; the rocket has passed so many levels.
local function ladder(parent: Frame): ((Eggs.Egg) -> (), (number) -> ())
	local compact = Kit.compact
	local size = if compact then 42 else 62
	local top = Kit.topInset() + size * 0.7
	local track = Kit.well({
		Name = "Ladder",
		Position = UDim2.fromOffset(if compact then 44 else 66, top),
		Size = UDim2.new(0, if compact then 12 else 16, 1, -top - (if compact then 30 else 48)),
		Parent = parent,
	})
	local skin = Theme.skin(Theme.Lime)
	local fill = Kit.frame({
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		gradient = { skin.edge, skin.bottom },
		corner = 5,
		Parent = track,
	})
	local rocket = Kit.icon("Rocket", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, 2, 1, 0),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 3,
		Parent = track,
	})
	local steps: Frame? = nil
	local world, first = "", 0
	local function put(egg: Eggs.Egg, reached: boolean): ViewportFrame
		return Kit.icon(egg.model, {
			Name = "Egg" .. egg.level,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(1.2, 1 - (egg.level - 1) / Eggs.LEVELS),
			Size = UDim2.fromOffset(size, size),
			Parent = steps,
		}, { silhouette = not reached })
	end
	local function show(id: string)
		if steps then
			steps:Destroy()
		end
		world = id
		steps = Kit.frame({ Name = "Steps", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = track })
		for i, egg in Eggs.List do
			if egg.world == id then
				put(egg, false)
				first = i - egg.level
			end
		end
		local above = Worlds.List[table.find(Worlds.List, Worlds.ById[id]) :: number + 1]
		Kit.icon(if above then above.planet else "BlackHole", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(size * 1.1, size * 1.1),
			ZIndex = 2,
			Parent = steps,
		})
	end
	show("Earth")
	return function(egg)
		if egg.world ~= world then
			show(egg.world)
		end
		local old = steps and steps:FindFirstChild("Egg" .. egg.level)
		if old then
			old:Destroy()
		end
		Kit.pop(put(egg, true), 1.7)
	end, function(levels)
		local share = math.clamp((levels - first) / Eggs.LEVELS, 0, 1)
		fill.Size = UDim2.fromScale(1, share)
		rocket.Position = UDim2.new(0, 2, 1 - share, 0)
	end
end

-- The egg the rocket brings home if it turns around now.
local function eggSlot(parent: Frame): (Eggs.Egg) -> ()
	local compact = Kit.compact
	local size = if compact then 98 else 146
	local slot = Kit.card({
		color = Theme.Lime,
		Name = "EggSlot",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, if compact then -14 else -26, 0, Kit.topInset() + (if compact then 8 else 30)),
		Size = UDim2.fromOffset(size, size),
		Visible = false,
		Parent = parent,
	})
	local name = Kit.text("", if compact then 15 else 21, {
		Name = "EggName",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 3),
		Size = UDim2.fromOffset(size * 1.3, if compact then 38 else 54),
		TextXAlignment = CENTER,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		FontFace = Theme.FontHeavy,
		Parent = slot.frame,
	})
	local icon: ViewportFrame? = nil
	return function(egg)
		if icon then
			icon:Destroy()
		end
		icon = Kit.icon(egg.model, { Position = UDim2.fromScale(0.04, 0.04), Size = UDim2.fromScale(0.92, 0.92), Parent = slot.frame })
		slot.paint(Parts.worldColor(egg.world))
		slot.frame.Visible = true
		name.Text = Locale.pick(egg.name)
		Kit.pop(slot.frame, 1.35)
	end
end

local function instruments()
	local parent = reset()
	local curve = Flight.curve
	if not parent or not curve then
		return
	end
	local compact = Kit.compact
	local height = Kit.text("", if compact then 50 else 74, {
		Name = "Height",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if compact then 2 else 8),
		Size = UDim2.fromOffset(500, if compact then 52 else 76),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		Parent = parent,
	})
	local level = Kit.text("", if compact then 18 else 26, {
		Name = "Level",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if compact then 53 else 82),
		Size = UDim2.fromOffset(500, if compact then 22 else 30),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.Yellow,
		Parent = parent,
	})
	local barHeight = if compact then 16 else 22
	local fuel, setFuel = Kit.bar({
		name = "Fuel",
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0, if compact then 80 else 120),
		size = UDim2.fromOffset(if compact then 190 else 280, barHeight),
		color = Theme.Lime,
		textSize = barHeight * 0.75,
		parent = parent,
	})
	Kit.icon("Fuel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(barHeight * 2, barHeight * 2),
		ZIndex = 3,
		Parent = fuel,
	})
	local reach, climb = ladder(parent)
	local bring = eggSlot(parent)
	local skip = Kit.button({
		name = "Skip",
		text = Locale.t("skip"),
		icon = "Down",
		color = Theme.Blue,
		textSize = if compact then 17 else 24,
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, if compact then -14 else -26, 1, if compact then -16 else -30),
		size = UDim2.fromOffset(if compact then 146 else 210, if compact then 44 else 62),
		parent = parent,
		onClick = Flight.skip,
	})
	skip.frame.Visible = false

	local best, known = Eggs.at(State.data.stats.bestDistance).index, State.data.stats.launches > 0
	onEgg = function(egg)
		reach(egg)
		bring(egg)
		level.Text = `{Locale.pick(Worlds.ById[egg.world].name)}   {Locale.t("level", egg.level, Eggs.LEVELS)}`
		if egg.level == 1 and egg.index > 1 then
			banner(parent, Worlds.ById[egg.world], not State.data.worlds[egg.world])
		elseif known and egg.index > best then
			float(parent, Locale.t("newLevel"), Theme.Yellow)
		end
	end
	local burn = curve.time - 1.5 -- seconds until the engine stops
	local shown, boosting = -1, false
	step = function()
		local point = Flight.point
		if not point then
			return
		end
		height.Text = Format.distance(FlightModel.height(point.levels))
		climb(point.levels)
		local t = Workspace:GetServerTimeNow() - Flight.info.liftoff - FlightModel.LIFTOFF
		local share = math.ceil(math.clamp(1 - t / burn, 0, 1) * 50) / 50
		if share ~= shown then
			shown = share
			setFuel(share, if share > 0 then "" else Locale.t("noFuel"), if share < 0.25 then Theme.Orange else Theme.Lime)
		end
		if (point.boost > 0.05) ~= boosting then
			boosting = not boosting
			if boosting then
				float(parent, Locale.t("boost"), Theme.Orange)
			end
		end
		skip.frame.Visible = Flight.phase == "flight" and t > GameConfig.SKIP_AFTER
	end
end

-- The rocket comes home: only the height it has reached.
local function landing()
	local parent = reset()
	if not parent then
		return
	end
	local compact = Kit.compact
	local label = Kit.text(Locale.t("welcomeHome"), if compact then 44 else 66, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if compact then 10 else 24),
		Size = UDim2.fromOffset(800, if compact then 52 else 78),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = Theme.Yellow,
		Parent = parent,
	})
	Kit.pop(label, 0.4)
end

---------------------------------------------------------------- results
-- result: message of the server, see LaunchService
function FlightHud.results(result: any)
	local parent = reset()
	local egg = Eggs.ById[result.egg]
	if not parent or not egg then
		return
	end
	Overlay.flash(0)
	Hud.hide(true)
	Kit.blur(true)
	local compact = Kit.compact
	local found = Worlds.ById[result.worlds[#result.worlds] or ""]
	local shade = Kit.cover({ Name = "Results", BackgroundColor3 = Theme.Black, BackgroundTransparency = 0.55, AutoButtonColor = false, Text = "", Parent = parent })
	-- Below the buttons of Roblox.
	local top = Kit.topInset() + 4
	local tall = math.min(Kit.height - top - 8, if compact then 344 else 480)
	local box, _, body = Kit.box({
		title = Locale.t(if found then "newWorld" elseif result.record then "newRecord" else "flightDone"),
		color = if found then Theme.Violet elseif result.record then Theme.Gold else Theme.Lime,
		align = CENTER,
		size = UDim2.fromOffset(if compact then 600 else 820, tall),
		position = UDim2.new(0.5, 0, 0.5, if compact then top - (Kit.height - tall) / 2 else 0),
		parent = shade,
	})
	local bottom = if compact then 54 else 74

	-- Left: the egg.
	local side = if compact then 214 else 300
	local card = Kit.card({
		color = Parts.worldColor(egg.world),
		at = UDim2.fromScale(0.5, 0.42),
		Name = "Egg",
		Size = UDim2.new(0, side, 1, -bottom - 10),
		Parent = body,
	}).frame
	local icon =
		Kit.icon(egg.model, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1, 0, 1, if compact then -24 else -34), Parent = card })
	local eggName = Locale.pick(egg.name)
	Kit.text(eggName, Kit.fit(eggName, if compact then 21 else 30, side - 12), {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -4),
		Size = UDim2.new(1, 0, 0, if compact then 26 else 36),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		ZIndex = 2,
		Parent = card,
	})
	if result.eggs > 1 then
		Kit.pop(
			Kit.text("x" .. result.eggs, if compact then 40 else 58, {
				Name = "Twin",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 4),
				Size = UDim2.fromOffset(90, if compact then 44 else 64),
				TextXAlignment = Enum.TextXAlignment.Right,
				FontFace = Theme.FontNumber,
				TextColor3 = Theme.Yellow,
				ZIndex = 3,
				Parent = card,
			}),
			2
		)
	end

	-- Right: height, record or world, the way to the next egg, rewards.
	local column = Kit.frame(
		{ Name = "Column", Position = UDim2.fromOffset(side + 12, 0), Size = UDim2.new(1, -side - 12, 1, -bottom - 10), Parent = body },
		{ Kit.list(false, if compact then 5 else 9, "Center", "Center") }
	)
	local height = Kit.text("", if compact then 58 else 84, {
		Name = "Height",
		Size = UDim2.new(1, 0, 0, if compact then 60 else 88),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = Theme.Yellow,
		LayoutOrder = 1,
		Parent = column,
	})
	local best = State.data.stats.bestDistance
	if found then
		local size = if compact then 44 else 62
		local row = Kit.frame({ Name = "Found", Size = UDim2.new(1, 0, 0, size), LayoutOrder = 2, Parent = column }, { Kit.list(true, 6, "Center") })
		Kit.icon(found.planet, { Size = UDim2.fromOffset(size, size), LayoutOrder = 1, Parent = row })
		Kit.text(Locale.t("worldOpen", Locale.pick(found.name)), if compact then 21 else 30, {
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			FontFace = Theme.FontHeavy,
			LayoutOrder = 2,
			Parent = row,
		})
	else
		Kit.text(if result.record then Locale.t("bestFlight") else Locale.t("yourRecord", Format.distance(best)), if compact then 19 else 27, {
			Size = UDim2.new(1, 0, 0, if compact then 24 else 34),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			TextColor3 = if result.record then Theme.Good else Theme.White,
			LayoutOrder = 2,
			Parent = column,
		})
	end
	local after = Eggs.List[Eggs.at(math.max(best, result.height)).index + 1]
	if after then
		local size = if compact then 50 else 72
		local row = Kit.frame({ Name = "Next", Size = UDim2.new(1, 0, 0, size), LayoutOrder = 3, Parent = column })
		local _, set = Kit.bar({
			anchor = Vector2.new(0, 0.5),
			position = UDim2.fromScale(0, 0.5),
			size = UDim2.new(1, -size * 0.6, 0, if compact then 25 else 36),
			color = Theme.Blue,
			textSize = if compact then 15 else 21,
			parent = row,
		})
		local from, reached = Eggs.at(after.from - 1).from, math.max(best, result.height)
		set((reached - from) / (after.from - from), Locale.t("toNextEgg", Format.distance(math.ceil(after.from - reached))))
		Kit.icon(
			after.model,
			{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = row },
			{ silhouette = true }
		)
	end
	local rewards = Parts.rewards(result.reward, {
		size = UDim2.new(1, 0, 0, if compact then 36 else 52),
		height = if compact then 36 else 52,
		align = "Center",
		order = 4,
		parent = column,
	})

	-- The guardian of the newest world.
	local function welcome()
		local uid = result.guardians[#result.guardians]
		if uid then
			Overlay.guardian(uid)
		end
		if result.final then
			Scenes.final()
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
	local open = Kit.button({
		name = "Open",
		text = Locale.t("openEgg"),
		icon = "Egg",
		color = Theme.Lime,
		textSize = if compact then 26 else 36,
		anchor = Vector2.new(1, 1),
		position = UDim2.fromScale(1, 1),
		size = UDim2.new(1, -side - 12, 0, bottom),
		width = if compact then 350 else 480,
		parent = body,
		onClick = function()
			close()
			welcome()
			Overlay.hatch(egg.id)
		end,
	})
	Kit.targets.OpenEgg = open.frame
	Kit.button({
		name = "Close",
		text = Locale.t("later"),
		color = Theme.Blue,
		textSize = if compact then 21 else 30,
		anchor = Vector2.new(0, 1),
		position = UDim2.fromScale(0, 1),
		size = UDim2.fromOffset(side, bottom),
		parent = body,
		onClick = function()
			close()
			welcome()
		end,
	})
	Kit.pop(box, 0.75)
	Sound.play(if result.record then "rare" else "reward")
	if result.record and Settings.effects() then
		Parts.confetti(shade)
	end
	-- The height runs up, the egg jumps, then the rewards appear.
	rewards.Visible = false
	task.spawn(function()
		local began = os.clock()
		while not closed do
			local k = math.min((os.clock() - began) / 0.8, 1)
			height.Text = Format.distance(result.height * (1 - (1 - k) ^ 3))
			if k >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		if not closed then
			rewards.Visible = true
			Sound.play("coin")
			Kit.pop(rewards, 1.3)
			Kit.pop(icon, 1.2)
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
			Overlay.flash(0)
			instruments()
		elseif phase == "landing" then
			landing()
		elseif phase == "idle" then
			Overlay.flash(0)
			reset()
		end
	end)
	Flight.reached:connect(function(egg)
		if onEgg then
			onEgg(egg)
		end
	end)
	Flight.finished:connect(FlightHud.results)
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
