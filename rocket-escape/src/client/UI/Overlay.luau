--!strict
-- Full-screen moments: confirmation, opening an egg, enchanting, rebirth, white flash.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Enchants = require(Shared.Config.Enchants)
local Pets = require(Shared.Config.Pets)
local Rarity = require(Shared.Config.Rarity)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Stats = require(Shared.Stats)
local Worlds = require(Shared.Config.Worlds)
local Client = script.Parent.Parent
local Locale = require(Client.Core.Locale)
local Signal = require(Client.Core.Signal)
local Settings = require(Client.Core.Settings)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)
local Scenery = require(Client.World.Scenery)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Parts = require(script.Parent.Parts)

local CENTER = Enum.TextXAlignment.Center
local player = Players.LocalPlayer
local Overlay = {
	busy = Signal.new(), -- true while an egg is being opened or a pet is being enchanted
	hatched = Signal.new(), -- the player has decided about the pet; slot of its stand or nil
}
local root: Frame? = nil
local flash: Frame? = nil

-- A layer has the size of the screen; its dark shade also covers the cutout of a phone.
local function layer(name: string, transparency: number): (TextButton?, Frame?)
	if not root then
		return nil, nil
	end
	local button = Kit.new("TextButton", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Parent = root })
	return button, Kit.cover({ Name = "Shade", BackgroundColor3 = Theme.Black, BackgroundTransparency = transparency, ZIndex = 0, Parent = button })
end

-- Slowly turning rays behind an item in the middle of the screen.
local function halo(parent: Instance, color: Color3, height: number?): Frame
	local frame =
		Kit.frame({ Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, height or 0.42), Size = UDim2.fromOffset(700, 700), Parent = parent })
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
	return frame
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

---------------------------------------------------------------- opening an egg
local HATCH_TIME = 2.6 -- seconds without taps
local TAP = 0.2 -- every tap opens the egg by this share

-- The egg shakes harder and harder; yields until it is open.
local function shakeEgg(shade: TextButton, egg: Eggs.Egg, size: number)
	local compact = Kit.compact
	local glow = halo(shade, Kit.tint(Parts.worldColor(egg.world), 0.2), 0.46)
	local center = Kit.frame({
		Name = "Egg",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 2,
		Parent = shade,
	})
	local icon = Kit.icon(egg.model, { Size = UDim2.fromScale(1, 1), Parent = center })
	Kit.text(Locale.pick(egg.name), if compact then 34 else 50, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Kit.topInset() + 4),
		Size = UDim2.fromOffset(800, if compact then 40 else 60),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		ZIndex = 3,
		Parent = shade,
	})
	local hint = Kit.frame({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -18 else -44),
		Size = UDim2.fromOffset(600, if compact then 46 else 66),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(true, 6, "Center") })
	Kit.icon("Hand", { Size = UDim2.fromOffset(if compact then 46 else 66, if compact then 46 else 66), LayoutOrder = 1, Parent = hint })
	Kit.text(Locale.t("tapEgg"), if compact then 26 else 38, {
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.Yellow,
		LayoutOrder = 2,
		Parent = hint,
	})
	Kit.pop(center, 0.2)

	local progress, crack = 0, 0
	local taps = shade.Activated:Connect(function()
		progress += TAP
		Kit.pop(center, 1.16)
		Sound.play("beep", 1 + progress * 0.5)
	end)
	while progress < 1 and shade.Parent do
		local dt = RunService.PreRender:Wait()
		progress += dt / HATCH_TIME
		icon.Rotation = math.sin(os.clock() * (14 + progress * 26)) * (2 + progress * 13)
		if math.floor(progress * 4) > crack then
			crack = math.floor(progress * 4)
			Kit.pop(center, 1.1 + crack * 0.05)
			Sound.play("hit", 1.3 + crack * 0.15)
		end
	end
	taps:Disconnect()
	for _, item in { glow, center, hint, shade:FindFirstChildOfClass("TextLabel") } :: { Instance } do
		item:Destroy()
	end
end

-- The large picture of a pet in the middle of a layer.
local function portrait(shade: Instance, pet: string, enchant: string?, size: number): ViewportFrame
	local big = size * 1.22 -- a turning model needs more room than its picture
	local view = Kit.icon(pet, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.35),
		Size = UDim2.fromOffset(big, big),
		ZIndex = 2,
		Parent = shade,
	}, { spin = true, enchant = enchant })
	Kit.pop(view, 0.2)
	return view
end

