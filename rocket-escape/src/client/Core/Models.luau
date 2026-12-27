--!strict
-- Models that only this client sees: rockets, pets, things in the sky, icons.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelLibrary = require(ReplicatedStorage.Shared.ModelLibrary)

local Models = {}

type Options = {
	scale: number?,
	dynamic: boolean?, -- parts follow Root through welds: cheap to move every frame
	parent: Instance?,
	shadow: boolean?,
	color: Color3?, -- paints the whole model, used for silhouettes of locked items
}

Models.info = ModelLibrary.info

function Models.exists(name: string): boolean
	return ModelLibrary.info(name) ~= nil
end

local function empty(name: string, cframe: CFrame): Model
	warn(`[Models] {name} is missing in ReplicatedStorage.Models`)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CFrame = cframe
	root.Parent = model
	model.PrimaryPart = root
	return model
end

function Models.create(name: string, cframe: CFrame, options: Options?): Model
	local settings: Options = options or {}
	local model = ModelLibrary.clone(name, cframe, settings.scale) or empty(name, cframe)
	local root = model.PrimaryPart
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= root then
			if settings.shadow == false then
				part.CastShadow = false
			end
			if settings.color then
				if part:IsA("PartOperation") then
					part.UsePartColor = true
				end
				part.Color = settings.color
				part.Material = Enum.Material.SmoothPlastic
				part.Transparency = 0
			end
			if settings.dynamic and root then
				local weld = Instance.new("Weld")
				weld.Part0 = root
				weld.Part1 = part
				weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = part
				part.Massless = true
				part.Anchored = false
			end
		end
	end
	model.Parent = settings.parent
	return model
end

-- The only part of a simple model (Smoke, Flame): painted in one colour, its size may be changed freely.
function Models.piece(name: string, color: Color3, parent: Instance?): BasePart?
	local folder = ReplicatedStorage:FindFirstChild("Models")
	local source = folder and folder:FindFirstChild(name)
	local part = source and source:FindFirstChildWhichIsA("PartOperation")
	if not part then
		return nil
	end
	local copy = part:Clone()
	copy.Name = name
	copy.UsePartColor = true
	copy.Color = color
	copy.CastShadow = false
	copy.Parent = parent
	return copy
end

-- For models made with `dynamic`.
function Models.move(model: Model, cframe: CFrame)
	local root = model.PrimaryPart
	if root then
		root.CFrame = cframe
	end
end

return Models
