--!strict
-- Builds the world around the player from the lists assets/places (map/build.luau), the nearest things first,
-- and moves what flies and turns there. Workspace.Map holds only what the server needs: floors, points, prompts.
-- Also draws the things everybody has alone or that fall from the sky: relics, meteors, orbs (tag "Visual").
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Worlds = require(ReplicatedStorage.Shared.Config.Worlds)
local ModelLibrary = require(ReplicatedStorage.Shared.ModelLibrary)
local Assets = require(script.Parent.Parent.Core.Assets)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local Signal = require(script.Parent.Parent.Core.Signal)
local State = require(script.Parent.Parent.Core.State)

local player = Players.LocalPlayer
local Scenery = {
	loading = Signal.new(), -- share of the ground of a new world that is here, 1 when the player can walk
}

local NEAR = 260 -- farther things are moved less often
local FAR_FRAMES = 6
local SLICE = 0.003 -- seconds of building in one frame
local HOLD = 25 -- seconds a player waits for the ground of a world at most

type Mover = { model: Model, base: CFrame, spin: number, float: number, born: number, falls: boolean }
local movers: { Mover } = {}
local turning: { Mover } = {} -- things of the worlds, also of those that are not shown
local drawn: { [BasePart]: Mover } = {}

-- Folders of a world wait here while the player is somewhere else.
local hidden = Instance.new("Folder")
hidden.Name = "HiddenScenery"
local container = Instance.new("Folder")
container.Name = "Visuals"

type Set = { world: string, home: Instance, folder: Instance, kind: string }
local sets: { Set } = {}
local terminals: { Model } = {} -- they stand between the camera and the rocket
local cleared: { BasePart } = {}
local shown = "" -- the world whose scenery is in Workspace

local function current(): string
	return tostring(player:GetAttribute("World") or "Earth")
end

local function mover(model: Model, base: CFrame, spin: number, float: number, falls: boolean): Mover
	return { model = model, base = base, spin = math.rad(spin), float = float, born = os.clock(), falls = falls }
end

local function collect()
	movers = {}
	for i = #turning, 1, -1 do
		local item = turning[i]
		if item.model:IsDescendantOf(Workspace) then
			table.insert(movers, item)
		elseif not item.model.Parent then
			table.remove(turning, i) -- its world has been taken down
		end
	end
	for _, entry in drawn do
		table.insert(movers, entry)
	end
end

---------------------------------------------------------------- lists of the map
export type Row = { model: string, layer: string, cframe: CFrame, scale: number, solid: boolean, shadow: boolean, spin: number, float: number }
local rows: { [string]: { Row } } = {}

