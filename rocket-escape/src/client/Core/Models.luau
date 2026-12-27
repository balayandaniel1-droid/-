--!strict
-- Turns the Blender models into Roblox models. Where the geometry comes from, in this order:
--   1. ReplicatedStorage.Assets.<Pack> - packs uploaded or imported by the creator (see README)
--   2. ReplicatedStorage.Shared.MeshData - built here through EditableMesh
--   3. simple rounded parts, when the device or the place does not allow EditableMesh
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MeshIndex = require(Shared.MeshIndex)
local AssetIds = require(Shared.Config.AssetIds)

local Models = {}

type Source = { part: BasePart, info: any }
type Options = {
	scale: number?,
	dynamic: boolean?, -- parts follow the root through welds: move it with model.PrimaryPart.CFrame
	parent: Instance?,
	shadow: boolean?,
	color: Color3?, -- paints the whole model, used for silhouettes of locked items
}

local ready: { [string]: { Source } } = {}
local waiting: { [string]: { () -> () } } = {}
local queue: { string } = {}
local working = false
local keep: { any } = {} -- EditableMesh objects must stay referenced while MeshParts use them
local warned = false

local function vector(t: any): Vector3
	return Vector3.new(t[1] :: number, t[2] :: number, t[3] :: number)
end

-- MeshData: u16 vertices, u16 triangles, 9 bytes per vertex (3 x i16 position, 3 x i8 normal), u16 indices.
local function build(text: string, size: Vector3): MeshPart?
	local mesh = AssetService:CreateEditableMesh()
	if not mesh then
		return nil -- the device has no memory budget left
	end
	local data = EncodingService:Base64Decode(buffer.fromstring(text))
	local vertices, triangles = buffer.readu16(data, 0), buffer.readu16(data, 2)
	local ids: { number }, normals: { number } = table.create(vertices) :: any, table.create(vertices) :: any
	for i = 0, vertices - 1 do
		local at = 4 + i * 9
		ids[i + 1] = mesh:AddVertex(Vector3.new(
			buffer.readi16(data, at) / 65534 * size.X,
			buffer.readi16(data, at + 2) / 65534 * size.Y,
			buffer.readi16(data, at + 4) / 65534 * size.Z
		))
		normals[i + 1] = mesh:AddNormal(Vector3.new(buffer.readi8(data, at + 6), buffer.readi8(data, at + 7), buffer.readi8(data, at + 8)).Unit)
	end
	local base = 4 + vertices * 9
	for i = 0, triangles - 1 do
		local at = base + i * 6
		local a, b, c = buffer.readu16(data, at) + 1, buffer.readu16(data, at + 2) + 1, buffer.readu16(data, at + 4) + 1
		local face = mesh:AddTriangle(ids[a], ids[b], ids[c])
		mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	table.insert(keep, mesh)
	return part
end

local function fallback(size: Vector3): BasePart
	local part = Instance.new("Part")
	part.Size = size
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local packs: { [string]: { [string]: MeshPart } | false } = {}
local function fromPack(pack: string, name: string): MeshPart?
	if packs[pack] == nil then
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		if not assets and (AssetIds[pack] or 0) ~= 0 then
			assets = ReplicatedStorage:WaitForChild("Assets", 15)
		end
		local folder = assets and (assets:FindFirstChild(pack) or ((AssetIds[pack] or 0) ~= 0 and assets:WaitForChild(pack, 15)))
		if folder then
			local map: { [string]: MeshPart } = {}
			for _, item in folder:GetDescendants() do
				if item:IsA("MeshPart") then
					map[item.Name] = item
				end
			end
			packs[pack] = map
		else
			packs[pack] = false
		end
	end
	local map = packs[pack]
	return if map then map[name] else nil
end

