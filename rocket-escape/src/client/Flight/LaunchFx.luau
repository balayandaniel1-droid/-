--!strict
-- Lift-off scenes: every rocket has its own way to leave the pad. And the landing, the same for all.
-- charge(k, stage)  k = 0..1 during the countdown, returns the offset of the rocket on the pad
-- path(t, stage)    t = seconds after lift-off, returns the offset from the pad
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Rockets = require(ReplicatedStorage.Shared.Config.Rockets)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local FlightModel = require(ReplicatedStorage.Shared.FlightModel)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local Exhaust = require(script.Parent.Exhaust)

export type Stage = {
	pad: CFrame,
	rocket: Rockets.Rocket,
	model: Model,
	exhaust: Exhaust.Exhaust,
	folder: Folder,
	liftoff: number, -- server time; of a landing: when it begins
	shake: number, -- the camera reads this
	flash: number, -- 0..1, white screen, the UI reads this
	marks: { [string]: boolean },
	wide: number, -- how much bigger than the first rocket
	smoke: Color3,
	nextPuff: number, -- time of the next cloud of smoke
	dead: boolean,
}
type Style = {
	charge: (number, Stage) -> CFrame,
	path: (number, Stage) -> CFrame,
	power: (number) -> number, -- flame power by time, negative before lift-off
	view: View?,
}
-- For a scene that needs room: the camera looks at a point over the pad from farther away until some second.
export type View = { at: Vector3, far: number, till: number }

local LaunchFx = {}
local WATCHED = 6 -- the player sees the lift-off scene, everybody else sees the rocket climb this long
local TOUCH = 1.45 -- seconds of a landing until the rocket stands
local FALL = 74 -- studs above the pad where it begins
local container = Instance.new("Folder")
container.Name = "Launches"

local function once(stage: Stage, name: string): boolean
	if stage.marks[name] then
		return false
	end
	stage.marks[name] = true
	return true
end

---------------------------------------------------------------- pieces shared by the styles
local function shape(stage: Stage, kind: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, transparency: number?): Part
	local part = Instance.new("Part")
	part.Shape = kind
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = transparency or 0
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = stage.folder
	return part
end

