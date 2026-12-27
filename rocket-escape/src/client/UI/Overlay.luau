--!strict
-- Full-screen moments: confirmation, capsule opening, rebirth, white flash.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Pets = require(Shared.Config.Pets)
local Rarity = require(Shared.Config.Rarity)
local Client = script.Parent.Parent
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Parts = require(script.Parent.Parts)

local CENTER = Enum.TextXAlignment.Center
local Overlay = {}
local root: Frame? = nil
local flash: Frame? = nil

local function layer(name: string, transparency: number): TextButton?
	return root and Kit.cover({ Name = name, BackgroundColor3 = Theme.Black, BackgroundTransparency = transparency, AutoButtonColor = false, Text = "", Parent = root })
end

-- Slowly turning rays behind an item in the middle of the screen.
local function halo(parent: Instance, color: Color3)
	local frame = Kit.frame({ Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(700, 700), Parent = parent })
	Kit.rays(frame, nil, 0.5)
	local rays = frame:FindFirstChild("Rays")
	local gradient = rays and rays:FindFirstChildOfClass("UIGradient")
	if rays and rays:IsA("Frame") and gradient then
		rays.BackgroundColor3 = color
		local connection: RBXScriptConnection
		connection = RunService.PreRender:Connect(function(dt)
			if frame:IsDescendantOf(game) then
				gradient.Rotation = (gradient.Rotation + dt * 14) % 360
			else
				connection:Disconnect()
			end
		end)
	end
end

-- Yields until the player answers.
function Overlay.confirm(title: string, text: string, yes: string, color: Color3): boolean
	local shade = layer("Confirm", 0.45)
	if not shade then
		return false
	end
	local thread = coroutine.running()
	local answered = false
	local function answer(value: boolean)
		if not answered then
			answered = true
			shade:Destroy()
			task.spawn(thread, value)
		end
	end
	local compact = Kit.compact
	local box, _, body = Kit.box({
		title = title,
		color = color,
		align = CENTER,
		size = if compact then UDim2.fromOffset(430, 226) else UDim2.fromOffset(560, 300),
		parent = shade,
	})
	local height = if compact then 50 else 68
	Kit.text(text, if compact then 17 else 23, {
		Size = UDim2.new(1, 0, 1, -height - 6),
		TextWrapped = true,
		TextXAlignment = CENTER,
		FontFace = Theme.FontText,
		Parent = body,
	})
	local function button(label: string, shade_: Color3, side: number, value: boolean)
		Kit.button({
			text = label,
			color = shade_,
			anchor = Vector2.new(side, 1),
			position = UDim2.fromScale(side, 1),
			size = UDim2.new(0.5, -5, 0, height),
			textSize = if compact then 18 else 25,
			parent = body,
			onClick = function()
				answer(value)
			end,
		})
	end
	button(Locale.t("cancel"), Theme.Grey, 0, false)
	button(yes, color, 1, true)
	Kit.pop(box, 0.8)
	return coroutine.yield()
end

-- strength 0..1; seconds: melts by itself
function Overlay.flash(strength: number, color: Color3?, seconds: number?)
	local frame = flash
	if frame then
		frame.BackgroundColor3 = color or Theme.White
		frame.BackgroundTransparency = 1 - strength
		if seconds then
			Kit.tween(frame, seconds, { BackgroundTransparency = 1 })
		end
	end
end