local hatching = false
-- Opens an egg of the nest and shows the pet; the player decides what to do with it.
function Overlay.hatch(eggId: string)
	local egg = Eggs.ById[eggId]
	if hatching or not egg then
		return
	end
	hatching = true
	Overlay.busy:fire(true)
	local luck = Stats.luck(State.data)
	local ok, result = State.request("hatch", eggId)
	local shade = if ok then layer("Hatch", 0.3) else nil
	local pet = if ok then Pets.ById[result.pet] else nil
	if not shade or not pet then
		hatching = false
		Overlay.busy:fire(false)
		return
	end
	local compact = Kit.compact
	local size = if compact then 226 else 330
	shakeEgg(shade, egg, size)

	-- The pet.
	local color = Rarity.Color[pet.rarity]
	local enchant = Enchants.ById[result.enchant or ""]
	Overlay.flash(0.95, Kit.tint(color, 0.4), 0.6)
	Sound.play(if pet.rank >= 3 then "rare" else "reward")
	halo(shade, Kit.tint(if enchant then enchant.color else color, 0.3), 0.36)
	portrait(shade, pet.model, result.enchant, size)
	local chance = 0
	for _, entry in Eggs.chances(egg, luck) do
		if entry.pet == pet then
			chance = entry.chance
		end
	end
	local bottom = if compact then 54 else 76
	local info = Kit.frame({
		Name = "Info",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -bottom - (if compact then 24 else 60)),
		Size = UDim2.fromOffset(700, if compact then 140 else 200),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(false, if compact then 0 else 3, "Center", "Bottom") })
	local name = Kit.text(Locale.pick(pet.name), if compact then 38 else 56, {
		Size = UDim2.new(1, 0, 0, if compact then 43 else 64),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		LayoutOrder = 1,
		Parent = info,
	})
	Kit.text(`{Locale.t("rarity" .. pet.rarity)}   {Parts.percent(chance)}`, if compact then 21 else 30, {
		Size = UDim2.new(1, 0, 0, if compact then 25 else 36),
		TextXAlignment = CENTER,
		FontFace = Theme.FontNumber,
		TextColor3 = Parts.rarityColor(pet.rarity),
		LayoutOrder = 2,
		Parent = info,
	})
	if enchant then
		local line = if compact then 30 else 42
		local magic = Kit.frame({ Size = UDim2.new(1, 0, 0, line), LayoutOrder = 3, Parent = info }, { Kit.list(true, 6, "Center") })
		Kit.pop(Kit.amount(enchant.icon, Parts.enchant(enchant), { height = line, color = Parts.enchantColor(enchant), parent = magic }), 0.4)
	end
	local row = Kit.frame({ Size = UDim2.new(1, 0, 0, if compact then 32 else 46), LayoutOrder = 4, Parent = info }, { Kit.list(true, 0, "Center") })
	Kit.amount("Coin", Locale.t("perSecond", Format.number(Stats.petIncome(State.data, result.uid))), { height = if compact then 32 else 46, color = Theme.Coin, parent = row })
	if result.new then
		local tag = Kit.plate({
			color = Theme.Red,
			Name = "New",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, size * 0.44, 0.35, -size * 0.36),
			Size = UDim2.fromOffset(if compact then 82 else 118, if compact then 30 else 42),
			Rotation = 9,
			ZIndex = 4,
			Parent = shade,
		}).frame
		Kit.text(Locale.t("newPet"), if compact then 18 else 26, { Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, Parent = tag })
		Kit.pop(tag, 2.2)
	end
	Kit.pop(name, 0.5)
	if pet.rank >= 4 and Settings.effects() then
		Parts.confetti(shade)
	end

	local buttons = Kit.frame({
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -14 else -36),
		Size = UDim2.fromOffset(Kit.width - 24, bottom),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(true, if compact then 9 else 14, "Center") })
	local closed = false
	local function close(placed: string?)
		if not closed then
			closed = true
			shade:Destroy()
			hatching = false
			Overlay.busy:fire(false)
			Overlay.hatched:fire(placed)
		end
	end
	local function button(order: number, id: string, text: string, icon: string, tone: Color3, onClick: () -> ()): GuiObject
		return Kit.button({
			name = id,
			text = text,
			icon = icon,
			color = tone,
			textSize = if compact then 20 else 29,
			size = UDim2.fromOffset(if compact then 176 else 250, bottom),
			order = order,
			parent = buttons,
			onClick = onClick,
		}).frame
	end
	-- A free place in the yard, or the place of a pet that earns less.
	local uid = result.uid
	local free = Income.room(State.data) > 0
	local _, least = Income.weakest(State.data)
	if free or Stats.petIncome(State.data, uid) > least then
		Kit.targets.PlacePet = button(1, "Place", Locale.t(if free then "putOnBase" else "putInstead"), "Home", Theme.Lime, function()
			if State.request("placePet", uid, true) then
				Sound.play("equip")
				close(uid)
			end
		end)
	end
	button(2, "Sell", Locale.t("sellFor", Format.number(Stats.sellPrice(State.data, uid))), "Coin", Theme.Gold, function()
		if State.request("sellPet", uid) then
			Sound.play("coin")
			close()
		end
	end)
	button(3, "Keep", Locale.t("toBag"), "Bag", Theme.Blue, function()
		close()
	end)
	local nextEgg = Parts.bestEgg(State.data)
	if nextEgg then
		button(4, "More", Locale.t("openMore"), "Egg", Theme.Violet, function()
			close()
			Overlay.hatch(nextEgg)
		end)
	end