local function tween(item: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(item, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(item, seconds + 0.1)
end

-- A cloud of smoke: rolls away, grows and melts.
local function puff(stage: Stage, from: Vector3, to: Vector3, small: number, big: number, seconds: number)
	local part = Models.piece("Smoke", stage.smoke, stage.folder)
	if part then
		local shape0 = part.Size / 4
		local turn = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		part.Size = shape0 * small
		part.CFrame = CFrame.new(from) * turn
		TweenService
			:Create(
				part,
				TweenInfo.new(seconds, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Size = shape0 * big, CFrame = CFrame.new(to) * turn * CFrame.Angles(1, 0.6, 0) }
			)
			:Play()
		TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		Debris:AddItem(part, seconds + 0.1)
	end
end

-- A cloud that rolls over the ground. The ones that come towards the camera (-Z of the pad) stay near and small,
-- otherwise they would cover the whole picture.
local function roll(stage: Stage, angle: number, far: number, big: number, seconds: number)
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local k = 1 - math.clamp(-out.Z, 0, 1) * 0.65
	local from = stage.pad * (out * 3 * stage.wide + Vector3.new(0, 1, 0))
	local to = from + stage.pad:VectorToWorldSpace(out) * far * k * stage.wide + Vector3.new(0, math.random() * 4 * k, 0)
	puff(stage, from, to, 1.6 * stage.wide, big * k * stage.wide, seconds)
end

-- Smoke of the engines: steam before the start, clouds rolling over the pad, then a column behind the rocket.
local function smoke(stage: Stage, t: number)
	if t < stage.nextPuff or t > 3.4 or not Settings.effects() then
		return
	end
	local thin = if Settings.low() then 1.8 else 1
	local angle = math.random() * math.pi * 2
	local root = stage.model.PrimaryPart
	if t < -1.3 then
		stage.nextPuff = t + 0.24 * thin
		roll(stage, angle, 9, 3, 1.4)
	elseif t < 0.7 then
		stage.nextPuff = t + 0.055 * thin
		roll(stage, angle, math.random(12, 22) + math.max(t, 0) * 8, math.random(7, 11), 2.1)
	end
	if t >= 0 and root then
		if t >= 0.7 then
			stage.nextPuff = t + 0.055 * thin
		end
		-- the column begins where the flame ends
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local from = root.CFrame * Vector3.new(0, -9 * stage.wide, 0) + out
		if from.Y > stage.pad.Y then
			puff(stage, from, from + out * 3 - Vector3.new(0, 6, 0), 2.4 * stage.wide, math.random(7, 10) * stage.wide, 1.9)
		end
	end
end

local FLAT = CFrame.Angles(0, 0, math.rad(90))

-- A flat ring of light running over the ground.
local function shockwave(stage: Stage, radius: number, color: Color3, seconds: number, y: number?)
	if Settings.effects() then
		local at = stage.pad * CFrame.new(0, y or 0.4, 0) * FLAT
		tween(shape(stage, Enum.PartType.Cylinder, Vector3.new(0.5, 6, 6), at, color, 0.25), seconds, { Size = Vector3.new(0.2, radius * 2, radius * 2), Transparency = 1 })
	end
end

local function sphere(stage: Stage, from: number, to: number, color: Color3, seconds: number, y: number, transparency: number?)
	if Settings.effects() then
		local part = shape(stage, Enum.PartType.Ball, Vector3.one * from, stage.pad * CFrame.new(0, y, 0), color, transparency or 0.35)
		tween(part, seconds, { Size = Vector3.one * to, Transparency = 1 })
	end
end

local function bolt(stage: Stage, color: Color3)
	if not Settings.effects() then
		return
	end
	local rng = Random.new()
	local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(8, 15)
	local from = (stage.pad * CFrame.new(math.cos(angle) * distance, 70, math.sin(angle) * distance)).Position
	local goal = (stage.pad * CFrame.new(math.cos(angle) * distance * 0.6, 0, math.sin(angle) * distance * 0.6)).Position
	local last = from
	for i = 1, 7 do
		local spread = if i == 7 then Vector3.zero else Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4))
		local point = from:Lerp(goal, i / 7) + spread
		local length = (point - last).Magnitude
		tween(shape(stage, Enum.PartType.Block, Vector3.new(0.6, 0.6, length), CFrame.lookAt(last:Lerp(point, 0.5), point), color), 0.3, { Transparency = 1 })
		last = point
	end
end

local function cubes(stage: Stage, count: number, color: Color3, inward: boolean)
	if not Settings.effects() then
		return
	end
	local rng = Random.new()
	for _ = 1, count do
		local far = stage.pad * CFrame.new(rng:NextNumber(-22, 22), rng:NextNumber(2, 28), rng:NextNumber(-22, 22))
		local near = stage.pad * CFrame.new(rng:NextNumber(-3, 3), rng:NextNumber(4, 14), rng:NextNumber(-3, 3))
		local size = Vector3.one * rng:NextNumber(0.6, 1.8)
		local part = shape(stage, Enum.PartType.Block, size, if inward then far else near, color, 0.1)
		tween(part, 0.6, { CFrame = (if inward then near else far) * CFrame.Angles(2, 3, 1), Transparency = 1, Size = size * 0.3 })
	end
end

---------------------------------------------------------------- motion helpers
local function shiver(k: number, amount: number): CFrame
	local t = os.clock() * 47
	return CFrame.new(math.sin(t) * amount * k, 0, math.cos(t * 1.3) * amount * k)
end
local function rise(t: number, start: number, acceleration: number): number
	return start * t + acceleration * t * t
