--!strict
-- The whole launch on the client: request, countdown, lift-off, the way up, landing.
-- Nobody steers: the server has drawn the plan of the flight, this module shows it. What the flight brings
-- comes from the server as well ("result").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local FlightModel = require(Shared.FlightModel)
local GameConfig = require(Shared.Config.GameConfig)
local Eggs = require(Shared.Config.Eggs)
local ModelInfo = require(Shared.ModelInfo)
local Client = script.Parent.Parent
local Signal = require(Client.Core.Signal)
local State = require(Client.Core.State)
local Settings = require(Client.Core.Settings)
local Sound = require(Client.Core.Sound)
local AtmosphereController = require(Client.World.Atmosphere)
local Scenery = require(Client.World.Scenery)
local LaunchFx = require(script.Parent.LaunchFx)
local Scene = require(script.Parent.Scene)
local Sights = require(script.Parent.Sights)

local player = Players.LocalPlayer
local RENDER_NAME = "RocketEscapeFlight"
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local CLOUD = Color3.fromHex("F4FAFF")
local WATCH = 900 -- launches of others are shown from this distance

type Phase = "idle" | "countdown" | "liftoff" | "flight" | "landing"

local Flight = {
	phase = "idle" :: Phase,
	info = nil :: any,
	curve = nil :: FlightModel.Curve?,
	point = nil :: FlightModel.Point?, -- where the rocket is in this frame
	stage = nil :: LaunchFx.Stage?,
	veil = 0, -- 0..1, how much a cloud covers the whole screen
	veilColor = WHITE,
	changed = Signal.new(), -- phase
	reached = Signal.new(), -- the egg (Config/Eggs) whose ring the rocket has passed
	finished = Signal.new(), -- result of the server, after the landing
}

local scene: Scene.Scene? = nil
local flying = false -- the scene is on the screen, not the pad
local eyeNow, aimNow = Vector3.zero, Vector3.zero -- the camera of the last frame, without shaking
local ending = 0 -- part of the veil that hides the way home
local flash, flashColor = 0, WHITE -- light of a gate
local fogged, inSpace, zone, boosting = false, false, "", false
local shake = 0
local engine: Sound? = nil
local requesting, skipping, hurry = false, false, false
local run = 0

local function setPhase(phase: Phase)
	Flight.phase = phase
	Flight.changed:fire(phase)
end

local function hideCharacter(hidden: boolean)
	local character = player.Character
	for _, item in if character then character:GetDescendants() else {} do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function shakeOffset(amount: number): CFrame
	if amount < 0.01 or Settings.get("shake") == false then
		return CFrame.identity
	end
	local t = os.clock() * 31
	return CFrame.new(math.noise(t, 0, 0) * amount, math.noise(0, t, 0) * amount, 0) * CFrame.Angles(0, 0, math.noise(0, 0, t) * amount * 0.03)
end

-- The camera of Roblox keeps the direction it finds, so it is put behind the player.
local ahead: Vector3? = nil -- where the player looks, as the server said
local function lookAhead()
	local camera, character = Workspace.CurrentCamera, player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if camera and root and root:IsA("BasePart") then
		local look = ahead or root.CFrame.LookVector
		local at = root.Position + UP * 2
		camera.CFrame = CFrame.lookAt(at - look * 13 + UP * 4, at)
	end
end

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

---------------------------------------------------------------- camera on the pad
-- Countdown: a low slow arc between the terminals. After lift-off the camera rises with the rocket
-- and looks down at the island that gets smaller.
local function padCamera(camera: Camera, t: number)
	local stage = Flight.stage
	local root = stage and stage.model.PrimaryPart
	if not stage or not root then
		return
	end
	local tall = ModelInfo[stage.rocket.id].size.Y
	local far = 1 / Scene.scale(stage.rocket.id)
	local k = smooth(1 + t / GameConfig.COUNTDOWN)
	local view = LaunchFx.view(stage)
	local wide = if view then smooth((t + 1.5) / 1.5) else 0
	local away = 1 + wide * (if view then view.far - 1 else 0)
	local eye = stage.pad * CFrame.Angles(0, 0.45 - k * 0.7, 0) * Vector3.new(0, 4 + k * 2, -(8 + tall * 1.05) * (1.2 - k * 0.2) * away)
	local aim = stage.pad * Vector3.new(0, tall * 0.52, 0)
	local fov = 62
	if view then
		aim = aim:Lerp(stage.pad * view.at, wide)
	end
	if t >= 0 then
		local center, back = root.CFrame * Vector3.new(0, tall / 2, 0), stage.pad.LookVector
		local late = if view then view.till - 0.4 else 0.9
		local rise = smooth((t - late) / (2.6 - late))
		if not view then
			aim = center
		end
		eye = eye:Lerp(center + back * (15 * far) + UP * (17 * far), rise)
		aim = aim:Lerp(center - back * (6 * far) - UP * (4 * far), rise)
		fov = 62 + rise * 4
	end
	eyeNow, aimNow = eye, aim
	camera.CFrame = CFrame.lookAt(eye, aim) * shakeOffset(stage.shake)
	camera.FieldOfView = fov