end

---------------------------------------------------------------- the altar
local ROUNDS = 2 -- the light runs past all enchantments so many times
local FAST, SLOW = 0.045, 0.3 -- seconds of the first and of the last step

-- Yields while the light runs over the enchantments and stops at the right one; a tap ends it at once.
local function roulette(shade: TextButton, id: string)
	local compact = Kit.compact
	local cell = if compact then 54 else 78
	local row = Kit.frame({
		Name = "Roulette",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -34 else -80),
		Size = UDim2.fromOffset((cell + 7) * #Enchants.List, cell),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(true, 7, "Center") })
	local tiles, target = {}, 1
	for i, enchant in Enchants.List do
		local tile = Kit.card({ color = enchant.color:Lerp(Theme.Dark, 0.35), at = false, Name = enchant.id, Size = UDim2.fromOffset(cell, cell), LayoutOrder = i, Parent = row })
		Kit.icon(enchant.icon, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), Parent = tile.frame })
		tiles[i] = tile
		if enchant.id == id then
			target = i
		end
	end
	local quick = false
	local tap = shade.Activated:Connect(function()
		quick = true
	end)
	local steps = ROUNDS * #tiles + target
	for step = 1, steps do
		if not shade.Parent then
			return
		elseif quick then
			step = steps
		end
		local tile = tiles[(step - 1) % #tiles + 1]
		for _, other in tiles do
			other.mark(other == tile, Theme.White)
		end
		Kit.pop(tile.frame, 1.2)
		Sound.play("beep", 0.9 + step / steps * 0.7)
		if quick then
			break
		end
		task.wait(FAST + (SLOW - FAST) * (step / steps) ^ 3)
	end
	tap:Disconnect()
	task.wait(0.35)
	row:Destroy()
end

-- Enchants a pet of the player for gems. The server draws the enchantment, the picture only shows it.
function Overlay.enchant(uid: string)
	local pet = Pets.ById[State.data.pets[uid] or ""]
	if hatching or not pet then
		return
	end
	local before: string? = State.data.enchants[uid]
	local old = Enchants.ById[before or ""]
	if Parts.canPay("gems", Enchants.COST) and old and old.factor >= Enchants.STRONG then
		if not Overlay.confirm(Locale.t("enchantAsk", Parts.enchant(old)), Locale.t("enchantWarn"), Locale.t("enchant"), Theme.Violet) then
			return
		end
	end
	hatching = true
	local ok, id = State.request("enchant", uid)
	local enchant = if ok then Enchants.ById[id] else nil
	local shade = if enchant then layer("Enchant", 0.06) else nil
	if not shade or not enchant then
		hatching = false
		return
	end
	Overlay.busy:fire(true)
	local compact = Kit.compact
	local size = if compact then 226 else 330
	local glow = halo(shade, Theme.Violet, 0.36)
	local view = portrait(shade, pet.id, before, size)
	roulette(shade, enchant.id)
	for _, item in { glow, view } :: { Instance } do
		item:Destroy()
	end

	Overlay.flash(0.9, Kit.tint(enchant.color, 0.4), 0.6)
	Sound.play(if enchant.factor >= Enchants.STRONG then "rare" else "reward")
	halo(shade, Kit.tint(enchant.color, 0.2), 0.36)
	portrait(shade, pet.id, enchant.id, size)
	if enchant.factor >= Enchants.STRONG and Settings.effects() then
		Parts.confetti(shade)
	end
	local bottom = if compact then 54 else 76
	local info = Kit.frame({
		Name = "Info",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -bottom - (if compact then 24 else 60)),
		Size = UDim2.fromOffset(700, if compact then 112 else 160),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(false, if compact then 0 else 3, "Center", "Bottom") })
	local tall = if compact then 48 else 70
	local title = Kit.frame({ Size = UDim2.new(1, 0, 0, tall), LayoutOrder = 1, Parent = info }, { Kit.list(true, 6, "Center") })
	Kit.pop(Kit.amount(enchant.icon, Parts.enchant(enchant), { height = tall, color = Parts.enchantColor(enchant), parent = title }), 0.4)
	Kit.text(Locale.pick(pet.name), if compact then 20 else 28, {
		Size = UDim2.new(1, 0, 0, if compact then 24 else 34),
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		LayoutOrder = 2,
		Parent = info,
	})
	local row = Kit.frame({ Size = UDim2.new(1, 0, 0, if compact then 32 else 46), LayoutOrder = 3, Parent = info }, { Kit.list(true, 0, "Center") })
	Kit.amount("Coin", Locale.t("perSecond", Format.number(Stats.petIncome(State.data, uid))), { height = if compact then 32 else 46, color = Theme.Coin, parent = row })

	local buttons = Kit.frame({
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, if compact then -14 else -36),
		Size = UDim2.fromOffset(Kit.width - 24, bottom),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(true, if compact then 9 else 14, "Center") })
	local function button(order: number, name: string, text: string, icon: string, color: Color3, again: boolean)
		Kit.button({
			name = name,
			text = text,
			icon = icon,
			color = color,
			enabled = not again or Parts.canPay("gems", Enchants.COST),
			textSize = if compact then 20 else 29,
			size = UDim2.fromOffset(if compact then 190 else 270, bottom),
			order = order,
			parent = buttons,
			onClick = function()
				if shade.Parent then
					shade:Destroy()
					hatching = false
					Overlay.busy:fire(false)
					if again then
						Overlay.enchant(uid)
					end
				end
			end,
		})
	end
	button(1, "Done", Locale.t("done"), "Check", Theme.Lime, false)
	button(2, "Again", Locale.t("enchantAgain", Enchants.COST), "Gem", Theme.Violet, true)
