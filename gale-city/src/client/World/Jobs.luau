--!strict
-- The order that is going on: circle and light at the stop, the waiting passenger, the yellow line on the street.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local City = require(ReplicatedStorage.Shared.City)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Driver = require(Client.Drive.Driver)
local Models = require(Client.Core.Models)
local Signal = require(Client.Core.Signal)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)

local Jobs = {
	current = nil :: any, -- { kind, stage, from, to, par, distance }
	goal = nil :: City.Stop?,
	began = 0, -- when the passenger got in
	left = 0, -- studs along the streets
	route = {} :: { Vector2 },
	changed = Signal.new(),
}
local COATS = { "D9534A", "2FA7A0", "5B3FA0", "F2B632", "4C8BD9", "6FAE4E", "D65C9A" }
local DASHES, GAP = 18, 13
local YELLOW = Color3.fromHex("FFC53D")
local folder = Instance.new("Folder")
folder.Name = "Order"
local dashes: { Part } = {}
local ring: Part, light: Part
local waiting: Model? = nil
local since = 1

local function glow(name: string, size: Vector3, shape: Enum.PartType, clear: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Color = YELLOW
	part.Material = Enum.Material.Neon
	part.Transparency = clear
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = folder
	return part
end

local function show(job: any)
	Jobs.current = if job.kind then job else nil
	if waiting then
		waiting:Destroy()
		waiting = nil
	end
	local current = Jobs.current
	if current then
		local goal = City.stop[if current.stage == "fetch" then current.from else current.to]
		Jobs.goal = goal
		if current.stage == "carry" then
			Jobs.began = os.clock()
		end
		-- the passenger stands on the pavement next to the sign
		if current.stage == "fetch" then
			local bx, bz, vertical = City.street(goal.x, goal.z)
			local dx, dz = if vertical then math.sign(goal.x - bx) else 0, if vertical then 0 else math.sign(goal.z - bz)
			local x, z = goal.x + dx * 7 + (if vertical then 0 else -4), goal.z + dz * 7 + (if vertical then -4 else 0)
			local face = CFrame.new(x, 0.35, z) * CFrame.Angles(0, math.atan2(dx, dz), 0)
			waiting = if current.kind == "taxi"
				then Models.create("Passenger", face, { parent = folder, scale = 1.15, paint = Color3.fromHex(COATS[math.random(#COATS)]) })
				else Models.create("Parcel", face, { parent = folder, scale = 1.5 })
		end
		ring.CFrame = CFrame.new(goal.x, 0.12, goal.z) * CFrame.Angles(0, 0, math.pi / 2)
		light.CFrame = CFrame.new(goal.x, 40, goal.z) * CFrame.Angles(0, 0, math.pi / 2)
	else
		Jobs.goal, Jobs.route, Jobs.left = nil, {}, 0
	end
	folder.Parent = if current then Workspace else nil
	since = 1
	Jobs.changed:fire()
end

-- Yellow dashes along the way, at the side where the player drives.
local function line()
	local goal = Jobs.goal
	if not goal then
		return
	end
	local b = Driver.body
	Jobs.route, Jobs.left = City.route(b.x, b.z, goal.x, goal.z)
	local points = table.clone(Jobs.route)
	table.insert(points, Vector2.new(goal.x, goal.z))
	local used, skip = 0, 16
	for i = 2, #points do
		local a, c = points[i - 1], points[i]
		local way = (c - a).Magnitude
		local s = skip
		while s < way and used < DASHES do
			used += 1
			local p = a:Lerp(c, s / way)
			local part = dashes[used]
			part.CFrame = CFrame.lookAt(Vector3.new(p.X, City.height(p.X, p.Y) + 0.14, p.Y), Vector3.new(c.X, City.height(p.X, p.Y) + 0.14, c.Y))
			part.Transparency = 0.15 + used / DASHES * 0.6
			s += GAP
		end
		skip = s - way
	end
	for i = used + 1, DASHES do
		dashes[i].Transparency = 1
	end
end

function Jobs.start()
	ring = glow("Circle", Vector3.new(0.12, GameConfig.STOP_RADIUS * 1.5, GameConfig.STOP_RADIUS * 1.5), Enum.PartType.Cylinder, 0.55)
	light = glow("Light", Vector3.new(80, 5, 5), Enum.PartType.Cylinder, 0.75)
	for i = 1, DASHES do
		dashes[i] = glow("Dash", Vector3.new(2, 0.12, 6), Enum.PartType.Block, 1)
	end
	State.on("job", show)
	State.on("paid", function()
		Sound.play("reward")
	end)
	RunService.PreRender:Connect(function(dt)
		if not Jobs.current then
			return
		end
		local pulse = 0.55 + math.sin(os.clock() * 4) * 0.12
		ring.Transparency = pulse
		since += dt
		if since > 0.15 then
			since = 0
			line()
		end
	end)
end

return Jobs