end

-- Landing: from where the player waits for the rocket; at the end a closer look at the egg.
local function landCamera(camera: Camera)
	local stage = Flight.stage
	local root = stage and stage.model.PrimaryPart
	if not stage or not root then
		return
	end
	local t = Workspace:GetServerTimeNow() - stage.liftoff
	local tall = ModelInfo[stage.rocket.id].size.Y
	local eye = stage.pad * Vector3.new(10, 1.5, -(32 + tall * 0.5))
	local rocket, rest = root.CFrame * Vector3.new(0, tall * 0.45, 0), stage.pad * Vector3.new(2, tall * 0.26, -6)
	local close = smooth((t - 1.75) / 0.65)
	local aim = rocket:Lerp(rest, smooth((t - 1.1) / 0.7)):Lerp(stage.pad * (LaunchFx.NEST + UP * 3), close)
	camera.CFrame = CFrame.lookAt(eye, aim) * shakeOffset(stage.shake)
	camera.FieldOfView = 66 - 30 * close
end

---------------------------------------------------------------- camera of the flight
-- The camera on a ball around the rocket; angles in degrees.
-- tilt: over (+) or under (-) the rocket; lift: how much it looks above the rocket; side: around it; turn: past it
type View = { tilt: number, lift: number, side: number, turn: number, far: number, fov: number }
local start: View = { tilt = 45, lift = 0, side = 0, turn = 0, far = 23, fov = 66 }

local function mix(a: View, b: View, k: number): View
	local result = {}
	for key, value in a :: any do
		result[key] = value + ((b :: any)[key] - value) * k
	end
	return result :: any
end

local function viewAt(t: number, time: number): View
	-- The camera flies outside the rings and through the opening of the gates, see the scales in Sights.
	local x = math.min(t, time)
	local main: View = { tilt = -40 + 5 * math.sin(x * 0.5), lift = 12, side = 20 * math.sin(x * 0.36), turn = 0, far = 21, fov = 68 }
	local last: View = { tilt = -15, lift = 11, side = main.side, turn = 0, far = 20, fov = 66 }
	return mix(mix(start, main, smooth(t / 1.6)), last, smooth((t - time + 2.4) / 2.4))
end

local function placeCamera(camera: Camera, road: Scene.Scene, view: View, center: Vector3)
	local side, tilt, pitch = math.rad(view.side), math.rad(view.tilt), math.rad(view.lift - view.tilt)
	local out = road.right * math.sin(side) - road.back * math.cos(side)
	local yaw = side + math.rad(view.turn)
	local along = road.back * math.cos(yaw) - road.right * math.sin(yaw)
	eyeNow = center + (out * math.cos(tilt) + UP * math.sin(tilt)) * view.far
	camera.CFrame = CFrame.lookAt(eyeNow, eyeNow + along * math.cos(pitch) + UP * math.sin(pitch)) * shakeOffset(shake)
	camera.FieldOfView = view.fov
end

---------------------------------------------------------------- the way up
-- The sky of the Earth, a thick cloud, the dark sky above it, then the worlds.
local function surroundings(road: Scene.Scene, point: FlightModel.Point, curve: FlightModel.Curve, dt: number)
	local plan, s, speed = road.plan, point.s, math.max(point.speed, 40)
	local deck, space, cover = plan.deck, plan.space, 0
	if deck then
		if not fogged and s > deck - speed * 0.55 then
			fogged = true
			AtmosphereController.fog(CLOUD, 0.5)
		end
		if not road.high and s >= deck then
			road:rise()
			Scenery.show(nil)
			AtmosphereController.high(0.5)
		end
		cover = math.clamp(1.3 - math.abs(s - deck) / (speed * 0.2), 0, 1)
		if road.high and not inSpace then
			AtmosphereController.climb(math.clamp((s - deck) / ((space or curve.length * FlightModel.share(curve.levels, Eggs.LEVELS)) - deck), 0, 1))
		end
	end
	if space and not inSpace and s >= space then
		inSpace = true
		AtmosphereController.space(0.6)
	end
	local world = plan.world(point.levels)
	if inSpace and world ~= zone then
		zone = world
		AtmosphereController.zone(world, 1.2)
		flash = 1
		flashColor = Sights.gate(world):Lerp(WHITE, 0.4)
	end
	flash = math.max(0, flash - dt * 2.6)
	Flight.veil = math.max(ending, cover, flash * 0.75)
	Flight.veilColor = if ending > 0 then WHITE elseif cover > flash * 0.75 then CLOUD else flashColor