end

-- "While you were away": what the pets have earned; yields until the player takes it.
-- The gift for a new world. Yields until it is closed.
function Overlay.guardian(uid: string)
	local pet = Pets.ById[State.data.pets[uid] or ""]
	local shade = if pet then layer("Guardian", 0.25) else nil
	if not pet or not shade then
		return
	end
	local compact = Kit.compact
	local size = if compact then 190 else 320
	local color = Rarity.Color[pet.rarity]
	Overlay.flash(0.9, Kit.tint(color, 0.4), 0.6)
	Sound.play("rare")
	halo(shade, Kit.tint(color, 0.3), 0.36)
	portrait(shade, pet.model, nil, size)
	if Settings.effects() then
		Parts.confetti(shade)
	end
	local bottom = if compact then 54 else 76
	local info = Kit.frame({
		Name = "Info",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -bottom - (if compact then 24 else 60)),
		Size = UDim2.fromOffset(760, if compact then 140 else 200),
		ZIndex = 3,
		Parent = shade,
	}, { Kit.list(false, if compact then 0 else 3, "Center", "Bottom") })
	local function line(order: number, text: string, letters: number, tint: Color3?)
		Kit.text(text, letters, {
			Size = UDim2.new(1, 0, 0, letters * 1.2),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			TextColor3 = tint,
			LayoutOrder = order,
			Parent = info,
		})
	end
	line(1, Locale.t("guardianGift"), if compact then 20 else 29, Theme.Yellow)
	line(2, Locale.pick(pet.name), if compact then 36 else 54)
	line(3, Locale.t("guardianText"), if compact then 17 else 25, Parts.rarityColor(pet.rarity))
	local row = Kit.frame({ Size = UDim2.new(1, 0, 0, if compact then 32 else 46), LayoutOrder = 4, Parent = info }, { Kit.list(true, 0, "Center") })
	Kit.amount("Coin", Locale.t("perSecond", Format.number(Stats.petIncome(State.data, uid))), { height = if compact then 32 else 46, color = Theme.Coin, parent = row })
	local thread = coroutine.running()
	Kit.button({
		name = "Take",
		text = Locale.t("claim"),
		color = Theme.Lime,
		textSize = if compact then 25 else 34,
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, if compact then -14 else -36),
		size = UDim2.fromOffset(if compact then 230 else 320, bottom),
		parent = shade,
		onClick = function()
			if shade.Parent then
				shade:Destroy()
				task.spawn(thread)
			end
		end,
	}).frame.ZIndex =
		3
	coroutine.yield()
