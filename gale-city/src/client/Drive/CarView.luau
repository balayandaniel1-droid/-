--!strict
-- What a car looks like: body, four wheels that turn, lamps, smoke of the tyres. Workspace.Cars holds them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)

local Cars = require(ReplicatedStorage.Shared.Config.Cars)

export type View = {
	model: Model,
	root: BasePart,
	wheels: { { weld: Weld, x: number, z: number, steers: boolean } },
	radius: number,
	turned: number,
	smoke: { ParticleEmitter },
	lean: number,
	near: boolean,
}
type Shape = { track: number, front: number, rear: number, radius: number, wheel: string }

local CarView = {}
local TRAFFIC: { [string]: Shape } = {
	TrafficSedan = { track = 3.05, front = -4.6, rear = 4.4, radius = 1.45, wheel = "Wheel" },
	TrafficVan = { track = 3.3, front = -5, rear = 4.6, radius = 1.45, wheel = "Wheel" },
	Patrol = { track = 3.05, front = -4.6, rear = 4.4, radius = 1.45, wheel = "Wheel" },
}
local folder = Instance.new("Folder")
folder.Name = "Cars"
folder.Parent = Workspace

local function smoke(root: BasePart, x: number, z: number): ParticleEmitter
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(x, 0.5, z)
	at.Parent = root
	local item = Instance.new("ParticleEmitter")
	item.Texture = "rbxasset://textures/particles/smoke_main.dds"
	item.Color = ColorSequence.new(Color3.fromHex("E9E4DC"))
	item.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	item.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 5.5) })
	item.Lifetime = NumberRange.new(0.5, 0.9)
	item.Rate = 34
	item.Speed = NumberRange.new(1, 3)
	item.RotSpeed = NumberRange.new(-60, 60)
	item.Rotation = NumberRange.new(0, 360)
	item.Enabled = false
	item.Parent = at
	return item
end

function CarView.new(name: string, paint: string?, cframe: CFrame, tyres: boolean?): View
	local shape: Shape = Cars.ById[name] or TRAFFIC[name] or Cars.List[1]
	local model = Models.create(name, cframe, { dynamic = true, paint = if paint then Color3.fromHex(paint) else nil })
	local root = model.PrimaryPart :: BasePart
	local wheels = {}
	for _, z in { shape.front, shape.rear } do
		for _, side in { 1, -1 } do
			local wheel = Models.create(shape.wheel, cframe, { dynamic = true, shadow = false })
			local hub = wheel.PrimaryPart
			if hub then
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = root, hub
				weld.Parent = hub
				hub.Anchored = false
				hub.Massless = true
				table.insert(wheels, { weld = weld, x = side * shape.track, z = z, steers = z == shape.front })
			end
			wheel.Name = "Wheel"
			wheel.Parent = model
		end
	end
	local view: View = {
		model = model,
		root = root,
		wheels = wheels,
		radius = shape.radius,
		turned = 0,
		smoke = if tyres then { smoke(root, shape.track, shape.rear), smoke(root, -shape.track, shape.rear) } else {},
		lean = 0,
		near = true,
	}
	model.Parent = folder
	CarView.move(view, cframe, 0, 0, 0)
	return view
end

-- cframe: ground point of the car; far cars keep their wheels still.
function CarView.move(view: View, cframe: CFrame, speed: number, steer: number, dt: number, still: boolean?)
	view.lean += (math.clamp(steer * speed / 1500, -0.07, 0.07) - view.lean) * math.min(1, dt * 8)
	view.root.CFrame = cframe * CFrame.Angles(0, 0, view.lean)
	if still and dt > 0 then
		return
	end
	view.turned = (view.turned - speed * dt / view.radius) % (2 * math.pi)
	for _, wheel in view.wheels do
		wheel.weld.C0 = CFrame.new(wheel.x, view.radius, wheel.z)
			* CFrame.Angles(0, (if wheel.steers then -steer * 0.5 else 0) + (if wheel.x < 0 then math.pi else 0), 0)
			* CFrame.Angles(if wheel.x < 0 then -view.turned else view.turned, 0, 0)
	end
end

function CarView.skid(view: View, on: boolean)
	for _, item in view.smoke do
		item.Enabled = on and not Settings.low()
	end
end

function CarView.destroy(view: View)
	view.model:Destroy()
end

return CarView
