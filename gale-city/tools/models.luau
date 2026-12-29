-- Runs on a Roblox server (tools/models.py sends it): joins the convex solids of blender/export.py into
-- PartOperations and returns the finished models as an .rbxm file.
-- A model gets one PartOperation per material and shading; the colours stay painted on the surface.
local input = ...
local GeometryService = game:GetService("GeometryService")
local SerializationService = game:GetService("SerializationService")
local HttpService = game:GetService("HttpService")

local recipe = HttpService:JSONDecode(buffer.tostring(input.BinaryInput))
local UNIT = 16 -- studs of a unit shape while it is cut
local SMOOTH = 40 -- degrees, only edges sharper than this stay visible on soft shapes
local NAMES = { SmoothPlastic = "Body", Neon = "Glow" }
local started = os.clock()

local function options(collide: boolean?)
	return {
		CollisionFidelity = if collide then Enum.CollisionFidelity.PreciseConvexDecomposition else Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
		SplitApart = false,
	}
end
local OPTIONS = options()

local function block(size: Vector3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	part.CFrame = cframe
	return part
end

-- Runs the jobs side by side and waits for all of them.
local problems: { string } = {}
local function parallel(jobs: { () -> () }, width: number)
	local nextJob, running = 1, 0
	while nextJob <= #jobs or running > 0 do
		while running < width and nextJob <= #jobs do
			local job = jobs[nextJob]
			nextJob += 1
			running += 1
			task.spawn(function()
				local ok, message = pcall(job)
				if not ok then
					table.insert(problems, tostring(message))
				end
				running -= 1
			end)
		end
		task.wait()
	end
end

local shapes: { BasePart } = {}
local jobs = {}
for index, cuts in recipe.shapes do
	table.insert(jobs, function()
		local base = block(Vector3.one * UNIT, CFrame.identity)
		shapes[index] = base
		if #cuts == 0 then
			return
		end
		local blocks = {}
		for _, plane in cuts do
			local normal = Vector3.new(plane[1], plane[2], plane[3]).Unit
			local side = if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
			local right = normal:Cross(side).Unit
			local centre = normal * (plane[4] * UNIT + UNIT * 1.5)
			table.insert(blocks, block(Vector3.new(UNIT * 4, UNIT * 4, UNIT * 3), CFrame.fromMatrix(centre, right, normal:Cross(right), normal)))
		end
		local result = GeometryService:SubtractAsync(base, blocks, OPTIONS)[1]
		if not result then
			error(`shape {index} is empty`)
		end
		shapes[index] = result :: any
	end)
end
parallel(jobs, 24)
local cutTime = os.clock() - started

local folder = Instance.new("Folder")
folder.Name = "Models"
local info = {}
jobs = {}
for name, asset in recipe.assets do
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = folder
	local root = block(Vector3.one * 0.2, CFrame.identity)
	root.Name = "Root"
	root.Transparency = 1
	root.CanCollide, root.CanTouch, root.CanQuery, root.CastShadow = false, false, false, false
	root.Parent = model
	model.PrimaryPart = root
	local low, high = Vector3.new(unpack(asset.lo)), Vector3.new(unpack(asset.hi))
	local span = math.max(high.X - low.X, high.Y - low.Y, high.Z - low.Z)
	local k = math.clamp(200 / span, 0.5, 16) -- small models are joined enlarged: parts below 0.05 studs do not exist
	info[name] = {}
	for _, group in asset.groups do
		table.insert(jobs, function()
			local fidelity = options(asset.collide)
			local parts = {}
			for _, row in group.pieces do
				local part = shapes[row[1] + 1]:Clone()
				part.Size = Vector3.new(row[14], row[15], row[16]) * k
				part.CFrame = CFrame.new(row[2] * k, row[3] * k, row[4] * k, unpack(row, 5, 13))
				part.Color = Color3.fromHex(row[17])
				if part:IsA("PartOperation") then
					part.UsePartColor = true
				end
				table.insert(parts, part)
			end
			local lo, hi = Vector3.new(unpack(group.lo)), Vector3.new(unpack(group.hi))
			local centre, size = (lo + hi) / 2, hi - lo
			local first = table.remove(parts, 1) :: BasePart
			local colour = first.Color
			local result: any = first
			if #parts > 0 then
				result = GeometryService:UnionAsync(first, parts, fidelity)[1]
			end
			if not result then
				error(`{name} {group.material}: nothing left`)
			end
			-- The result keeps the axes of the first solid: an even box around it turns it to the axes of the model.
			local box = block(size * k * 1.02, CFrame.new(centre * k))
			if asset.cut then -- a ground stands on feet that overlap each other: they are cut off
				local top = hi.Y + 1
				box.Size = Vector3.new(size.X + 8, top - asset.cut, size.Z + 8) * k
				box.Position = Vector3.new(centre.X, (top + asset.cut) / 2, centre.Z) * k
			end
			result = GeometryService:IntersectAsync(box, { result }, fidelity)[1]
			if not result then
				error(`{name} {group.material}: lost its shape`)
			end
			local got = result.Size / k
			result.Name = (if group.paint then "Paint" else NAMES[group.material] or group.material) .. (if group.flat then "" else "Soft")
			result.Size = got
			result.CFrame = CFrame.new(if asset.cut then result.Position / k else centre)
			result.Material = Enum.Material[group.material]
			result.Transparency = group.clear
			result.Color = colour
			result.UsePartColor = group.paint == true -- the game changes the colour of this part
			result.SmoothingAngle = if group.flat then 0 else SMOOTH
			result.CanCollide, result.CanTouch, result.CanQuery = asset.collide == true, false, asset.collide == true
			result.CastShadow = group.material ~= "Neon" and group.clear < 0.2
			result.Parent = model
			table.insert(info[name], { result.Name, result.TriangleCount, #group.pieces, if asset.cut then 0 else math.floor((got - size).Magnitude * 1000) / 1000 })
		end)
	end
end
parallel(jobs, 16)

local file = SerializationService:SerializeInstancesAsync(folder:GetChildren())
return {
	BinaryOutput = file,
	ReturnValues = { { cut = cutTime, total = os.clock() - started, problems = problems, info = info, bytes = buffer.len(file) } },
}