end
local function ramp(low: number, high: number): (number) -> number
	return function(t)
		return if t < -1.4 then 0 elseif t < 0 then low * (t + 1.4) / 1.4 else math.min(high, low + t * high)
	end
end
local function calm(k: number): CFrame
	return shiver(math.max(0, k - 0.6) * 2.5, 0.12)
end

local STYLES: { [string]: Style } = {
	-- Starter Rocket: smoke, a short push, a small wobble of a beginner.
	Classic = {
		charge = calm,
		path = function(t)
			return CFrame.new(0, rise(t, 0, 16), 0) * CFrame.Angles(math.sin(t * 5) * 0.07 * math.exp(-t * 0.5), 0, math.cos(t * 4) * 0.07 * math.exp(-t * 0.5))
		end,
		power = ramp(0.7, 1.4),
	},
	-- Mini Explorer: crouches and jumps off like a ball.
	Hop = {
		charge = function(k)
			return CFrame.new(0, math.abs(math.sin(k * math.pi * 5)) * 1.8 * k, 0)
		end,
		path = function(t, stage)
			if t < 0.7 then
				return CFrame.new(0, math.sin(t / 0.7 * math.pi) * 9, 0)
			end
			if once(stage, "bounce") then
				shockwave(stage, 24, stage.rocket.trail[1], 0.5)
				stage.exhaust:burst(25)
			end
			return CFrame.new(0, rise(t - 0.7, 14, 24), 0) * CFrame.Angles(0, t * 3, 0)
		end,
		power = ramp(0.5, 1.5),
	},
	-- Blue Comet: no warm-up, one frame of silence and it is gone.
	Dart = {
		charge = function(k)
			return CFrame.new(0, -0.8 * k * k, 0)
		end,
		path = function(t, stage)
			if once(stage, "dart") then
				shockwave(stage, 34, stage.rocket.trail[2], 0.45)
				sphere(stage, 4, 20, stage.rocket.trail[1], 0.4, 4)
			end
			return CFrame.new(0, rise(t, 90, 8), 0)
		end,
		power = function(t)
			return if t < -0.15 then 0 else 1.9
		end,
	},
	-- Thunder X: lightning strikes the pad during the countdown.
	Thunder = {
		charge = function(k, stage)
			for i = 1, 5 do
				if k > 0.35 + i * 0.12 and once(stage, "bolt" .. i) then
					bolt(stage, stage.rocket.trail[1])
					stage.shake = 0.6
				end
			end
			return shiver(k, 0.2)
		end,
		path = function(t, stage)
			if once(stage, "thunder") then
				for _ = 1, 3 do
					bolt(stage, stage.rocket.trail[1])
				end
				stage.flash = 0.7
			end
			return CFrame.new(0, rise(t, 12, 30), 0)
		end,
		power = ramp(0.9, 1.8),
	},
	-- Space Runner: leans like a shuttle and rolls onto its course.
	Shuttle = {
		charge = function(k)
			return CFrame.Angles(math.rad(-3) * math.max(0, k - 0.8) * 5, 0, 0)
		end,
		path = function(t)
			local lean = math.clamp((t - 0.6) / 1.6, 0, 1)
			return CFrame.new(0, rise(t, 1, 15), -lean * lean * 18) * CFrame.Angles(-lean * 0.45, lean * math.pi, 0)
		end,
		power = ramp(1, 1.6),
	},
	-- Falcon Pro: hovers over the pad for a second, exactly level, then burns.
	Precision = {
		charge = function()
			return CFrame.identity
		end,
		path = function(t, stage)
			if t < 0.9 then
				return CFrame.new(0, 7 * (1 - (1 - t / 0.9) ^ 3), 0)
			end
			if once(stage, "burn") then
				shockwave(stage, 26, stage.rocket.trail[2], 0.5, 6)
			end
			return CFrame.new(0, 7 + rise(t - 0.9, 0, 34), 0)
		end,
		power = function(t)
			return if t < -0.8 then 0 elseif t < 0.9 then 0.7 else 1.8
		end,
	},
	-- Nebula: climbs along a spiral of stars.
	Spiral = {
		charge = function(k)
			return CFrame.new(0, k * 1.6, 0) * CFrame.Angles(0, k * k * 8, 0)
		end,
		path = function(t)
			local radius = math.min(t * 6, 9)
			local angle = t * 5
			return CFrame.new(math.cos(angle) * radius - radius, 1.6 + rise(t, 5, 15), math.sin(angle) * radius) * CFrame.Angles(0, 8 + angle, 0)
		end,
		power = ramp(0.8, 1.5),
	},
	-- Titan: the ground shakes long before it moves.
	Heavy = {
		charge = function(k, stage)
			stage.shake = math.max(stage.shake, k * 0.8)
			for i = 1, 3 do
				if k > 0.25 * i and once(stage, "quake" .. i) then
					shockwave(stage, 18 + i * 9, Color3.fromHex("FF8A2B"), 0.8)
				end
			end
			return shiver(k, 0.35)
		end,
		path = function(t, stage)
			stage.shake = math.max(stage.shake, 1.2 - t * 0.3)
			return CFrame.new(0, rise(t, 1.5, 9), 0) * shiver(1 - t / 3, 0.3)
		end,
		power = ramp(1.4, 2),
	},
	-- Galaxy Rider: floats up on its ring and slides away.
	Hover = {
		charge = function(k)
			return CFrame.new(0, 5 * k * k + math.sin(k * 20) * 0.3, 0)
		end,
		path = function(t, stage)
			if once(stage, "ring") then
				shockwave(stage, 30, stage.rocket.trail[2], 0.7, 5)
			end
			return CFrame.new(math.sin(t * 2) * 6, 5 + rise(t, 8, 20), 0) * CFrame.Angles(0, t * 2, math.sin(t * 2) * -0.3)
		end,
		power = ramp(0.6, 1.5),
	},
	-- Solar Flare: a small sun flares up around it.
	Ignite = {
		charge = function(k, stage)
			for i = 1, 4 do
				if k > 0.2 * i and once(stage, "flare" .. i) then
					sphere(stage, 5, 12 + i * 4, stage.rocket.trail[2], 0.7, 9, 0.5)
				end
			end
			return CFrame.new(0, k, 0) * CFrame.Angles(0, k * 3, 0)
		end,
		path = function(t, stage)
			if once(stage, "sun") then
				sphere(stage, 10, 70, stage.rocket.trail[1], 0.9, 9, 0.15)
				shockwave(stage, 46, stage.rocket.trail[2], 0.8)
				stage.flash = 0.9
			end
			return CFrame.new(0, 1 + rise(t, 18, 26), 0) * CFrame.Angles(0, 3 + t * 6, 0)
		end,
		power = ramp(1, 2),
	},
	-- Cosmic Beast: breathes, crouches and leaps after its prey.
	Roar = {
		charge = function(k)
			return CFrame.new(0, math.sin(k * 25) * 0.4 - math.max(0, k - 0.8) * 8, 0) * CFrame.Angles(math.sin(k * 25) * 0.05, 0, 0)
		end,
		path = function(t, stage)
			if once(stage, "roar") then
				stage.shake = 1.4
				for i = 1, 3 do
					task.delay(i * 0.09, sphere, stage, 6, 24 + i * 8, stage.rocket.trail[1], 0.5, 8, 0.6)
				end
			end
			return CFrame.new(math.sin(t * 6) * 3, rise(t, 26, 17), 0) * CFrame.Angles(0, math.sin(t * 6) * 0.4, math.sin(t * 6) * -0.35)
		end,
		power = ramp(0.8, 1.6),
	},
	-- Quantum X: blinks from place to place.
	Glitch = {
		charge = function(k, stage)
			if k > 0.5 and math.floor(k * 24) % 4 == 0 then
				local slot = math.floor(k * 24)
				if once(stage, "glitch" .. slot) then
					cubes(stage, 6, stage.rocket.trail[2], false)
				end
				return CFrame.new(math.sin(slot * 7) * 5, 0, math.cos(slot * 5) * 5)
			end
			return CFrame.identity
		end,
		path = function(t, stage)
			local jump = math.floor(t * 5)
			if once(stage, "jump" .. jump) then
				cubes(stage, 10, stage.rocket.trail[2], false)
			end
			return CFrame.new(math.sin(jump * 9) * 7, jump * jump * 0.6 + jump * 3 + t * 3, math.cos(jump * 9) * 7)
		end,
		power = ramp(0.8, 1.5),
	},
	-- Dark Matter: swallows the light, then throws itself out.
	Implode = {
		charge = function(k, stage)
			for i = 1, 6 do
				if k > 0.14 * i and once(stage, "pull" .. i) then
					cubes(stage, 8, stage.rocket.trail[1], true)
				end
			end
			return CFrame.new(0, 4 * k, 0) * CFrame.Angles(0, k * k * 14, 0)
		end,
		path = function(t, stage)
			if t < 0.35 then
				return CFrame.new(0, 4 - t * 6, 0)
			end
			if once(stage, "implode") then
				sphere(stage, 40, 2, Color3.fromHex("2A1458"), 0.35, 8, 0.2)
				task.delay(0.12, sphere, stage, 3, 60, stage.rocket.trail[1], 0.8, 8, 0.3)
				shockwave(stage, 50, stage.rocket.trail[1], 0.9)
				stage.shake = 1.5
			end
			return CFrame.new(0, 2 + rise(t - 0.35, 70, 14), 0)
		end,
		power = function(t)
			return if t < 0.35 then 0 else 1.8
		end,
	},
	-- Infinity: draws a loop before leaving.
	Loop = {
		charge = function(k)
			return CFrame.new(0, k * 2, 0) * CFrame.Angles(0, k * 6, 0)
		end,
		path = function(t)
			local start, seconds, radius = 0.45, 1.15, 12
			local height = 2 + 44 * math.min(t, start)
			if t < start then
				return CFrame.new(0, height, 0)
			end
			local k = (t - start) / seconds
			if k < 1 then
				local angle = k * math.pi * 2
				return CFrame.new(radius * (1 - math.cos(angle)), height + radius * math.sin(angle) + k * 10, 0) * CFrame.Angles(0, 0, -angle)
			end
			return CFrame.new(0, height + 10 + rise(t - start - seconds, 66, 24), 0)
		end,
		power = ramp(1, 1.8),
		view = { at = Vector3.new(9, 21, 0), far = 1.75, till = 1.6 },
	},
	-- Universe One: everything gathers into a point and begins again.
	BigBang = {
		charge = function(k, stage)
			for i = 1, 5 do
				if k > 0.16 * i and once(stage, "gather" .. i) then
					cubes(stage, 10, if i % 2 == 0 then stage.rocket.trail[1] else stage.rocket.trail[2], true)
					sphere(stage, 30 - i * 4, 3, stage.rocket.trail[2], 0.6, 12, 0.6)
				end
			end
			return CFrame.new(0, 3 * k, 0) * CFrame.Angles(0, k * k * 10, 0)
		end,
		path = function(t, stage)
			if once(stage, "bang") then
				stage.flash = 1
				stage.shake = 2
				for i, hex in { "FFFFFF", "65DFFF", "824DFF", "FFD34E" } do
					task.delay((i - 1) * 0.1, sphere, stage, 6, 60 + i * 22, Color3.fromHex(hex), 1.1, 12, 0.45)
					task.delay((i - 1) * 0.12, shockwave, stage, 40 + i * 12, Color3.fromHex(hex), 1, nil)
				end
			end
			return CFrame.new(0, 3 + rise(t, 10, 32), 0) * CFrame.Angles(0, 10 + t * 4, 0)
		end,
		power = ramp(1.2, 2),
	},
}

