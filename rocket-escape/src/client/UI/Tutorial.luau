--!strict
-- First minutes: greeting, own rocket, launch, first upgrade, second flight. Never blocks the controls.
-- The step follows from the profile, so a rejoining player continues where he stopped.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Flight = require(Client.Flight.Flight)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local FlightHud = require(script.Parent.FlightHud)

local player = Players.LocalPlayer
local Tutorial = {}
-- text: words in the bubble; target: the element the hand points at (Kit.targets); button: text of the button in the bubble
type Step = { text: string?, icon: string?, target: string?, path: boolean?, button: string? }
local STEPS: { [string]: Step } = {
	hello = { text = "tutHello", icon = "MiniAstronaut", button = "next" },
	rocket = { text = "tutRocket", icon = "StarterRocket", button = "claim" },
	pad = { text = "tutPad", icon = "Flame", target = "Launch", path = true },
	upgrade = { text = "tutUpgrade", icon = "Coin", target = "Upgrades" },
	buy = { target = "BuyUpgrade" },
	again = { text = "tutAgain", icon = "PlanetMoon", target = "Launch" },
}

local root: Frame? = nil
local bubble: Frame? = nil
local current: string? = nil
local seen: { [string]: boolean } = {}
local finished = false
local results = false
local beam: Beam? = nil
local ends: { Attachment } = {}

local function clearPath()
	if beam then
		beam:Destroy()
		beam = nil
	end
	for _, item in ends do
		item:Destroy()
	end
	table.clear(ends)
end

-- A strip of light from the player to the nearest pad.
local function drawPath()
	clearPath()
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if not body or not body:IsA("BasePart") then
		return
	end
	local goal: BasePart? = nil
	local distance = math.huge
	for _, pad in CollectionService:GetTagged("LaunchPad") do
		if pad:IsA("BasePart") and (pad.Position - body.Position).Magnitude < distance then
			goal, distance = pad, (pad.Position - body.Position).Magnitude
		end
	end
	if goal then
		local from, to = Instance.new("Attachment"), Instance.new("Attachment")
		from.Position = Vector3.new(0, -2.5, 0)
		from.Parent = body
		to.Parent = goal
		ends = { from, to }
		local strip = Instance.new("Beam")
		strip.Attachment0, strip.Attachment1 = from, to
		strip.Width0, strip.Width1 = 1.6, 1.6
		strip.FaceCamera = true
		strip.Color = ColorSequence.new(Theme.Gold)
		strip.LightEmission = 0.6
		strip.LightInfluence = 0
		strip.Transparency = NumberSequence.new(0.25)
		strip.Parent = body
		beam = strip
	end
end

local update: () -> ()

local function show(id: string?)
	if id == current then
		return
	end
	current = id
	if bubble then
		bubble:Destroy()
		bubble = nil
	end
	clearPath()
	local parent = root
	local info = id and STEPS[id]
	if not parent or not info or not id or not info.text or not info.icon then
		return
	end
	local compact = Kit.compact
	local height = if compact then 58 else 84
	local frame = Kit.plate({
		color = Theme.Dark,
		studs = math.ceil(height / 14),
		columns = 44,
		corner = 5,
		Name = "Tutorial",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -78 else -116),
		Size = UDim2.fromOffset(if compact then 400 else 590, height),
		Parent = parent,
	}).frame
	bubble = frame
	local size = if compact then 70 else 102
	Kit.icon(info.icon, { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(size, size), Position = UDim2.new(0, -8, 1, 2), ZIndex = 2, Parent = frame })
	local right = if info.button then (if compact then 104 else 150) else (if compact then 34 else 46)
	Kit.text(Locale.t(info.text, player.DisplayName), if compact then 17 else 25, {
		Position = UDim2.fromOffset(size - 2, 0),
		Size = UDim2.new(1, -size - right - 4, 1, 0),
		TextWrapped = true,
		Parent = frame,
	})
	local function skip()
		seen[id] = true
		update()
	end
	if info.button then
		Kit.button({
			text = Locale.t(info.button),
			color = Theme.Lime,
			textSize = if compact then 17 else 25,
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -8, 0.5, 0),
			size = UDim2.fromOffset(right - 12, height - 18),
			parent = frame,
			onClick = skip,
		})
	else
		local side = if compact then 24 else 32
		Kit.button({
			name = "Skip",
			text = "X",
			color = Theme.Red,
			textSize = side * 0.6,
			anchor = Vector2.new(1, 0),
			position = UDim2.new(1, -6, 0, 6),
			size = UDim2.fromOffset(side, side),
			parent = frame,
			onClick = skip,
		})
	end
	if info.path then
		drawPath()
	end
	Kit.pop(frame, 0.7)
	Sound.play("open")
