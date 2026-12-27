--!strict
-- The whole flight on the client: request, countdown, lift-off, steering, landing.
-- Distances and rewards shown here are a preview, the real ones come from the server ("result").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local FlightModel = require(Shared.FlightModel)
local FlightCourse = require(Shared.FlightCourse)
local GameConfig = require(Shared.Config.GameConfig)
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
local Controls = require(script.Parent.Controls)

local player = Players.LocalPlayer
local RENDER_NAME = "RocketEscapeFlight"
local ROCK_REACH = 8.5 -- size of a rock plus the rocket itself; magnets do not pull rocks
local UP = Vector3.yAxis
local TURN = 200 -- studs in which the camera swings from the island to the road ahead

type Phase = "idle" | "countdown" | "liftoff" | "flight" | "landing"

local Flight = {
	phase = "idle" :: Phase,
	info = nil :: any,
	sim = nil :: FlightModel.State?,
	stage = nil :: LaunchFx.Stage?,
	quality = nil :: number?, -- answer of the server to the timing press
	pressed = false,
	veil = 0, -- 0..1, how much a cloud covers the whole screen
	veilColor = Color3.new(1, 1, 1),
	changed = Signal.new(), -- phase
	picked = Signal.new(), -- item kind, true when a shield absorbed the hit
	finished = Signal.new(), -- result of the server
}

local scene: Scene.Scene? = nil
local flying = false -- the scene is on the screen, not the pad
local eyeNow, aimNow = Vector3.zero, Vector3.zero -- the camera of the last frame, without shaking
local eyeFrom, aimFrom = Vector3.zero, Vector3.zero -- the same at the beginning of the flight, from the rocket
local ending = 0 -- part of the veil that hides the return home
local glide = 0 -- studs flown on without fuel after the end
local zoneLight: Color3? = nil
local position, velocity = Vector2.zero, Vector2.zero
local cameraAt, shake = Vector2.zero, 0
local engine: Sound? = nil
local requesting = false
local run = 0
local streak, streakAt = 0, 0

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

-- From a to b around their common centre: a straight way would lead through the rocket.
local function swing(a: Vector3, b: Vector3, k: number): Vector3
	local from, to = a.Unit, b.Unit
	local angle = math.acos(math.clamp(from:Dot(to), -1, 1))
	if angle < 0.01 then
		return a:Lerp(b, k)
	end
	local direction = (from * math.sin((1 - k) * angle) + to * math.sin(k * angle)) / math.sin(angle)
	return direction * (a.Magnitude + (b.Magnitude - a.Magnitude) * k)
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

---------------------------------------------------------------- flight
local function collect(sim: FlightModel.State, fromS: number)
	local stats = Flight.info.stats
	local road = scene
	if not road then
		return
	end
	for _, item in road.items do
		local data = item.data :: FlightCourse.Item
		if not item.taken and data.s > fromS and data.s <= sim.s then
			local reach = if data.kind == "rock" then ROCK_REACH else stats.radius + data.r
			if (Vector2.new(data.x, data.y) - position).Magnitude <= reach then
				State.flight("hit", data.id, sim.step)
				local full = FlightModel.apply(sim, data.kind)
				road:take(item)
				if data.kind == "coin" then
					-- Coins in a row sound higher and higher.
					streak = if os.clock() - streakAt < 0.6 then math.min(streak + 1, 12) else 0
					streakAt = os.clock()
					Sound.play("coin", 1 + streak * 0.05)
				elseif data.kind == "rock" then
					shake = if full then 2.2 else 1
					Sound.play("hit")
				elseif data.kind == "booster" then
					shake = 0.8
					Sound.play("boost")
				elseif data.kind == "ring" then
					Sound.play("ring")
				elseif data.kind == "artifact" or data.kind == "gem" then
					Sound.play("rare")
				else
					Sound.play("reward")
				end
				Flight.picked:fire(data.kind, not full)
			end
		end
	end
end