function LaunchFx.has(style: string): boolean
	return STYLES[style] ~= nil
end

-- Position of the rocket relative to the pad at the given time after lift-off.
function LaunchFx.offset(stage: Stage, t: number): CFrame
	local style = STYLES[stage.rocket.launch] or STYLES.Classic
	return if t < 0 then style.charge(math.clamp(1 + t / GameConfig.COUNTDOWN, 0, 1), stage) else style.path(t, stage)
end

function LaunchFx.view(stage: Stage): View?
	return (STYLES[stage.rocket.launch] or STYLES.Classic).view
end

-- A rocket on the pad; step(t, dt) runs every frame with the seconds since `start`.
local function build(pad: CFrame, rocketId: string, start: number, step: (Stage, number, number) -> ()): Stage
	local rocket = Rockets.ById[rocketId] or Rockets.List[1]
	local folder = Instance.new("Folder")
	folder.Name = "Launch"
	folder.Parent = container
	local model = Models.create(rocket.id, pad, { dynamic = true, parent = folder })
	local info = Models.info(rocket.id)
	local stage: Stage = {
		pad = pad,
		rocket = rocket,
		model = model,
		exhaust = Exhaust.attach(model.PrimaryPart :: BasePart, rocket.id, 1),
		folder = folder,
		liftoff = start,
		shake = 0,
		flash = 0,
		marks = {},
		wide = if info then math.clamp(info.size.X / 9, 0.85, 1.6) else 1,
		smoke = Color3.new(1, 1, 1):Lerp(rocket.trail[2], 0.1),
		nextPuff = -99,
		dead = false,
	}
	local connection: RBXScriptConnection
	connection = RunService.PreRender:Connect(function(dt)
		if stage.dead then
			connection:Disconnect()
			return
		end
		stage.shake = math.max(0, stage.shake - dt * 1.5)
		stage.flash = math.max(0, stage.flash - dt * 1.6)
		step(stage, Workspace:GetServerTimeNow() - start, dt)
	end)
	return stage
