--!strict
-- Copies of ReplicatedStorage.Models that only this client sees. The part Root marks the origin of a model.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelLibrary = require(ReplicatedStorage.Shared.ModelLibrary)

local Models = {}
local library = ReplicatedStorage:WaitForChild("Models")

type Options = {
	scale: number?,
	dynamic: boolean?, -- parts follow Root through welds: cheap to move every frame
	parent: Instance?,
	shadow: boolean?,
	color: Color3?, -- paints the whole model
	paint: Color3?, -- paints the parts called Paint
}

Models.info = ModelLibrary.info

function Models.paint(model: Model, color: Color3)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 5) == "Paint" then
			part.Color = color
		end
	end
end

function Models.create(name: string, cframe: CFrame, options: Options?): Model
	local settings: Options = options or {}
	local source = library:FindFirstChild(name)
	if not source or not source:IsA("Model") then
		warn(`[Models] there is no model {name}`)
		return Instance.new("Model")
	end
	local model = source:Clone()
	if settings.scale then
		model:ScaleTo(settings.scale)
	end
	model:PivotTo(cframe)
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
	if settings.paint then
		Models.paint(model, settings.paint)
	end
	model.Parent = settings.parent
	return model
end

return Models
