--!strict
-- Draws the models of the current world. The map only holds invisible markers:
-- parts with the CollectionService tag "Visual" and attributes Model, Scale, Deco, Spin, Float.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local State = require(script.Parent.Parent.Core.State)

local player = Players.LocalPlayer
local Visuals = {}

type Drawn = { model: Model, moving: boolean, base: CFrame, spin: number, float: number, born: number, fall: boolean }
local drawn: { [BasePart]: Drawn } = {}
local container = Instance.new("Folder")
container.Name = "Visuals"

local ANIMATE_DISTANCE = 900
local build = 0

-- Worlds stand 4000 studs apart along X, the Galaxy zone lies at Z = 6000.
local function worldOf(position: Vector3): number
	return if position.Z > 3000 then -1 else math.floor(position.X / 4000 + 0.5)
end

local function current(): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then worldOf(root.Position) else 0
end

local function hidden(marker: BasePart): boolean
	if marker:GetAttribute("Deco") and Settings.low() then
		return true
	end
	local relic = marker:GetAttribute("RelicId")
	return relic ~= nil and State.data ~= nil and State.data.relics[relic] == true
end

local function draw(marker: BasePart)
	local name = marker:GetAttribute("Model")
	if drawn[marker] or type(name) ~= "string" or not Models.exists(name) or not marker.Parent or hidden(marker) then
		return
	end
	local spin = (marker:GetAttribute("Spin") or 0) :: number
	local float = (marker:GetAttribute("Float") or 0) :: number
	local pickup = marker:GetAttribute("Pickup")
	if pickup or marker:GetAttribute("RelicId") then
		spin, float = 60, if pickup == "meteor" then 0 else 0.6
	end
	local moving = spin ~= 0 or float ~= 0
	local model = Models.create(name, marker.CFrame, {
		scale = (marker:GetAttribute("Scale") or 1) :: number,
		dynamic = moving,
		parent = container,
		shadow = not marker:GetAttribute("Deco"),
	})
	drawn[marker] = {
		model = model,
		moving = moving,
		base = marker.CFrame,
		spin = spin,
		float = float,
		born = os.clock(),
		fall = pickup == "meteor",
	}
end

local function erase(marker: BasePart)
	local entry = drawn[marker]
	if entry then
		drawn[marker] = nil
		entry.model:Destroy()
	end
end

-- Removes the models of other worlds and draws this one, nearest first.
function Visuals.refresh()
	build += 1
	local job = build
	local world = current()
	for marker in table.clone(drawn) do
		if worldOf(marker.Position) ~= world or hidden(marker) then
			erase(marker)
		end
	end
	local character = player.Character
	local here = if character then character:GetPivot().Position else Vector3.zero
	local list: { { marker: BasePart, distance: number } } = {}
	for _, marker in CollectionService:GetTagged("Visual") do
		if marker:IsA("BasePart") and not drawn[marker] and marker:IsDescendantOf(Workspace) and worldOf(marker.Position) == world then
			table.insert(list, { marker = marker, distance = (marker.Position - here).Magnitude })
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		return a.distance < b.distance
	end)
	task.spawn(function()
		for i, entry in list do
			if job ~= build then
				return
			end
			draw(entry.marker)
			if i % 25 == 0 then
				task.wait()
			end
		end
	end)
end

function Visuals.model(marker: Instance): Model?
	local entry = drawn[marker :: BasePart]
	return entry and entry.model
end

local function animate()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	local eye = camera.CFrame.Position
	for _, entry in drawn do
		if entry.moving and (entry.base.Position - eye).Magnitude < ANIMATE_DISTANCE then
			local offset = if entry.float ~= 0 then math.sin(now * 0.9 + entry.base.X) * entry.float else 0
			if entry.fall then
				-- Meteors come down from the sky during the first second.
				local t = math.min((now - entry.born) / 0.9, 1)
				offset = (1 - t * t) * 160
			end
			Models.move(entry.model, entry.base * CFrame.new(0, offset, 0) * CFrame.Angles(0, math.rad(entry.spin) * now, 0))
		end
	end
end

function Visuals.start()
	container.Parent = Workspace
	CollectionService:GetInstanceAddedSignal("Visual"):Connect(function(marker)
		if marker:IsA("BasePart") and worldOf(marker.Position) == current() then
			draw(marker)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("Visual"):Connect(function(marker)
		erase(marker :: BasePart)
	end)
	player:GetAttributeChangedSignal("World"):Connect(function()
		task.wait() -- the character is moved in the same frame
		Visuals.refresh()
	end)
	local low = Settings.low()
	State.changed:connect(function(fields)
		if fields.relics or (fields.settings and Settings.low() ~= low) then
			low = Settings.low()
			Visuals.refresh()
		end
	end)
	RunService.PreRender:Connect(animate)
	Visuals.refresh()
end

return Visuals