end

-- Puts the rocket on the pad and plays the lift-off. onDone runs after the scene.
function LaunchFx.play(pad: CFrame, rocketId: string, liftoff: number, onDone: (() -> ())?): Stage
	return build(pad, rocketId, liftoff, function(stage, t)
		local style = STYLES[stage.rocket.launch] or STYLES.Classic
		Models.move(stage.model, pad * LaunchFx.offset(stage, t))
		stage.exhaust:set(style.power(t))
		smoke(stage, t)
		if t > -1.4 and once(stage, "smoke") then
			stage.exhaust:smoke(true)
		end
		if t >= 0 and once(stage, "liftoff") then
			stage.exhaust:burst(30)
			stage.shake = math.max(stage.shake, 1.1)
			shockwave(stage, 34, Color3.fromHex("FFFFFF"), 0.7)
			if Settings.effects() then
				for i = 1, if Settings.low() then 9 else 18 do
					roll(stage, i * 2.4, 20 + i % 3 * 6, 10 + i % 5 * 1.3, 2.8)
				end
			end
		end
		if t > 1.2 and once(stage, "clear") then
			stage.exhaust:smoke(false)
		end
		if t >= (if onDone then FlightModel.LIFTOFF else WATCHED) and once(stage, "done") then
			if onDone then
				onDone()
			else
				LaunchFx.stop(stage)
			end
		end
	end)