-- Clouds, then open space.
local function surroundings(road: Scene.Scene, s: number, speed: number)
	local world = Flight.info.world
	if not road.fogged and s > Sights.FOG and Sights.hasAir(world) then
		road.fogged = true
		AtmosphereController.fog(Sights.fog(world), (Sights.SPACE - Sights.FOG) / speed)
	end
	if not road.inSpace and s >= Sights.SPACE then
		road:enterSpace()
		Scenery.show(nil)
		AtmosphereController.space(1.5, road.path.side)
		Sound.play("world")
	end
	local light = Sights.light(world, s)
	if light and light ~= zoneLight then
		zoneLight = light
		AtmosphereController.tint(light, 3)
	end
	-- The moment between the sky and space is hidden by the thickest cloud.
	Flight.veilColor = if ending > 0 then Color3.new(1, 1, 1) else Sights.fog(world)
	Flight.veil = math.max(ending, math.clamp(1.15 - math.abs(s - Sights.SPACE) / (speed * 0.34), 0, 1))
end

local function fly(camera: Camera, dt: number)
	local sim, road = Flight.sim, scene
	if not sim or not road then
		return
	end
	local info = Flight.info
	local input = if sim.done then Vector2.zero else Controls.read()
	velocity = velocity:Lerp(input, 1 - math.exp(-9 * dt))
	position += velocity * info.stats.control * dt
	if position.Magnitude > FlightCourse.RADIUS then
		position = position.Unit * FlightCourse.RADIUS
	end

	local exact = (Workspace:GetServerTimeNow() - info.begin) / FlightModel.DT
	local target = math.floor(exact)
	while sim.step < target and not sim.done do
		local before = sim.s
		FlightModel.advance(sim)
		collect(sim, before)
	end
	local speed = FlightModel.courseSpeed(sim)
	if sim.done then
		glide += speed * dt
	end
	local s = sim.s + (if sim.done then glide else speed * math.clamp(exact - sim.step, 0, 1) * FlightModel.DT)
	surroundings(road, s, speed)
	road:stream(s)

	-- The camera lags behind the rocket and widens with speed.
	cameraAt = cameraAt:Lerp(position, 1 - math.exp(-5 * dt))
	shake = math.max(0, shake - dt * 3)
	local rate = math.min(sim.v / info.stats.speed, 1.7)
	local rocketAt = road.path:at(s) * Vector3.new(position.X, position.Y, 0)
	local eye = road.path:at(s - 18 - rate * 3) * Vector3.new(cameraAt.X * 0.82, cameraAt.Y * 0.82 + 5.5, 0)
	local aim = road.path:at(s + 45) * Vector3.new(cameraAt.X * 0.9, cameraAt.Y * 0.9 + 1, 0)
	local k = smooth(s / TURN)
	if k < 1 then
		local view = swing(aimFrom - eyeFrom, aim - eye, k)
		eye = rocketAt + swing(eyeFrom, eye - rocketAt, k)
		aim = eye + view
	end
	eyeNow, aimNow = eye, aim
	camera.CFrame = CFrame.lookAt(eye, aim) * CFrame.Angles(0, 0, -velocity.X * 0.06) * shakeOffset(shake + (if sim.boost > 0 then 0.35 else 0.06))
	camera.FieldOfView += (64 + rate * 10 - camera.FieldOfView) * math.min(dt * 4, 1)
	road:update(s, position.X, position.Y, velocity, 1 - smooth(s / 60), eye)

	local burning = sim.fuel > 0 and not sim.done
	road.exhaust:set(if not burning then 0 elseif sim.boost > 0 then 2 else 1)
	local sound = engine
	if sound then
		sound.Volume += ((if not burning then 0 elseif sim.boost > 0 then 0.8 else 0.5) - sound.Volume) * math.min(dt * 5, 1)
	end
	if sim.done and Flight.phase == "flight" then
		setPhase("landing")
		State.flight("end")
	end
end