end

update = function()
	local data = State.data
	if not data or finished then
		show(nil)
		return
	end
	local launches, bought = data.stats.launches, data.stats.upgradesBought
	local window = Kit.openWindow()
	local id: string? = nil
	if launches >= 2 and bought > 0 then
		finished = true
	elseif Flight.phase ~= "idle" or results then
		id = nil
	elseif window then
		id = if launches > 0 and bought == 0 and window == "Upgrades" then "buy" else nil
	elseif launches == 0 then
		id = if not seen.hello then "hello" elseif not seen.rocket then "rocket" else "pad"
	else
		id = if bought == 0 then "upgrade" else "again"
	end
	show(if id and seen[id] then nil else id)
end

function Tutorial.start()
	-- Above the windows: the hand also points at a button inside one of them.
	local screen = Kit.screen("Tutorial", 25)
	root = screen
	local ring = Kit.frame({ Name = "Pointer", Visible = false, corner = 8, stroke = { Theme.White, 4 }, Parent = screen })
	local hand = Kit.icon("Hand", { AnchorPoint = Vector2.new(0.5, 0), ZIndex = 2, Parent = ring })
	State.changed:connect(update)
	Kit.windowChanged:connect(update)
	Kit.resized:connect(function()
		local id = current
		current = nil
		show(id)
	end)
	Flight.changed:connect(update)
	Flight.finished:connect(function()
		results = true
		update()
	end)
	FlightHud.closed:connect(function()
		results = false
		update()
	end)
	player.CharacterAdded:Connect(function()
		task.wait(1)
		if current == "pad" then
			drawPath()
		end
	end)
	-- A white frame breathes around the button that is needed now, a hand taps on it.
	RunService.PreRender:Connect(function()
		local info = current and STEPS[current]
		local target = info and info.target and Kit.targets[info.target]
		local visible = target ~= nil and target:IsDescendantOf(game)
		ring.Visible = visible
		if target and visible then
			local wave = math.sin(os.clock() * 6)
			local grow, size = 5 + wave * 2, if Kit.compact then 46 else 66
			local corner = (target.AbsolutePosition - screen.AbsolutePosition) / Kit.scale
			ring.Position = UDim2.fromOffset(corner.X - grow, corner.Y - grow)
			ring.Size = UDim2.fromOffset(target.AbsoluteSize.X / Kit.scale + grow * 2, target.AbsoluteSize.Y / Kit.scale + grow * 2)
			hand.Size = UDim2.fromOffset(size, size)
			-- Next to the lower edge of the screen the hand stays higher.
			local y = math.min(ring.Size.Y.Offset * 0.55, Kit.height - ring.Position.Y.Offset - size - 7)
			hand.Position = UDim2.new(0.82, wave * 3, 0, y + wave * 5)
		end
		local body = player.Character and player.Character.PrimaryPart
		if beam and body and #ends == 2 then
			beam.Enabled = (ends[1].WorldPosition - ends[2].WorldPosition).Magnitude > 22
		end
	end)
	update()
end

return Tutorial