end

local function fly(camera: Camera, dt: number)
	local road, curve, info = scene, Flight.curve, Flight.info
	if not road or not curve then
		return
	end
	local t = math.max(0, Workspace:GetServerTimeNow() - info.liftoff - FlightModel.LIFTOFF)
	local point = FlightModel.at(curve, t)
	Flight.point = point
	surroundings(road, point, curve, dt)
	road:stream(point)
	for _, sight in road:pass(point.s) do
		local egg = sight.egg
		if egg then
			Sound.play(if sight.color then "world" else "ring", if sight.color then 1 else 0.85 + egg.index * 0.025)
			Flight.reached:fire(egg)
		end
	end
	if point.boost > 0.05 and not boosting then
		Sound.play("boost")
		shake = 0.8
	end
	boosting = point.boost > 0.05

	shake = math.max(0.05, shake - dt * 1.5, point.boost * 0.4)
	local view = viewAt(t, curve.time)
	view.far += point.boost * 3
	view.fov += point.boost * 12
	road:update(point, t, eyeNow)
	placeCamera(camera, road, view, road.center)

	local power = if point.burning then 1 + point.boost else 0
	road.exhaust:set(power)
	local sound = engine
	if sound then
		sound.Volume += (power * 0.45 - sound.Volume) * math.min(dt * 5, 1)
	end
end

---------------------------------------------------------------- life cycle
local function leaveSky()
	if engine then
		engine:Destroy()
		engine = nil
	end
	if Flight.stage then
		LaunchFx.stop(Flight.stage)
		Flight.stage = nil
	end
	if scene then
		scene:destroy()
		scene = nil
	end
	flying, fogged, inSpace, zone, boosting, flash = false, false, false, "", false, 0
	Flight.curve, Flight.point = nil, nil
	hideCharacter(false)
	Scenery.clearView(nil)
	local world = tostring(player:GetAttribute("World") or "Earth")
	Scenery.show(world)
	AtmosphereController.world(world, 0)
end

local function cleanup()
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	leaveSky()
	player:SetAttribute("RocketAway", nil)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = 70
		camera.CameraType = Enum.CameraType.Custom
	end
	lookAhead()
	Sound.music("music")
end

-- Changes the veil on the way home; yields.
local function fade(target: number, seconds: number)
	local from, began = ending, os.clock()
	local k = 0
	while k < 1 do
		k = math.min((os.clock() - began) / seconds, 1)
		ending = from + (target - from) * k
		Flight.veil, Flight.veilColor = math.max(ending, if flying then Flight.veil else 0), WHITE
		RunService.PreRender:Wait()
	end
end

-- Home behind a white cloud: the rocket comes down on its pad and the egg jumps out.
local function land(result: any)
	local id, info = run, Flight.info
	fade(1, 0.25)
	if id ~= run or Flight.phase == "idle" then
		return
	end
	leaveSky()
	local egg, eggs = Eggs.ById[result.egg], {}
	for i = 1, result.eggs do
		eggs[i] = egg.model
	end
	local done = false
	hurry = false
	Flight.stage = LaunchFx.land(info.pad, info.rocket, eggs, function()
		done = true
	end)
	setPhase("landing")
	Sound.play("ignition", 1.2)
	task.spawn(fade, 0, 0.35)
	task.delay(1.45, function()
		if id == run and Flight.phase == "landing" then
			Sound.play("hit")
			task.wait(0.65)
			Sound.play("reward")
		end
	end)
	repeat
		RunService.PreRender:Wait()
	until done or hurry or id ~= run
	if id == run then
		cleanup()
		setPhase("idle")
		Flight.finished:fire(result)
	end
end

