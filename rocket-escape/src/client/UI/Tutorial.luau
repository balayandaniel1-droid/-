--!strict
-- First minutes: greeting, launch, the egg, a pet that earns coins, first upgrade, second flight. Never blocks the controls.
-- The step follows from the profile, so a rejoining player continues where he stopped.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Upgrades = require(ReplicatedStorage.Shared.Config.Upgrades)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Flight = require(Client.Flight.Flight)
local Cinema = require(Client.Story.Cinema)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local FlightHud = require(script.Parent.FlightHud)
local Overlay = require(script.Parent.Overlay)
local Parts = require(script.Parent.Parts)

local player = Players.LocalPlayer
local Tutorial = {}
-- text: words in the bubble; target: the element the hand points at (Kit.targets); button: text of the button in the bubble
type Step = { text: string?, icon: string?, target: string?, button: string? }
local STEPS: { [string]: Step } = {
	hello = { text = "tutHello", icon = "Robot", button = "next" },
	launch = { text = "tutLaunch", icon = "Robot", target = "Launch" },
	result = { target = "OpenEgg" },
	egg = { text = "tutEgg", icon = "EggEarth1", target = "Egg" },
	place = { target = "PlacePet" },
	stand = { text = "tutStand", icon = "StoneGolem", target = "Pets" },
	earn = { text = "tutEarn", icon = "StoneGolem", target = "Launch" },
	upgrade = { text = "tutUpgrade", icon = "Robot", target = "Upgrades" },
	buy = { target = "BuyUpgrade" },
	again = { text = "tutAgain", icon = "EggEarth3", target = "Launch" },
}
local cheapest = math.huge -- price of the first upgrade
for _, upgrade in Upgrades.List do
	cheapest = math.min(cheapest, Upgrades.price(upgrade.id, 0))
end

local root: Frame? = nil
local bubble: Frame? = nil
local current: string? = nil
local seen: { [string]: boolean } = {}
local finished, results, hatching = false, false, false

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
	Kit.pop(frame, 0.7)
	Sound.play("open")
end

local function step(data: any): string?
	local stats, window = data.stats, Kit.openWindow()
	if stats.launches >= 2 and stats.upgradesBought > 0 then
		finished = true
		return nil
	elseif Cinema.playing and not hatching then
		return nil
	elseif hatching then
		return if stats.petsHatched <= 1 then "place" else nil
	elseif Flight.phase ~= "idle" then
		return nil
	elseif results then
		return if stats.petsHatched == 0 then "result" else nil
	elseif window then
		return if window == "Upgrades" and stats.upgradesBought == 0 then "buy" else nil
	elseif stats.petsHatched == 0 then
		if Parts.eggCount(data) > 0 then
			return "egg"
		end
		return if stats.launches == 0 and not seen.hello then "hello" else "launch"
	elseif #data.yard == 0 then
		return if next(data.pets) then "stand" else "again"
	elseif stats.upgradesBought == 0 and data.coins < cheapest then
		return "earn"
	end
	return if stats.upgradesBought == 0 then "upgrade" else "again"
end

update = function()
	local data = State.data
	local id = if data and not finished then step(data) else nil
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
	Cinema.changed:connect(update)
	Overlay.busy:connect(function(on)
		hatching = on
		update()
	end)
	FlightHud.closed:connect(function()
		results = false
		update()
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
	end)
	update()
end

return Tutorial
