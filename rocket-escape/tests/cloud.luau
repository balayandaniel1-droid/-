-- Runs on a real Roblox server: python3 tools/roblox.py test [version]
-- Starts every service, checks a DataStore round trip, all models, the map, the sounds and the ways on foot.
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local DataStoreService = game:GetService("DataStoreService")
local LogService = game:GetService("LogService")
local PathfindingService = game:GetService("PathfindingService")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local out: any = { errors = {}, logs = {} }
local function problem(text: string)
	if #out.errors < 40 then
		table.insert(out.errors, text)
	end
end
local function try(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		problem(`{name}: {err}`)
	end
end
LogService.MessageOut:Connect(function(text, kind)
	if kind ~= Enum.MessageType.MessageOutput and #out.logs < 40 then
		table.insert(out.logs, kind.Name .. ": " .. text)
	end
end)

---------------------------------------------------------------- the server, in the order of Server.Main
local Services = SSS.Server.Services
local ORDER = {
	"Router",
	"DataService",
	"EconomyService",
	"RocketService",
	"WorldService",
	"PetService",
	"QuestService",
	"RebirthService",
	"BaseService",
	"EventService",
	"LaunchService",
	"LeaderboardService",
	"ReportService",
}
for _, name in ORDER do
	try(name, function()
		local service = require(Services[name]) :: any
		if service.start then
			local done = false
			task.spawn(function()
				try(name .. ".start", service.start)
				done = true
			end)
			local began = os.clock()
			while not done and os.clock() - began < 5 do
				task.wait()
			end
			if not done then
				problem(name .. ".start did not return")
			end
		end
	end)
end
if #Services:GetChildren() ~= #ORDER then
	problem(`{#Services:GetChildren()} services, {#ORDER} in the test`)
end

try("datastore", function()
	local store = DataStoreService:GetDataStore("SelfTest")
	store:UpdateAsync("k", function(value)
		return { data = require(RS.Shared.ProfileTemplate)(), n = ((value and value.n) or 0) + 1 }
	end)
	out.stored = store:GetAsync("k").n
	store:RemoveAsync("k")
end)

---------------------------------------------------------------- models
local Info = require(RS.Shared.ModelInfo) :: any
local Library = require(RS.Shared.ModelLibrary) :: any
local models, triangles, operations = 0, 0, 0
for name, info in Info do
	for _, scale in { 1, 0.4, 2.5 } do
		local model = Library.clone(name, CFrame.new(0, 500, 0), scale)
		if not model then
			problem(`{name} is missing`)
			break
		end
		local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part ~= model.PrimaryPart then
				local own = model.PrimaryPart.CFrame:ToObjectSpace(part.CFrame)
				local x, y, z = own.XVector * part.Size.X / 2, own.YVector * part.Size.Y / 2, own.ZVector * part.Size.Z / 2
				local half = x:Abs() + y:Abs() + z:Abs()
				low, high = low:Min(own.Position - half), high:Max(own.Position + half)
				if scale == 1 and part:IsA("PartOperation") then
					operations += 1
					triangles += part.TriangleCount
				end
				if not part.Anchored then
					problem(`{name}: {part.Name} is not anchored`)
				end
			end
		end
		local size, wanted = high - low, info.size * scale
		if (size - wanted).Magnitude > 0.2 + wanted.Magnitude * 0.05 then
			problem(`{name} x{scale}: size {size}, expected {wanted}`)
		end
		model:Destroy()
	end
	models += 1
end
out.models, out.parts, out.triangles = models, operations, triangles

---------------------------------------------------------------- map
local map = workspace.Map
local moving = 0
for _, model in CollectionService:GetTagged("Moving") do
	moving += 1
	local root = model:FindFirstChild("Root")
	if not root or (model:GetPivot().Position - root.Position).Magnitude > 0.01 then
		problem(`{model:GetFullName()} turns around a wrong point`)
	end
end
out.moving = moving
local loose = 0
for _, part in map:GetDescendants() do
	if part:IsA("BasePart") and not part.Anchored then
		loose += 1
	end
end
if loose > 0 then
	problem(`{loose} parts of the map are not anchored`)
end

---------------------------------------------------------------- ways on foot
out.ways = {}
local function way(name: string, from: Vector3, to: Vector3)
	try(name, function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		path:ComputeAsync(from + Vector3.yAxis * 3, to + Vector3.yAxis * 3)
		local points = path:GetWaypoints()
		if path.Status ~= Enum.PathStatus.Success then
			problem(`no way {name}: {path.Status.Name}`)
			return
		end
		local length = 0
		for i = 2, #points do
			length += (points[i].Position - points[i - 1].Position).Magnitude
		end
		out.ways[name] = math.round(length)
	end)
end
local base = map.PersonalBases.Base1
local spawnAt = base.Spawn.Position
way("to the pad", spawnAt, base.Pad.CFrame * Vector3.new(0, -1.8, -24))
for _, name in { "RocketTerminal", "UpgradeTerminal", "BaseTerminal", "EggNest", "Altar" } do
	local spot = base:FindFirstChild(name, true)
	if spot then
		way("to " .. name, spawnAt, spot.CFrame * Vector3.new(0, -4.5, -4))
	else
		problem("no " .. name)
	end
end
way("to the spaceport", spawnAt, map.SharedSpaceport.Arrival.Position)
for _, world in map.Worlds:GetChildren() do
	local pad = world:FindFirstChild("Pad1", true)
	if pad then
		way("on " .. world.Name, world.Arrival.Position, pad.CFrame * Vector3.new(0, -1.8, -24))
	end
end

---------------------------------------------------------------- sounds
local waiting, loaded = 0, 0
for name, entry in require(RS.Shared.Config.Sounds) :: any do
	for _, id in entry.tracks or { entry.id } do
		waiting += 1
		task.spawn(function()
			local sound = Instance.new("Sound")
			sound.SoundId = "rbxassetid://" .. id
			sound.Parent = workspace
			ContentProvider:PreloadAsync({ sound }, function(_, status)
				if status == Enum.AssetFetchStatus.Success then
					loaded += 1
				else
					problem(`sound {name} {id}: {status.Name}`)
				end
			end)
			sound:Destroy()
			waiting -= 1
		end)
	end
end
local began = os.clock()
while waiting > 0 and os.clock() - began < 40 do
	task.wait(0.1)
end
out.sounds = loaded
return out