-- The rocket leaves the pad stage and enters the scene. The scene has its own scale, so the new rocket is put
-- on the line between the camera and the old one, smaller and nearer: nobody sees the change.
local function startScene(id: number)
	local stage, road = Flight.stage, scene
	local root = stage and stage.model.PrimaryPart
	if id ~= run or not stage or not root or not road or Flight.phase == "landing" then
		return
	end
	local scale = Scene.scale(stage.rocket.id)
	local center = root.CFrame * Vector3.new(0, ModelInfo[stage.rocket.id].size.Y / 2, 0)
	local origin, front = eyeNow + (center - eyeNow) * scale, stage.pad.LookVector
	road:begin(origin, front, root.CFrame)
	-- the first view is the one the player sees now
	local offset, look = eyeNow - origin, (aimNow - eyeNow).Unit
	local tilt, side = math.deg(math.asin(offset.Unit.Y)), math.deg(math.atan2(offset:Dot(road.right), offset:Dot(front)))
	start = {
		tilt = tilt,
		lift = math.deg(math.asin(look.Y)) + tilt,
		side = side,
		turn = math.deg(math.atan2(-look:Dot(road.right), -look:Dot(front))) - side,
		far = offset.Magnitude,
		fov = 66,
	}
	LaunchFx.stop(stage, 2) -- its smoke stays in the air for a while
	Flight.stage = nil
	flying = true
	shake = stage.shake
	setPhase("flight")
end

-- info: the answer to the request "launch", or the message "groupStart".
function Flight.run(info: any)
	if Flight.phase ~= "idle" then
		return
	end
	run += 1
	local id = run
	local curve = FlightModel.curve(info.plan)
	Flight.info, Flight.curve, Flight.point = info, curve, nil
	ending, Flight.veil, skipping, hurry = 0, 0, false, false
	player:SetAttribute("RocketAway", true)
	hideCharacter(true)
	Scenery.clearView(info.pad)
	scene = Scene.new(info, curve)
	Flight.stage = LaunchFx.play(info.pad, info.rocket, info.liftoff, function()
		startScene(id)
	end)
	setPhase("countdown")
	Sound.music("flightMusic")
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		if flying then
			fly(camera, dt)
			return
		elseif Flight.phase == "landing" then
			landCamera(camera)
			return
		end
		local t = Workspace:GetServerTimeNow() - info.liftoff
		if t >= 0 and Flight.phase == "countdown" then
			setPhase("liftoff")
			Sound.play("ignition")
			engine = Sound.loop("engine")
		end
		padCamera(camera, t)
	end)
end

-- HUD button, prompt on a pad.
function Flight.launch()
	if requesting or Flight.phase ~= "idle" then
		return
	end
	requesting = true
	local ok, info = State.request("launch")
	requesting = false
	if ok then
		Flight.run(info)
	end
end

-- "Skip": home at once; once more: no waiting for the landing.
function Flight.skip()
	if Flight.phase == "landing" then
		hurry = true
	elseif Flight.phase == "flight" and not skipping then
		skipping = true
		skipping = State.request("skip") -- the result brings the rocket home
	end
end

function Flight.start()
	LaunchFx.start()
	lookAhead()
	State.on("placed", function(look)
		ahead = look
		if Flight.phase == "idle" then
			lookAhead()
		end
	end)
	State.on("groupStart", Flight.run)
	State.on("result", function(result)
		if Flight.phase == "idle" then
			Flight.finished:fire(result)
		else
			land(result)
		end
	end)
	-- Launches and landings of other players are visible on their pads.
	local others: { [number]: any } = {}
	local function sees(info: any): boolean
		local camera = Workspace.CurrentCamera
		return camera ~= nil and Flight.phase == "idle" and (info.pad.Position - camera.CFrame.Position).Magnitude < WATCH
	end
	State.on("launch", function(info)
		local owner = Players:GetPlayerByUserId(info.user)
		if owner and owner ~= player then
			others[info.user] = info
			owner:SetAttribute("RocketAway", true)
			if sees(info) then
				LaunchFx.play(info.pad, info.rocket, info.liftoff)
			end
		end
	end)
	State.on("landed", function(message)
		local info = others[message.user]
		others[message.user] = nil
		if info then
			if sees(info) then
				LaunchFx.land(info.pad, info.rocket, {})
				task.wait(FlightModel.LANDING)
			end
			local owner = Players:GetPlayerByUserId(message.user)
			if owner and not others[message.user] then
				owner:SetAttribute("RocketAway", nil)
			end
		end
	end)
	-- Safety net: the server ended the flight but the result never came.
	player:GetAttributeChangedSignal("Flying"):Connect(function()
		if not player:GetAttribute("Flying") then
			local id = run
			task.delay(3, function()
				if id == run and Flight.phase ~= "idle" and Flight.phase ~= "landing" and not player:GetAttribute("Flying") then
					cleanup()
					setPhase("idle")
				end
			end)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		if Flight.phase ~= "idle" and Flight.phase ~= "landing" then
			hideCharacter(true)
		end
	end)
end

return Flight