local hatching = false
function Overlay.hatch(capsuleId: string)
	local capsule = Pets.CapsuleById[capsuleId]
	if hatching or not capsule then
		return
	end
	hatching = true
	local ok, petId = State.request("hatch", capsuleId)
	local shade = if ok then layer("Hatch", 0.3) else nil
	local pet = if ok then Pets.ById[petId] else nil
	if not shade or not pet then
		hatching = false
		return
	end
	local size = if Kit.compact then 230 else 330
	local center = Kit.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 2,
		Parent = shade,
	})
	local egg = Kit.icon(capsule.model, { Size = UDim2.fromScale(1, 1), Parent = center })
	-- The capsule shakes harder and harder.
	for i = 1, 9 do
		Kit.tween(egg, 0.09, { Rotation = (if i % 2 == 0 then 1 else -1) * (4 + i * 2) })
		Sound.play("beep", 0.9 + i * 0.07)
		task.wait(math.max(0.07, 0.22 - i * 0.016))
	end
	egg:Destroy()
	local color = Rarity.Color[pet.rarity]
	Overlay.flash(0.9, color, 0.5)
	Sound.play(if table.find(Rarity.Order, pet.rarity) :: number >= 3 then "rare" else "reward")
	halo(shade, Kit.tint(color, 0.3))
	Kit.pop(Kit.icon(pet.id, { Size = UDim2.fromScale(1, 1), Parent = center }), 0.2)
	local info = Kit.frame({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.42, size * 0.42),
		Size = UDim2.fromOffset(500, 130),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(false, 2, "Center") })
	local function line(order: number, text: string, textSize: number, props: { [any]: any })
		props.LayoutOrder = order
		props.TextXAlignment = CENTER
		Kit.text(text, textSize, props).Parent = info
	end
	line(1, pet.name, if Kit.compact then 36 else 50, { FontFace = Theme.FontHeavy })
	line(2, Locale.t("rarity" .. pet.rarity), if Kit.compact then 22 else 30, { FontFace = Theme.FontNumber, TextColor3 = Parts.rarityColor(pet.rarity) })
	line(3, (string.gsub(Parts.petBonus(pet.bonus), "\n", "   ")), if Kit.compact then 20 else 27, { TextColor3 = Theme.Good })
	local closed = false
	local function close()
		if not closed then
			closed = true
			shade:Destroy()
			hatching = false
		end
	end
	shade.Activated:Connect(close)
	task.delay(3.2, close)
end

function Overlay.rebirth(result: { gems: number, count: number })
	local shade = layer("Rebirth", 1)
	if not shade then
		return
	end
	Sound.play("rebirth")
	Kit.tween(shade, 0.4, { BackgroundTransparency = 0.15 })
	-- Rings run into the centre, then the new number bursts out.
	for i, color in { Theme.Violet, Theme.Sky, Theme.Gold, Theme.White } do
		task.delay(i * 0.18, function()
			local ring = Kit.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(1100, 1100), Parent = shade })
			Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
			Kit.new("UIStroke", { Color = color, Thickness = 14, Parent = ring })
			Kit.tween(ring, 0.6, { Size = UDim2.fromOffset(20, 20) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.6, function()
				ring:Destroy()
			end)
		end)
	end
	task.wait(1.35)
	Overlay.flash(1, Theme.White, 0.7)
	Sound.play("rare")
	halo(shade, Kit.tint(Theme.Violet, 0.3))
	local compact = Kit.compact
	local size = if compact then 190 else 280
	Kit.pop(
		Kit.icon("Rebirth", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(size, size), ZIndex = 2, Parent = shade }),
		0.1
	)
	local title = Kit.text(Locale.t("rebirthDone", result.count), if compact then 46 else 64, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.38, size * 0.5),
		Size = UDim2.fromOffset(800, if compact then 54 else 74),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.Yellow,
		ZIndex = 3,
		Parent = shade,
	})
	Kit.pop(title, 0.4)
	Parts.rewards({ gems = result.gems }, {
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0.38, size * 0.5 + (if compact then 58 else 80)),
		size = UDim2.fromOffset(300, 46),
		height = 46,
		align = "Center",
		parent = shade,
	})
	task.wait(2.6)
	shade:Destroy()
end

function Overlay.start()
	root = Kit.screen("Overlay", 40)
	flash = Kit.cover({ Name = "Flash", BackgroundColor3 = Theme.White, BackgroundTransparency = 1, ZIndex = 10, Parent = root })
end

return Overlay
