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
local Client = script.Parent.Parent
local Signal = require(Client.Core.Signal)
local State = require(Client.Core.State)
local Settings = require(Client.Core.Settings)
local Sound = require(Client.Core.Sound)
local AtmosphereController = require(Client.World.Atmosphere)
local LaunchFx = require(script.Parent.LaunchFx)
local Scene = require(script.Parent.Scene)
local Controls = require(script.Parent.Controls)

local player = Players.LocalPlayer
local RENDER_NAME = "RocketEscapeFlight"
local ROCK_REACH = 8.5 -- size of a rock plus the rocket itself; magnets do not pull rocks

type Phase = "idle" | "countdown" | "liftoff" | "flight" | "landing"

local Flight = {
	phase = "idle" :: Phase,
	info = nil :: any,
	sim = nil :: FlightModel.State?,
	stage = nil :: LaunchFx.Stage?,
	quality = nil :: number?, -- answer of the server to the timing press
	pressed = false,
	changed = Signal.new(), -- phase
	picked = Signal.new(), -- item kind, true when a shield absorbed the hit
	finished = Signal.new(), -- result of the server
}

local scene: any = nil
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

---------------------------------------------------------------- camera on the pad
local function padCamera(camera: Camera, t: number)
	local stage = Flight.stage
	local root = stage and stage.model.PrimaryPart
	if not stage or not root then
		return
	end
	local height = 11
	local target: CFrame
	if t < 0 then
		-- Slow arc around the rocket, closer with every second.
		local k = math.clamp(1 + t / 3.6, 0, 1)
		local angle = 0.75 - k * 0.55
		local from = stage.pad * CFrame.Angles(0, angle, 0) * CFrame.new(0, 7 + k * 3, -(46 - k * 8))
		target = CFrame.lookAt(from.Position, (stage.pad * CFrame.new(0, height, 0)).Position)
		camera.FieldOfView = 62
	else
		-- Stays low and follows the rocket with its eyes.
		local from = stage.pad * CFrame.Angles(0, 0.2, 0) * CFrame.new(0, 6 + t * 3, -(38 + t * 9))
		target = CFrame.lookAt(from.Position, root.Position + Vector3.new(0, height * 0.6, 0))
		camera.FieldOfView = 62 + t * 6
	end
	camera.CFrame = target * shakeOffset(stage.shake)
end

---------------------------------------------------------------- flight
local function collect(sim: FlightModel.State, fromS: number)
	local stats = Flight.info.stats
	for _, item in scene.items do
		local data = item.data :: FlightCourse.Item
		if not item.taken and data.s > fromS and data.s <= sim.s then
			local reach = if data.kind == "rock" then ROCK_REACH else stats.radius + data.r
			if (Vector2.new(data.x, data.y) - position).Magnitude <= reach then
				State.flight("hit", data.id, sim.step)
				local full = FlightModel.apply(sim, data.kind)
				scene:take(item)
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

local function fly(camera: Camera, dt: number)
	local sim = Flight.sim
	if not sim then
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
	local s = sim.s + (if sim.done then 0 else FlightModel.courseSpeed(sim) * math.clamp(exact - sim.step, 0, 1) * FlightModel.DT)
	scene:stream(s)
	scene:update(s, position.X, position.Y, velocity, dt)

	local burning = sim.fuel > 0 and not sim.done
	scene.exhaust:set(if not burning then 0 elseif sim.boost > 0 then 2 else 1)
	local sound = engine
	if sound then
		sound.Volume += ((if not burning then 0 elseif sim.boost > 0 then 0.8 else 0.5) - sound.Volume) * math.min(dt * 5, 1)
	end

	-- The camera lags behind the rocket and widens with speed.
	cameraAt = cameraAt:Lerp(position, 1 - math.exp(-5 * dt))
	shake = math.max(0, shake - dt * 3)
	local rate = math.min(sim.v / info.stats.speed, 1.7)
	local distance = 23 + rate * 3
	local eye = Scene.point(s - distance, cameraAt.X * 0.82, cameraAt.Y * 0.82 + 5.5)
	local aim = Scene.point(s + 45, cameraAt.X * 0.9, cameraAt.Y * 0.9 + 1)
	camera.CFrame = CFrame.lookAt(eye, aim) * CFrame.Angles(0, 0, -velocity.X * 0.06) * shakeOffset(shake + (if sim.boost > 0 then 0.35 else 0.06))
	camera.FieldOfView += (64 + rate * 10 - camera.FieldOfView) * math.min(dt * 4, 1)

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
	Flight.sim = nil
	hideCharacter(false)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = 70
		camera.CameraType = Enum.CameraType.Custom
	end
	AtmosphereController.world(tostring(player:GetAttribute("World") or "Earth"), 0.3)
	Sound.music("music")
end

local function startScene(id: number)
	if id ~= run or not Flight.info then
		return
	end
	local info = Flight.info
	if Flight.stage then
		LaunchFx.stop(Flight.stage)
		Flight.stage = nil
	end
	scene = Scene.new(info)
	position, velocity, cameraAt, shake = Vector2.zero, Vector2.zero, Vector2.zero, 0
	Flight.sim = FlightModel.new(info.stats, Flight.quality or 0)
	Controls.enable()
	setPhase("flight")
	task.delay(2.5, function()
		if id == run and Flight.phase == "flight" then
			AtmosphereController.space(7)
		end
	end)
end

-- info: the answer to the request "launch", or the message "groupStart".
function Flight.run(info: any)
	if Flight.phase ~= "idle" then
		return
	end
	run += 1
	local id = run
	Flight.info, Flight.quality, Flight.pressed = info, nil, false
	hideCharacter(true)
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
		if scene then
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
	State.on("groupStart", Flight.run)
	State.on("timing", function(quality)
		Flight.quality = quality
	end)
	State.on("result", function(result)
		if Flight.phase ~= "idle" then
			cleanup()
			setPhase("idle")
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
					cleanup()
					setPhase("idle")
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