---------------------------------------------------------------- life cycle
local function cleanup()
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	Controls.disable()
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
	flying, glide, zoneLight = false, 0, nil
	Flight.sim = nil
	hideCharacter(false)
	Scenery.clearView(nil)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = 70
		camera.CameraType = Enum.CameraType.Custom
	end
	lookAhead()
	local world = tostring(player:GetAttribute("World") or "Earth")
	Scenery.show(world)
	AtmosphereController.world(world, 0)
	Sound.music("music")
end

-- Changes the veil at the end of the flight; yields.
local function fade(target: number, seconds: number)
	local from, began = ending, os.clock()
	local k = 0
	while k < 1 do
		k = math.min((os.clock() - began) / seconds, 1)
		ending = from + (target - from) * k
		Flight.veil, Flight.veilColor = ending, Color3.new(1, 1, 1)
		RunService.PreRender:Wait()
	end
end

-- Home behind a white cloud.
local function leave()
	local id = run
	fade(1, 0.3)
	if id == run and Flight.phase ~= "idle" then
		cleanup()
		setPhase("idle")
	end
	task.spawn(fade, 0, 0.45)
end

-- The rocket leaves the pad stage and enters the road. The road has its own scale, so the new rocket is put
-- on the line between the camera and the old one, smaller and nearer: nobody sees the change.
local function startScene(id: number)
	local stage, road, info = Flight.stage, scene, Flight.info
	local root = stage and stage.model.PrimaryPart
	if id ~= run or not info or not stage or not root or not road then
		return
	end
	local scale = Scene.scale(stage.rocket.id)
	local center = root.CFrame * Vector3.new(0, ModelInfo[stage.rocket.id].size.Y / 2, 0)
	local origin = eyeNow + (center - eyeNow) * scale
	eyeFrom, aimFrom = eyeNow - origin, (aimNow - eyeNow) * scale + eyeNow - origin
	road:begin(origin, -stage.pad.LookVector, root.CFrame)
	LaunchFx.stop(stage, 2) -- its smoke stays in the air for a while
	Flight.stage = nil
	flying = true
	position, velocity, cameraAt, shake = Vector2.zero, Vector2.zero, Vector2.zero, stage.shake
	Flight.sim = FlightModel.new(info.stats, Flight.quality or 0)
	Controls.enable()
	setPhase("flight")
end

-- info: the answer to the request "launch", or the message "groupStart".
function Flight.run(info: any)
	if Flight.phase ~= "idle" then
		return
	end
	run += 1
	local id = run
	Flight.info, Flight.quality, Flight.pressed = info, nil, false
	ending, Flight.veil = 0, 0
	hideCharacter(true)
	Scenery.clearView(info.pad)
	scene = Scene.new(info)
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

-- The player tries to hit lift-off exactly.
function Flight.press()
	if not Flight.pressed and (Flight.phase == "countdown" or Flight.phase == "liftoff") then
		Flight.pressed = true
		State.flight("timing")
		Sound.play("click")
	end
end

function Flight.land()
	local sim = Flight.sim
	if sim and Flight.phase == "flight" then
		sim.done = true
		setPhase("landing")
		State.flight("land", sim.step)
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
	State.on("timing", function(quality)
		Flight.quality = quality
	end)
	State.on("result", function(result)
		if Flight.phase ~= "idle" then
			leave()
		end
		Flight.finished:fire(result)
	end)
	-- Launches of other players are visible on their pads.
	State.on("launch", function(info)
		if info.user ~= player.UserId then
			local camera = Workspace.CurrentCamera
			if camera and Flight.phase == "idle" and (info.pad.Position - camera.CFrame.Position).Magnitude < 900 then
				LaunchFx.play(info.pad, info.rocket, info.liftoff)
			end
		end
	end)
	-- Safety net: the server ended the flight but the result never came.
	player:GetAttributeChangedSignal("Flying"):Connect(function()
		if not player:GetAttribute("Flying") then
			local id = run
			task.delay(3, function()
				if id == run and Flight.phase ~= "idle" and not player:GetAttribute("Flying") then
					leave()
				end
			end)
		end
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		if Flight.phase ~= "idle" then
			hideCharacter(true)
		end
	end)
end

return Flight