end

---------------------------------------------------------------- landing
-- Where the eggs come to lie: on the ground in front of the pad.
local NEST = { Vector3.new(-1, -2.4, -25), Vector3.new(4.6, -2.4, -23.5) }
LaunchFx.NEST = NEST[1]
local EGG = 1.7 -- scale

-- An egg jumps out of the rocket, bounces twice and lies there.
local function eggPath(from: Vector3, to: Vector3, t: number): Vector3
	local flight, first, second = 0.55, 0.3, 0.2
	if t < flight then
		local k = t / flight
		return from:Lerp(to, k) + Vector3.new(0, 4 * 9 * k * (1 - k), 0)
	end
	t -= flight
	local high, k = if t < first then 2.4 else 0.8, if t < first then t / first else (t - first) / second
	return to + Vector3.new(0, if k < 1 then 4 * high * k * (1 - k) else 0, 0)
end

-- The rocket comes back to the pad on its flame. eggs: models that jump out of it. onDone runs when all of it is over;
-- without onDone the rocket is taken away by itself.
function LaunchFx.land(pad: CFrame, rocketId: string, eggs: { string }, onDone: (() -> ())?): Stage
	local info = Models.info(rocketId)
	local tall = if info then info.size.Y else 20
	local shown: { Model } = {}
	return build(pad, rocketId, Workspace:GetServerTimeNow(), function(stage, t)
		local left = math.max(0, 1 - t / TOUCH)
		local height = FALL * left * left
		local lean = math.sin(t * 5) * 0.06 * left
		Models.move(stage.model, pad * CFrame.new(0, height, 0) * CFrame.Angles(lean, 0, lean * 0.7))
		stage.exhaust:set(if left > 0 then 0.8 + left * 0.8 else 0)
		if left > 0 and height < 30 and t >= stage.nextPuff and Settings.effects() then
			stage.nextPuff = t + (if Settings.low() then 0.1 else 0.05)
			roll(stage, math.random() * math.pi * 2, math.random(14, 24), math.random(6, 9), 1.5)
		end
		if left == 0 and once(stage, "touch") then
			stage.shake = 0.8
			shockwave(stage, 26, Color3.fromHex("FFFFFF"), 0.5)
			if Settings.effects() then
				for i = 1, if Settings.low() then 6 else 12 do
					roll(stage, i * 2.4, 18 + i % 3 * 5, 7 + i % 4, 1.8)
				end
			end
		end
		for i, name in eggs do
			local since = t - TOUCH - 0.1 - (i - 1) * 0.16
			local to = NEST[i]
			if since > 0 and to then
				local egg = shown[i]
				if not egg then
					egg = Models.create(name, pad, { scale = EGG, dynamic = true, parent = stage.folder })
					shown[i] = egg
				end
				local at = eggPath(Vector3.new(0, tall * 0.3 - 2, -3), to, since)
				local rock = math.sin(t * 9) * 0.12 * math.clamp(1.6 - since, 0, 1)
				Models.move(egg, pad * CFrame.new(at) * CFrame.Angles(0, math.min(since, 0.55) * 11.4, rock))
				if since > 0.55 and once(stage, "egg" .. i) then
					local colour = stage.rocket.trail[1]
					tween(
						shape(stage, Enum.PartType.Cylinder, Vector3.new(0.3, 3, 3), pad * CFrame.new(to + Vector3.new(0, 0.3, 0)) * FLAT, colour, 0.2),
						0.5,
						{ Size = Vector3.new(0.15, 15, 15), Transparency = 1 }
					)
				end
			end
		end
		if t >= FlightModel.LANDING and once(stage, "done") then
			if onDone then
				onDone()
			else
				LaunchFx.stop(stage)
			end
		end
	end)
end

-- smoke: seconds the clouds stay after the rocket has gone
function LaunchFx.stop(stage: Stage, smokeTime: number?)
	if not stage.dead then
		stage.dead = true
		stage.model:Destroy()
		if smokeTime then
			Debris:AddItem(stage.folder, smokeTime)
		else
			stage.folder:Destroy()
		end
	end
end

function LaunchFx.start()
	container.Parent = Workspace
end

return LaunchFx
