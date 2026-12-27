--!strict
-- Full-screen moments: confirmation, capsule opening, rebirth, white flash.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

local Overlay = {}
local root: Frame? = nil
local flash: Frame? = nil

local function layer(name: string, transparency: number): TextButton?
	return root
		and Kit.new(
			"TextButton",
			{ Name = name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = transparency, AutoButtonColor = false, Text = "", Parent = root }
		)
end

-- Yields until the player answers.
function Overlay.confirm(title: string, text: string, yes: string, color: Color3): boolean
	local shade = layer("Confirm", 0.35)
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
	local box = Kit.frame({
		Name = "Box",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 230),
		BackgroundColor3 = Theme.Panel,
		corner = 20,
		stroke = { Theme.Ink, 4 },
		Parent = shade,
	})
	Kit.text(
		title,
		26,
		{ Position = UDim2.fromOffset(20, 18), Size = UDim2.new(1, -40, 0, 34), TextXAlignment = Enum.TextXAlignment.Center, FontFace = Theme.FontHeavy, Parent = box }
	)
	Kit.text(text, 16, {
		Position = UDim2.fromOffset(24, 60),
		Size = UDim2.new(1, -48, 0, 88),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Theme.Muted,
		FontFace = Theme.FontText,
		Parent = box,
	})
	Kit.button({
		text = Locale.t("cancel"),
		color = Theme.Muted,
		position = UDim2.new(0, 20, 1, -68),
		size = UDim2.new(0.5, -28, 0, 52),
		textSize = 20,
		parent = box,
		onClick = function()
			answer(false)
		end,
	})
	Kit.button({
		text = yes,
		color = color,
		position = UDim2.new(0.5, 8, 1, -68),
		size = UDim2.new(0.5, -28, 0, 52),
		textSize = 20,
		parent = box,
		onClick = function()
			answer(true)
		end,
	})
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
	local shade = if ok then layer("Hatch", 0.25) else nil
	local pet = if ok then Pets.ById[petId] else nil
	if not shade or not pet then
		hatching = false
		return
	end
	local color = Rarity.Color[pet.rarity]
	local center = Kit.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(280, 280), Parent = shade })
	local egg = Kit.icon(capsule.model, { Size = UDim2.fromScale(1, 1), Parent = center })
	-- The capsule shakes harder and harder.
	for i = 1, 9 do
		Kit.tween(egg, 0.09, { Rotation = (if i % 2 == 0 then 1 else -1) * (4 + i * 2) })
		Sound.play("beep", 0.9 + i * 0.07)
		task.wait(math.max(0.07, 0.22 - i * 0.016))
	end
	egg:Destroy()
	Overlay.flash(0.9, color)
	Kit.tween(flash :: Frame, 0.5, { BackgroundTransparency = 1 })
	Sound.play(if table.find(Rarity.Order, pet.rarity) :: number >= 3 then "rare" else "reward")
	local glow = Kit.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.96, 0.96),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.35,
		Parent = center,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = glow })
	local icon = Kit.icon(pet.id, { Size = UDim2.fromScale(1, 1), Parent = center }, { spin = true })
	Kit.pop(icon, 0.2)
	local info = Kit.frame(
		{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 146), Size = UDim2.fromOffset(420, 130), Parent = shade },
		{ Kit.list(false, 4, "Center") }
	)
	Kit.text(pet.name, 32, {
		Size = UDim2.fromOffset(420, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.White,
		outline = 3,
		LayoutOrder = 1,
		Parent = info,
	})
	Parts.rarity(pet.rarity, { textSize = 18, height = 28, order = 2, parent = info })
	Kit.text(
		(string.gsub(Parts.petBonus(pet.bonus), "\n", "   ")),
		18,
		{ Size = UDim2.fromOffset(420, 26), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Theme.Gold, LayoutOrder = 3, Parent = info }
	)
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
	Kit.tween(shade, 0.4, { BackgroundTransparency = 0.1 })
	-- Rings run into the centre, then the new number bursts out.
	for i, color in { Theme.Violet, Theme.Sky, Theme.Gold, Theme.White } do
		task.delay(i * 0.18, function()
			local ring = Kit.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(1100, 1100), Parent = shade })
			Kit.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
			Kit.new("UIStroke", { Color = color, Thickness = 14, Parent = ring })
			Kit.tween(ring, 0.6, { Size = UDim2.fromOffset(20, 20) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.6, function()
				ring:Destroy()
			end)
		end)
	end
	task.wait(1.35)
	Overlay.flash(1)
	Kit.tween(flash :: Frame, 0.7, { BackgroundTransparency = 1 })
	Sound.play("rare")
	local icon = Kit.icon(
		"IconRebirth",
		{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(220, 220), Parent = shade },
		{ spin = true }
	)
	Kit.pop(icon, 0.1)
	local title = Kit.text(Locale.t("rebirthDone", result.count), 44, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.56),
		Size = UDim2.fromOffset(700, 56),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.White,
		outline = 3,
		Parent = shade,
	})
	Kit.pop(title, 0.4)
	Parts.rewards(
		{ gems = result.gems },
		{ anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0.56, 66), size = UDim2.fromOffset(300, 40), height = 38, align = "Center", parent = shade }
	)
	task.wait(2.6)
	Kit.tween(shade, 0.3, { BackgroundTransparency = 1 })
	shade:Destroy()
end

function Overlay.start()
	root = Kit.screen("Overlay", 40)
	flash = Kit.frame({ Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.White, BackgroundTransparency = 1, ZIndex = 10, Parent = root })
end

return Overlay
