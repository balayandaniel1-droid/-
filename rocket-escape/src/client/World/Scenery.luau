--!strict
-- Keeps only the world around the player in Workspace and moves what flies and turns there.
-- Also draws the things everybody has alone or that fall from the sky: relics, meteors, orbs (tag "Visual").
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local State = require(script.Parent.Parent.Core.State)

local player = Players.LocalPlayer
local Scenery = {}

local NEAR = 260 -- farther things are moved less often
local FAR_FRAMES = 6

type Mover = { model: Model, base: CFrame, spin: number, float: number, born: number, falls: boolean }
local movers: { Mover } = {}
local drawn: { [BasePart]: Mover } = {}

-- Workspace.Map.<world>.Scenery and Deco wait here while the player is somewhere else.
local hidden = Instance.new("Folder")
hidden.Name = "HiddenScenery"
local container = Instance.new("Folder")
container.Name = "Visuals"

type Set = { world: string, home: Instance, folder: Instance, deco: boolean }
local sets: { Set } = {}
local terminals: { { BasePart } } = {} -- they stand between the camera and the rocket
local cleared: { BasePart } = {}
local shown = "" -- the world whose scenery is in Workspace

local function current(): string
	return tostring(player:GetAttribute("World") or "Earth")
end

local function mover(model: Model, spin: number, float: number, falls: boolean): Mover
	return { model = model, base = model:GetPivot(), spin = math.rad(spin), float = float, born = os.clock(), falls = falls }
end

local function moving(model: Instance)
	if model:IsA("Model") and model:IsDescendantOf(Workspace) then
		local spin, float = model:GetAttribute("Spin"), model:GetAttribute("Float")
		table.insert(movers, mover(model, if type(spin) == "number" then spin else 0, if type(float) == "number" then float else 0, false))
	end
end

local function collect()
	movers = {}
	for _, model in CollectionService:GetTagged("Moving") do
		moving(model)
	end
	for _, entry in drawn do
		table.insert(movers, entry)
	end
end

---------------------------------------------------------------- relics, meteors, orbs
-- Worlds stand 4000 studs apart along X, the Galaxy zone lies at Z = 6000.
local ORDER = { "Earth", "Moon", "Mars", "Crystal", "Ice", "Golden" }
local function worldOf(position: Vector3): string?
	return if position.Z > 3000 then "Galaxy" else ORDER[math.floor(position.X / 4000 + 1.5)]
end

local function wanted(marker: BasePart): boolean
	local relic = marker:GetAttribute("RelicId")
	if relic and State.data and State.data.relics[relic] then
		return false
	end
	return marker:IsDescendantOf(Workspace) and worldOf(marker.Position) == shown
end

local function draw(marker: BasePart)
	local name = marker:GetAttribute("Model")
	if drawn[marker] or type(name) ~= "string" or not Models.exists(name) or not wanted(marker) then
		return
	end
	local falls = marker:GetAttribute("Pickup") == "meteor"
	local model = Models.create(name, marker.CFrame, { parent = container, shadow = false })
	local entry = mover(model, 60, if falls then 0 else 0.6, falls)
	drawn[marker] = entry
	table.insert(movers, entry)
end

local function erase(marker: BasePart)
	local entry = drawn[marker]
	if entry then
		drawn[marker] = nil
		local index = table.find(movers, entry)
		if index then
			table.remove(movers, index)
		end
		entry.model:Destroy()
	end
end

---------------------------------------------------------------- worlds
-- world = nil: open space, nothing of the map is needed.
function Scenery.show(world: string?)
	shown = world or ""
	local low = Settings.low()
	for _, set in sets do
		local visible = set.world == shown and not (set.deco and low)
		local parent = if visible then set.home else hidden
		if set.folder.Parent ~= parent then
			set.folder.Parent = parent
		end
	end
	for marker in table.clone(drawn) do
		if not wanted(marker) then
			erase(marker)
		end
	end
	for _, marker in CollectionService:GetTagged("Visual") do
		if marker:IsA("BasePart") then
			draw(marker)
		end
	end
	collect()
end

-- The terminals of a landing site are invisible for this client while it watches the rocket on the pad.
function Scenery.clearView(pad: CFrame?)
	for _, part in cleared do
		part.LocalTransparencyModifier = 0
	end
	cleared = {}
	for _, parts in if pad then terminals else {} do
		if pad and (parts[1].Position - pad.Position).Magnitude < 55 then
			for _, part in parts do
				part.LocalTransparencyModifier = 1
				table.insert(cleared, part)
			end
		end
	end
end

local frame = 0
local function animate()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	frame += 1
	local now = os.clock()
	local eye = camera.CFrame.Position
	for i, item in movers do
		if (item.base.Position - eye).Magnitude < NEAR or (frame + i) % FAR_FRAMES == 0 then
			local offset = if item.float ~= 0 then math.sin(now * 0.9 + item.base.X) * item.float else 0
			if item.falls then
				-- Meteors come down from the sky during the first second.
				local t = math.min((now - item.born) / 0.9, 1)
				offset = (1 - t * t) * 160
			end
			item.model:PivotTo(item.base * CFrame.new(0, offset, 0) * CFrame.Angles(0, item.spin * now, 0))
		end
	end
end

function Scenery.start()
	hidden.Parent = ReplicatedStorage
	container.Parent = Workspace
	local map = Workspace:WaitForChild("Map")
	local function add(world: string, home: Instance?)
		for _, name in { "Scenery", "Deco" } do
			local folder = home and home:FindFirstChild(name)
			if home and folder then
				table.insert(sets, { world = world, home = home, folder = folder, deco = name == "Deco" })
			end
		end
	end
	add("Earth", map:FindFirstChild("SharedSpaceport"))
	for _, model in map:GetDescendants() do
		if model:IsA("Model") and string.sub(model.Name, 1, 8) == "Terminal" then
			local parts: { BasePart } = {}
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(parts, part)
				end
			end
			if #parts > 0 then
				table.insert(terminals, parts)
			end
		end
	end
	local worlds = map:FindFirstChild("Worlds")
	for _, world in if worlds then worlds:GetChildren() else {} do
		add(world.Name, world)
	end

	CollectionService:GetInstanceAddedSignal("Visual"):Connect(function(marker)
		draw(marker :: BasePart)
	end)
	CollectionService:GetInstanceRemovedSignal("Visual"):Connect(function(marker)
		erase(marker :: BasePart)
	end)
	-- Things that other scripts put on the bases.
	CollectionService:GetInstanceAddedSignal("Moving"):Connect(moving)
	player:GetAttributeChangedSignal("World"):Connect(function()
		Scenery.show(current())
	end)
	local low = Settings.low()
	State.changed:connect(function(fields)
		if fields.relics or (fields.settings and Settings.low() ~= low) then
			low = Settings.low()
			Scenery.show(shown)
		end
	end)
	RunService.PreRender:Connect(animate)
	Scenery.show(current())
end

return Scenery