-- "Base" or the id of a world. Calls back when the list is here.
function Scenery.list(name: string, rank: number, done: ({ Row }) -> ())
	Assets.want("Place" .. name, rank, function(item)
		if not rows[name] and item:IsA("StringValue") then
			local place = HttpService:JSONDecode(item.Value)
			local list: { Row } = {}
			for _, r in place.rows do
				local turn, flags = r[6], r[8] or 0
				local rotation = if type(turn) == "table"
					then CFrame.fromEulerAnglesYXZ(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
					else CFrame.Angles(0, math.rad(turn), 0)
				table.insert(list, {
					model = place.models[r[1]],
					layer = r[2],
					cframe = CFrame.new(r[3], r[4], r[5]) * rotation,
					scale = r[7],
					solid = flags % 2 == 0,
					shadow = flags < 2,
					spin = r[9] or 0,
					float = r[10] or 0,
				})
			end
			rows[name] = list
		end
		done(rows[name] or {})
	end)
end

-- The models that a list needs, those of one layer or all.
function Scenery.names(list: { Row }, layer: string?): { string }
	local found, names = {}, {}
	for _, row in list do
		if not found[row.model] and (not layer or row.layer == layer) then
			found[row.model] = true
			table.insert(names, row.model)
		end
	end
	return names
end

-- Puts the things of a list into the folders of their layers ("G" = Ground ...), a few in every frame. Yields.
-- alive: building stops as soon as it says false
function Scenery.build(list: { Row }, origin: CFrame, folders: { [string]: Instance }, eye: Vector3, rank: number, alive: () -> boolean): { Model }
	local order: { { row: Row, far: number } } = {}
	for _, row in list do
		if folders[row.layer] then
			local far = ((origin * row.cframe).Position - eye).Magnitude
			table.insert(order, { row = row, far = if row.layer == "G" then far - 1e5 else far })
		end
	end
	table.sort(order, function(a: any, b: any): boolean
		return a.far < b.far
	end)
	local made: { Model } = {}
	local started = os.clock()
	for _, entry in order do
		local row = entry.row
		local cframe = origin * row.cframe
		local model = Models.create(row.model, cframe, {
			scale = row.scale,
			shadow = row.shadow,
			parent = folders[row.layer],
			rank = if entry.far < 90 then rank else math.max(rank, Assets.FAR),
		})
		if row.solid then
			ModelLibrary.addHitboxes(model, row.model, cframe, row.scale)
		end
		if row.spin ~= 0 or row.float ~= 0 then
			local item = mover(model, cframe, row.spin, row.float, false)
			table.insert(turning, item)
			if model:IsDescendantOf(Workspace) then
				table.insert(movers, item)
			end
		end
		if string.sub(row.model, 1, 8) == "Terminal" then
			table.insert(terminals, model)
		end
		table.insert(made, model)
		if os.clock() - started > SLICE then
			task.wait()
			if not alive() then
				break
			end
			started = os.clock()
		end
	end
	return made
end

---------------------------------------------------------------- relics, meteors, orbs
local function worldOf(position: Vector3): string?
	if position.Z > 3000 then
		return "Galaxy"
	end
	for _, world in Worlds.List do
		if (world.center - position).Magnitude < 1500 then
			return world.id
		end
	end
	return nil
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
	local entry = mover(model, marker.CFrame, 60, if falls then 0 else 0.6, falls)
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
type Site = { made: { Model }, main: boolean, deco: boolean, run: number }
local sites: { [string]: Site } = {}

local function takeDown(world: string)
	local site = sites[world]
	if site then
		sites[world] = nil
		site.run += 1
		for _, model in site.made do
			model:Destroy()
		end
	end
end

-- Until the ground of a new world is here the player stands still.
local function hold(list: { Row }, world: string)
	local names = Scenery.names(list, "G")
	if Assets.share(names) >= 1 then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local limit = os.clock() + HOLD
	while shown == world and Assets.share(names) < 1 and os.clock() < limit do
		if root and root:IsA("BasePart") then
			root.Anchored = true
		end
		Scenery.loading:fire(Assets.share(names))
		task.wait(0.1)
	end
	if root and root:IsA("BasePart") and not player:GetAttribute("Flying") then
		root.Anchored = false
	end
	Scenery.loading:fire(1)
end

-- Builds what is not built yet; on low graphics without the small things.
local function build(world: string)
	local site = sites[world]
	if not site then
		site = { made = {}, main = false, deco = false, run = 0 }
		sites[world] = site
	end
	local main, deco = not site.main, not site.deco and not Settings.low()
	if not main and not deco then
		return
	end
	site.main, site.deco = true, site.deco or deco
	local run = site.run
	Scenery.list(world, Assets.NOW, function(list)
		local folders: { [string]: Instance } = {}
		for _, set in sets do
			if set.world == world and (if set.kind == "Deco" then deco else main) then
				folders[string.sub(set.folder.Name, 1, 1)] = set.folder
			end
		end
		if main and world ~= "Earth" then
			task.spawn(hold, list, world)
		end
		local camera = Workspace.CurrentCamera
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local eye = if root and root:IsA("BasePart") then root.Position elseif camera then camera.CFrame.Position else Vector3.zero
		local made = Scenery.build(list, CFrame.identity, folders, eye, Assets.NEAR, function()
			return site.run == run
		end)
		for _, model in made do
			if site.run == run then
				table.insert(site.made, model)
			else
				model:Destroy()
			end
		end
	end)
end

-- world = nil: open space, nothing of the map is needed.
function Scenery.show(world: string?)
	shown = world or ""
	local low = Settings.low()
	for _, set in sets do
		-- the ground stays: players of a flight still stand there
		local visible = set.kind == "Ground" or (set.world == shown and not (set.kind == "Deco" and low))
		local parent = if visible then set.home else hidden
		if set.folder.Parent ~= parent then
			set.folder.Parent = parent
		end
	end
	if world then
		for other in table.clone(sites) do
			if other ~= world and other ~= "Earth" then
				takeDown(other)
			end
		end
		task.spawn(build, world)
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
	for i = #terminals, 1, -1 do
		if not terminals[i].Parent then
			table.remove(terminals, i)
		end
	end
	for _, model in if pad then terminals else {} do
		if pad and model.Parent and (model:GetPivot().Position - pad.Position).Magnitude < 55 then
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = 1
					table.insert(cleared, part)
				end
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
	container.Parent = Workspace
	local map = Workspace:WaitForChild("Map")
	local function add(world: string, home: Instance?)
		for _, name in { "Ground", "Scenery", "Deco" } do
			local folder = home and home:FindFirstChild(name)
			if home and folder then
				table.insert(sets, { world = world, home = home, folder = folder, kind = name })
			end
		end
	end
	add("Earth", map:WaitForChild("SharedSpaceport"))
	for _, world in map:WaitForChild("Worlds"):GetChildren() do
		add(world.Name, world)
	end

	CollectionService:GetInstanceAddedSignal("Visual"):Connect(function(marker)
		draw(marker :: BasePart)
	end)
	CollectionService:GetInstanceRemovedSignal("Visual"):Connect(function(marker)
		erase(marker :: BasePart)
	end)
	player:GetAttributeChangedSignal("World"):Connect(function()
		Scenery.show(current())
	end)
	local low = Settings.low()
	State.changed:connect(function(fields)
		if fields.relics or (fields.settings and Settings.low() ~= low) then
			low = Settings.low()
			Scenery.show(if shown ~= "" then shown else nil)
		end
	end)
	RunService.PreRender:Connect(animate)
	Scenery.show(current())
end

return Scenery