local function prepare(name: string): { Source }
	local asset = MeshIndex.Assets[name]
	local list: { Source } = {}
	local module: Instance? = nil
	local folder = Shared:FindFirstChild("MeshData")
	local pack = folder and folder:FindFirstChild(asset.pack)
	module = pack and pack:FindFirstChild(name)
	local data: any = nil
	for _, info in asset.parts do
		local palette = info[1]
		local size = vector(info[3])
		local part: BasePart? = fromPack(asset.pack, name .. "__" .. palette)
		if part then
			part = part:Clone()
		elseif module and module:IsA("ModuleScript") then
			data = data or (require :: any)(module)
			local ok, result = pcall(build, data[palette], size)
			if ok then
				part = result
			elseif not warned then
				warned = true
				warn(`[Models] EditableMesh is not available: {result}. Upload assets/models/*.glb and fill Config/AssetIds.`)
			end
		end
		local final = part or fallback(size)
		local look = MeshIndex.Palette[palette]
		for _, child in final:GetChildren() do
			if child:IsA("SurfaceAppearance") then
				child:Destroy()
			end
		end
		if final:IsA("MeshPart") then
			final.TextureID = ""
		end
		final.Name = palette
		final.Color = look[1]
		final.Material = look[2]
		final.Transparency = look[3]
		final.Anchored = true
		final.CanCollide = false
		final.CanTouch = false
		final.CanQuery = false
		table.insert(list, { part = final, info = info })
	end
	return list
end

local function work()
	if working then
		return
	end
	working = true
	task.spawn(function()
		local started = os.clock()
		while #queue > 0 do
			local name = table.remove(queue, 1) :: string
			if not ready[name] then
				local ok, result = pcall(prepare, name)
				if not ok then
					warn(`[Models] {name}: {result}`)
				end
				ready[name] = if ok then result else {}
			end
			local callbacks = waiting[name]
			waiting[name] = nil
			for _, callback in callbacks or {} do
				task.spawn(callback)
			end
			-- Keep the frame rate while a new world is being built.
			if os.clock() - started > 0.006 then
				task.wait()
				started = os.clock()
			end
		end
		working = false
	end)
end

function Models.exists(name: string): boolean
	return MeshIndex.Assets[name] ~= nil
end

function Models.info(name: string): any
	return MeshIndex.Assets[name]
end

-- Runs callback when the geometry is ready (at once if it already is).
function Models.whenReady(name: string, callback: () -> (), urgent: boolean?)
	if ready[name] then
		callback()
		return
	end
	if not waiting[name] then
		waiting[name] = {}
		table.insert(queue, if urgent then 1 else #queue + 1, name)
	elseif urgent then
		local index = table.find(queue, name)
		if index then
			table.remove(queue, index)
			table.insert(queue, 1, name)
		end
	end
	table.insert(waiting[name], callback)
	work()
end

-- Returns a model at once; its parts appear as soon as the geometry is ready.
-- The model's pivot is the origin of the Blender model: the ground point of props, the nozzle level of rockets.
function Models.create(name: string, cframe: CFrame, options: Options?): Model
	local settings: Options = options or {}
	local scale = settings.scale or 1
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.CFrame = cframe
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = settings.parent

	local paint = settings.color
	local dead = false
	model.Destroying:Once(function()
		dead = true
	end)
	Models.whenReady(name, function()
		if dead then
			return
		end
		for _, source in ready[name] do
			local part = source.part:Clone()
			local offset = CFrame.new(vector(source.info[2]) * scale)
			part.Size = vector(source.info[3]) * scale
			part.CFrame = root.CFrame * offset
			if settings.shadow == false or part.Transparency > 0.2 then
				part.CastShadow = false
			end
			if paint then
				part.Color = paint :: Color3
				part.Material = Enum.Material.SmoothPlastic
				part.Transparency = 0
			end
			if settings.dynamic then
				part.Anchored = false
				part.Massless = true
				local weld = Instance.new("Weld")
				weld.Part0 = root
				weld.Part1 = part
				weld.C0 = offset
				weld.Parent = part
			end
			part.Parent = model
		end
		model:SetAttribute("Ready", true)
	end, settings.dynamic)
	return model
end

function Models.move(model: Model, cframe: CFrame)
	local root = model.PrimaryPart
	if root then
		root.CFrame = cframe
	end
end

function Models.preload(names: { string })
	for _, name in names do
		Models.whenReady(name, function() end)
	end
end

return Models