end

function Overlay.away(seconds: number, coins: number)
	local shade = layer("Away", 0.45)
	if not shade then
		return
	end
	local compact = Kit.compact
	local box, _, body = Kit.box({
		title = Locale.t("awayTitle"),
		color = Theme.Gold,
		align = CENTER,
		size = if compact then UDim2.fromOffset(440, 262) else UDim2.fromOffset(600, 360),
		parent = shade,
	})
	local hours, minutes = math.floor(seconds / 3600), math.max(1, math.floor(seconds % 3600 / 60))
	local height = if compact then 54 else 74
	Kit.text(Locale.t("awayText", if hours > 0 then Locale.t("hours", hours, minutes) else Locale.t("minutes", minutes)), if compact then 19 else 26, {
		Position = UDim2.fromOffset(0, if compact then 4 else 8),
		Size = UDim2.new(1, 0, 0, if compact then 46 else 64),
		TextWrapped = true,
		TextXAlignment = CENTER,
		FontFace = Theme.FontHeavy,
		Parent = body,
	})
	local size = if compact then 62 else 90
	local row = Kit.frame({
		Position = UDim2.fromOffset(0, if compact then 58 else 84),
		Size = UDim2.new(1, 0, 0, size),
		Parent = body,
	}, { Kit.list(true, 0, "Center") })
	local amount = Kit.amount("Coin", "+" .. Format.number(coins), { height = size, color = Theme.Coin, parent = row })
	local thread = coroutine.running()
	Kit.button({
		name = "Take",
		text = Locale.t("claim"),
		color = Theme.Lime,
		textSize = if compact then 25 else 34,
		anchor = Vector2.new(0.5, 1),
		position = UDim2.fromScale(0.5, 1),
		size = UDim2.fromOffset(if compact then 230 else 320, height),
		parent = body,
		onClick = function()
			if shade.Parent then
				shade:Destroy()
				task.spawn(thread)
			end
		end,
	})
	Kit.pop(box, 0.8)
	Kit.pop(amount, 0.4)
	Sound.play("reward")
	coroutine.yield()
end

function Overlay.rebirth(result: { gems: number, count: number })
	local shade, dark = layer("Rebirth", 1)
	if not shade then
		return
	end
	Sound.play("rebirth")
	if dark then
		Kit.tween(dark, 0.4, { BackgroundTransparency = 0.15 })
	end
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

-- The ground of a new world is on its way: its planet and a bar.
local function travelling(share: number)
	local shade = root and root:FindFirstChild("Travel")
	if share >= 1 then
		if shade then
			shade:Destroy()
		end
		return
	end
	if not shade then
		local world, new = Worlds.ById[tostring(player:GetAttribute("World"))], layer("Travel", 0.25)
		if not new or not world then
			return
		end
		shade = new
		halo(shade, Parts.worldColor(world.id))
		Kit.icon(
			"Planet" .. world.id,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(220, 220), ZIndex = 2, Parent = shade }
		)
		Kit.text(Locale.pick(world.name), 44, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.42, 112),
			Size = UDim2.fromOffset(700, 52),
			TextXAlignment = CENTER,
			FontFace = Theme.FontHeavy,
			ZIndex = 3,
			Parent = shade,
		})
		local bar = Kit.frame({
			Name = "Bar",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.42, 172),
			Size = UDim2.fromOffset(300, 20),
			BackgroundColor3 = Color3.fromHex("1B1B2E"),
			corner = 7,
			stroke = { Theme.Black, 3 },
			ZIndex = 3,
			Parent = shade,
		})
		Kit.frame({ Name = "Fill", gradient = { Color3.fromHex("A8FF5E"), Color3.fromHex("4FD12B") }, corner = 7, ZIndex = 3, Parent = bar })
	end
	local fill = shade and shade:FindFirstChild("Fill", true)
	if fill and fill:IsA("Frame") then
		fill.Size = UDim2.fromScale(math.clamp(share, 0.05, 1), 1)
	end
end

function Overlay.start()
	root = Kit.screen("Overlay", 40)
	Scenery.loading:connect(travelling)
	flash = Kit.cover({ Name = "Flash", BackgroundColor3 = Theme.White, BackgroundTransparency = 1, ZIndex = 10, Parent = root })
end

return Overlay
