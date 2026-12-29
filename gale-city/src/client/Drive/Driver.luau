--!strict
-- The own car: drives it, moves the camera, tells the server where it is.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage.Shared
local City = require(Shared.City)
local Drive = require(Shared.Drive)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Stats = require(Shared.Stats)
local Wire = require(Shared.Wire)
local CarView = require(script.Parent.CarView)
local Input = require(script.Parent.Input)
local Signal = require(Client.Core.Signal)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)

local player = Players.LocalPlayer

local Driver = {
	body = Drive.new(City.depot.x, City.depot.z, math.rad(City.depot.turn)),
	driving = false,
	locked = false, -- caught by the patrol: the car does not listen
	changed = Signal.new(), -- driving or not
	stepped = Signal.new(), -- after every frame in the car
	hit = Signal.new(), -- how hard
	style = Signal.new(), -- kind, points, coins
	drift = 0, -- points of the drift that is going on
	stats = nil :: any,
}
local view: CarView.View? = nil
local look = "" -- car and colour of the view
local engine: Sound? = nil
local tyres: Sound? = nil
local sent, quiet, lastHit = 0, 0, 0
local eye, turn = Vector3.zero, 0
local shake = 0
local entering = false

local function refresh()
	local data = State.data
	if not data then
		return
	end
	local own = data.cars[data.car]
	Driver.stats = Stats.car(data.car, own)
	local now = data.car .. own.paint
	if now ~= look or not view then
		look = now
		if view then
			CarView.destroy(view)
		end
		view = CarView.new(data.car, own.paint, Driver.cframe(), true)
		if engine then
			engine:Destroy()
			engine = nil
		end
	end
end

function Driver.cframe(): CFrame
	local b = Driver.body
	return CFrame.new(b.x, b.y, b.z) * CFrame.Angles(0, b.yaw, 0) * CFrame.Angles(b.pitch, 0, 0)
end

-- Is the player on foot next to the own car?
function Driver.near(): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if Driver.driving or not root or not root:IsA("BasePart") then
		return false
	end
	local d = Vector3.new(Driver.body.x, root.Position.Y, Driver.body.z) - root.Position
	return d.Magnitude < GameConfig.ENTER_DISTANCE
end

local function stopSounds()
	for _, sound in { engine, tyres } do
		if sound then
			sound:Destroy()
		end
	end
	engine, tyres = nil, nil
end

local function endDrift()
	local points = math.floor(Driver.drift)
	Driver.drift = 0
	if points >= 25 then
		task.spawn(function()
			local ok, coins = State.request("style", "drift", points)
			if ok then
				Driver.style:fire("drift", points, coins)
			end
		end)
	end
end

function Driver.enter()
	if entering or Driver.driving then
		return
	end
	entering = true
	local ok = State.request("enter")
	entering = false
	if not ok then
		return
	end
	Driver.driving = true
	Driver.locked = false
	Input.release()
	local b = Driver.body
	turn = b.yaw
	eye = Vector3.new(b.x + math.sin(b.yaw) * 22, 10, b.z + math.cos(b.yaw) * 22)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	Sound.play("door")
	Driver.changed:fire(true)
end

function Driver.exit()
	if entering or not Driver.driving then
		return
	end
	entering = true
	local ok = State.request("exit")
	entering = false
	if ok then
		Driver.left()
	end
end

-- The driver is outside again.
function Driver.left()
	if not Driver.driving then
		return
	end
	Driver.driving = false
	Input.release()
	Driver.drift = 0
	stopSounds()
	local b = Driver.body
	b.vx, b.vz, b.speed, b.slide = 0, 0, 0, 0
	if view then
		CarView.skid(view, false)
	end
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
	Sound.play("door", 0.9)
	Driver.changed:fire(false)
end

-- A new place from the server: the garage, a called car, a correction.
function Driver.put(x: number, z: number, yaw: number)
	local b = Driver.body
	b.x, b.z, b.y, b.yaw = x, z, City.height(x, z), yaw
	b.vx, b.vz, b.vy, b.speed, b.slide, b.air, b.pitch, b.steer = 0, 0, 0, 0, 0, 0, 0, 0
	if view then
		CarView.move(view, Driver.cframe(), 0, 0, 0)
	end
end

function Driver.crash(hard: number)
	if hard < 12 or os.clock() - lastHit < 0.25 then
		return
	end
	lastHit = os.clock()
	shake = math.min(1, hard / 60)
	Sound.play("hit", 1.25 - math.min(hard, 80) / 160)
	if Driver.drift > 0 then
		Driver.drift = 0 -- a wall ends a drift without coins
	end
	Driver.hit:fire(hard)
end

