--!strict
-- Small map: streets around the car, the way of the order, the patrol.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local City = require(ReplicatedStorage.Shared.City)
local Chase = require(Client.Drive.Chase)
local Driver = require(Client.Drive.Driver)
local Jobs = require(Client.World.Jobs)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)

local Map = {}
local STUD = 0.3 -- pixels

local function dot(parent: Instance, name: string, size: number, color: Color3): Frame
	return Kit.frame({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		corner = size // 2,
		stroke = { Theme.Black, 2 },
		Visible = false,
		ZIndex = 4,
		Parent = parent,
	})
end

function Map.new(parent: Instance, size: number, position: UDim2, anchor: Vector2): Frame
	local frame = Kit.frame({
		Name = "Map",
		AnchorPoint = anchor,
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.fromHex("8FB08C"),
		corner = 12,
		stroke = { Theme.Black, 3 },
		ClipsDescendants = true,
		Parent = parent,
	})
	local ground = Kit.frame({ Name = "Ground", Size = UDim2.fromOffset(1, 1), Parent = frame })
	local function strip(name: string, x0: number, x1: number, z0: number, z1: number, color: Color3, layer: number): Frame
		return Kit.frame({
			Name = name,
			Position = UDim2.fromOffset(x0 * STUD, z0 * STUD),
			Size = UDim2.fromOffset((x1 - x0) * STUD, (z1 - z0) * STUD),
			BackgroundColor3 = color,
			ZIndex = layer,
			Parent = ground,
		})
	end
	local XS: { number }, ZS: { number } = City.XS, City.ZS
	local west, east, north, south = XS[1] - City.ROAD / 2, (XS[#XS] :: number) + City.ROAD / 2, ZS[1] - City.ROAD / 2, (ZS[#ZS] :: number) + City.ROAD / 2
	local SEA, ROAD, HOUSE = Color3.fromHex("3F8FA8"), Color3.fromHex("E9E4D8"), Color3.fromHex("B7A48C")
	strip("Sea", City.SHORE_X, 1400, -1400, 1400, SEA, 1)
	strip("Sea", -1400, City.SHORE_X, City.SHORE_Z, 1400, SEA, 1)
	strip("Pier", City.PIER.x0, City.PIER.x1, City.PIER.z0, City.PIER.z1, HOUSE, 2)
	for _, box in City.boxes do
		if box.top > 10 then
			strip("House", box.x0, box.x1, box.z0, box.z1, HOUSE, 2)
		end
	end
	local half = City.ROAD / 2
	for _, x in XS do
		strip("Street", x - half, x + half, north, south, ROAD, 2)
	end
	for _, z in ZS do
		strip("Street", west, east, z - half, z + half, ROAD, 2)
	end
	local lines = {}
	for i = 1, 4 do
		lines[i] = strip("Way", 0, 0, 0, 0, Color3.fromHex("FF9A2B"), 3)
	end
	local goal = dot(frame, "Goal", 13, Theme.Yellow)
	local patrols = { dot(frame, "Patrol", 10, Theme.Violet), dot(frame, "Patrol", 10, Theme.Violet), dot(frame, "Patrol", 10, Theme.Violet) }
	local arrow =
		Kit.icon("Up", { Name = "Me", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24), ZIndex = 5, Parent = frame })
	local reach = size / 2 - 8
	RunService.PreRender:Connect(function()
		if not frame.Parent or not frame.Visible then
			return
		end
		local b = Driver.body
		ground.Position = UDim2.fromOffset(size / 2 - b.x * STUD, size / 2 - b.z * STUD)
		arrow.Rotation = -math.deg(b.yaw)
		local function at(item: Frame, x: number, z: number, edge: boolean)
			local limit = if edge then reach else math.huge
			local dx = math.clamp((x - b.x) * STUD, -limit, limit)
			local dz = math.clamp((z - b.z) * STUD, -limit, limit)
			item.Visible = math.abs(dx) <= reach and math.abs(dz) <= reach
			item.Position = UDim2.fromOffset(size / 2 + dx, size / 2 + dz)
		end
		if Jobs.goal then
			at(goal, Jobs.goal.x, Jobs.goal.z, true)
		else
			goal.Visible = false
		end
		for i, item in patrols do
			local unit = Chase.units[i]
			if unit then
				at(item, unit.body.x, unit.body.z, true)
			else
				item.Visible = false
			end
		end
		for i, item in lines do
			local p, q = Jobs.route[i], Jobs.route[i + 1]
			item.Visible = p ~= nil and q ~= nil
			if p and q then
				local x0, x1, z0, z1 = math.min(p.X, q.X) - 5, math.max(p.X, q.X) + 5, math.min(p.Y, q.Y) - 5, math.max(p.Y, q.Y) + 5
				item.Position = UDim2.fromOffset(x0 * STUD, z0 * STUD)
				item.Size = UDim2.fromOffset((x1 - x0) * STUD, (z1 - z0) * STUD)
			end
		end
	end)
	return frame
end

return Map
