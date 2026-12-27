--!strict
-- First minutes: greeting, own rocket, pad, launch, first upgrade. Never blocks the controls.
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
local Hud = require(script.Parent.Hud)
local FlightHud = require(script.Parent.FlightHud)

local player = Players.LocalPlayer
local Tutorial = {}
type Step = { text: string, icon: string, target: string?, path: boolean?, nextButton: boolean? }
local STEPS: { [string]: Step } = {
	hello = { text = "tutHello", icon = "MiniAstronaut", nextButton = true },
	rocket = { text = "tutRocket", icon = "StarterRocket", nextButton = true },
	pad = { text = "tutPad", icon = "LaunchPad", target = "Launch", path = true },
	upgrade = { text = "tutUpgrade", icon = "IconWrench", target = "Upgrades" },
	finish = { text = "tutFinish", icon = "IconTrophy", nextButton = true },
}

local root: Frame? = nil
local box: Frame? = nil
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
	if box then
		box:Destroy()
		box = nil
	end
	clearPath()
	local parent = root
	local info = id and STEPS[id]
	if not parent or not info or not id then
		return
	end
	local compact = Kit.compact
	local width = if compact then 430 else 560
	local frame = Kit.frame({
		Name = "Tutorial",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -72 else -112),
		Size = UDim2.fromOffset(width, if compact then 72 else 96),
		BackgroundColor3 = Theme.White,
		corner = 18,
		stroke = { Theme.Blue, 4 },
		Parent = parent,
	})
	box = frame
	local size = if compact then 62 else 86
	Kit.icon(info.icon, { Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(6, 5), Parent = frame })
	local right = if info.nextButton then (if compact then 104 else 130) else 44
	Kit.text(
		Locale.t(info.text, player.DisplayName),
		if compact then 14 else 18,
		{ Position = UDim2.fromOffset(size + 14, 0), Size = UDim2.new(1, -size - 24 - right, 1, 0), TextWrapped = true, Parent = frame }
	)
	if info.nextButton then
		Kit.button({
			text = Locale.t("next"),
			color = Theme.Blue,
			textSize = if compact then 15 else 19,
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -10, 0.5, 0),
			size = UDim2.fromOffset(right - 14, if compact then 42 else 52),
			parent = frame,
			onClick = function()
				seen[id] = true
				update()
			end,
		})
	else
		local skip = Kit.new("TextButton", {
			Text = "X",
			FontFace = Theme.FontHeavy,
			TextSize = 16,
			TextColor3 = Theme.Muted,
			BackgroundColor3 = Theme.Panel,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 8),
			Size = UDim2.fromOffset(28, 28),
			corner = 14,
			Parent = frame,
		})
		skip.Activated:Connect(function()
			seen[id] = true
			update()
		end)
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
	local id: string? = nil
	if Flight.phase ~= "idle" or results or Kit.openWindow() then
		id = nil
	elseif data.stats.launches == 0 then
		id = if not seen.hello then "hello" elseif not seen.rocket then "rocket" elseif not seen.pad then "pad" else nil
	elseif data.stats.upgradesBought == 0 then
		id = if not seen.upgrade then "upgrade" else nil
	elseif seen.started and not seen.finish then
		id = "finish"
	else
		finished = true
	end
	if data.stats.upgradesBought == 0 then
		seen.started = true
	end
	show(id)
end

function Tutorial.start()
	local screen = Kit.screen("Tutorial", 12)
	root = screen
	local ring = Kit.frame({ Name = "Pointer", BackgroundTransparency = 1, Visible = false, Parent = root })
	Kit.new("UICorner", { CornerRadius = UDim.new(0, 20), Parent = ring })
	Kit.new("UIStroke", { Color = Theme.Gold, Thickness = 6, Parent = ring })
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
	-- A golden frame breathes around the button that is needed now.
	RunService.PreRender:Connect(function()
		local info = current and STEPS[current]
		local target = info and info.target and Hud.targets[info.target]
		ring.Visible = target ~= nil and target.Parent ~= nil
		if target then
			local grow = 8 + math.sin(os.clock() * 6) * 4
			local corner = (target.AbsolutePosition - screen.AbsolutePosition) / Kit.scale
			ring.Position = UDim2.fromOffset(corner.X - grow, corner.Y - grow)
			ring.Size = UDim2.fromOffset(target.AbsoluteSize.X / Kit.scale + grow * 2, target.AbsoluteSize.Y / Kit.scale + grow * 2)
		end
		local body = player.Character and player.Character.PrimaryPart
		if beam and body and #ends == 2 then
			beam.Enabled = (ends[1].WorldPosition - ends[2].WorldPosition).Magnitude > 22
		end
	end)
	update()
end

return Tutorial