local function sounds(input: Drive.Input, dt: number)
	local b, stats = Driver.body, Driver.stats
	local root = view and view.root
	if not root then
		return
	end
	engine = engine or Sound.loop("engine", root)
	tyres = tyres or Sound.loop("tyres", root)
	local share = math.abs(b.speed) / stats.top
	if engine then
		-- four gears: the pitch rises and falls back
		local gear = math.min(share * 4, 3.999)
		engine.PlaybackSpeed = 0.7 + share * 0.7 + (gear % 1) * 0.35 + input.gas * 0.08
		engine.Volume = 0.22 + input.gas * 0.16 + share * 0.12
	end
	if tyres then
		local want = if b.air <= 0 and math.abs(b.slide) > 11 then math.min(0.5, math.abs(b.slide) / 70) else 0
		tyres.Volume += (want - tyres.Volume) * math.min(1, dt * 10)
	end
end

local function watch(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local b = Driver.body
	-- behind the way of the car, not behind its back: a drift shows the car from the side
	local want = b.yaw
	local pace = math.sqrt(b.vx ^ 2 + b.vz ^ 2)
	if pace > 8 and b.speed > 0 then
		want = math.atan2(-b.vx, -b.vz)
	end
	local off = (want - turn + math.pi) % (2 * math.pi) - math.pi
	turn += off * math.min(1, dt * 5.5)
	local share = math.clamp(pace / 130, 0, 1)
	local back, up = 21 + share * 5, 8.6 + share * 1.2
	local goal = Vector3.new(b.x + math.sin(turn) * back, b.y + up, b.z + math.cos(turn) * back)
	-- nothing between the car and the eye
	for k = 1, 0.35, -0.13 do
		local x, z = b.x + math.sin(turn) * back * k, b.z + math.cos(turn) * back * k
		goal = Vector3.new(x, b.y + up + (1 - k) * 5, z)
		if not City.blocked(b.x, b.z, x, z) then
			break
		end
	end
	eye = eye:Lerp(goal, math.min(1, dt * 16))
	shake = math.max(0, shake - dt * 3)
	local t = os.clock() * 40
	local rattle = Vector3.new(math.sin(t) * shake, math.cos(t * 1.3) * shake, 0) * 0.7
	local ahead = Vector3.new(b.x - math.sin(turn) * 9, b.y + 3.4, b.z - math.cos(turn) * 9)
	camera.CFrame = CFrame.lookAt(eye + rattle, ahead + rattle * 0.5)
	camera.FieldOfView = 68 + share * 16
end

local function send(input: Drive.Input, dt: number)
	sent += dt
	if sent < GameConfig.SEND_RATE then
		return
	end
	sent %= GameConfig.SEND_RATE
	local b = Driver.body
	local message = buffer.create(Wire.SIZE)
	Wire.write(message, 0, {
		slot = 0,
		x = b.x,
		y = b.y,
		z = b.z,
		yaw = b.yaw,
		steer = b.steer,
		speed = b.speed,
		drift = math.abs(b.slide) > 14,
		brake = input.brake > 0,
	})
	Net.Drive:FireServer(message)
end

local FREE: Drive.Input = { gas = 0, brake = 1, steer = 0, drift = false }

local function frame(dt: number)
	if not view or not Driver.stats then
		return
	end
	local b = Driver.body
	if not Driver.driving then
		return
	end
	local input = if Driver.locked then FREE else Input.read()
	if Driver.locked and b.speed <= 1 then
		b.vx, b.vz, b.speed = 0, 0, 0
	else
		Drive.move(b, Driver.stats, input, dt)
	end
	if b.hit > 0 then
		Driver.crash(b.hit)
	end
	if b.landed > 0.4 then
		local points = math.floor(b.landed * 60)
		shake = 0.5
		Sound.play("land")
		task.spawn(function()
			local ok, coins = State.request("style", "jump", points)
			if ok then
				Driver.style:fire("jump", points, coins)
			end
		end)
	end
	-- drifting: sliding fast on the wheels
	if b.air <= 0 and math.abs(b.slide) > 14 and b.speed > 16 then
		Driver.drift += math.abs(b.slide) * dt * 1.6
		quiet = 0
	elseif Driver.drift > 0 then
		quiet += dt
		if quiet > 0.6 then
			endDrift()
		end
	end
	CarView.skid(view, b.air <= 0 and math.abs(b.slide) > 14)
	CarView.move(view, Driver.cframe(), b.speed, b.steer, dt)
	sounds(input, dt)
	watch(dt)
	send(input, dt)
	Driver.stepped:fire(dt)
end

function Driver.start()
	refresh()
	State.changed:connect(function(fields)
		if fields.car or fields.cars then
			refresh()
		end
	end)
	State.on("place", function(at)
		Driver.put(at.x, at.z, at.yaw)
	end)
	-- A new character always stands outside.
	player:GetAttributeChangedSignal("Driving"):Connect(function()
		if player:GetAttribute("Driving") == false and not entering then
			Driver.left()
		end
	end)
	RunService:BindToRenderStep("Driver", Enum.RenderPriority.Camera.Value + 1, frame)
end

return Driver
