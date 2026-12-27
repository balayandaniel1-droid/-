--!strict
-- Models that only this client sees: the map, rockets, pets, things in the sky, icons.
-- A model whose parts have not come yet (Core/Assets) is empty and gets them later, it can be moved and scaled at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelLibrary = require(ReplicatedStorage.Shared.ModelLibrary)
local Assets = require(script.Parent.Assets)

local Models = {}

type Options = {
	scale: number?,
	dynamic: boolean?, -- parts follow Root through welds: cheap to move every frame
	parent: Instance?,
	shadow: boolean?,
	color: Color3?, -- paints the whole model, used for silhouettes of locked items
	rank: number?, -- how urgent it is, see Assets
	ready: ((Model) -> ())?, -- called once the parts are there
}

Models.info = ModelLibrary.info

function Models.exists(name: string): boolean
	return ModelLibrary.info(name) ~= nil
end

local function shell(name: string, cframe: CFrame): Model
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
	return model
end

local function finish(model: Model, settings: Options)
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
	if settings.ready then
		settings.ready(model)
	end
end

local function copy(source: Instance, cframe: CFrame, scale: number): Model
	local model = source:Clone() :: Model
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	model:PivotTo(cframe)
	return model
end

function Models.create(name: string, cframe: CFrame, options: Options?): Model
	local settings: Options = options or {}
	local source = Assets.get(name)
	if source then
		local model = copy(source, cframe, settings.scale or 1)
		finish(model, settings)
		model.Parent = settings.parent
		return model
	end
	local model = shell(name, cframe)
	if settings.scale then
		model:ScaleTo(settings.scale)
	end
	model.Parent = settings.parent
	if not ModelLibrary.info(name) then
		warn(`[Models] there is no model {name}`)
		return model
	end
	Assets.want(name, settings.rank or Assets.NOW, function(item)
		local root = model.PrimaryPart
		if not root or not root.Parent then
			return -- destroyed meanwhile
		end
		local filled = copy(item, root.CFrame, model:GetScale())
		for _, part in filled:GetChildren() do
			if part ~= filled.PrimaryPart then
				part.Parent = model
			end
		end
		filled:Destroy()
		finish(model, settings)
	end)
	return model
end

-- The only part of a simple model (Smoke, Flame): painted in one colour, its size may be changed freely.
function Models.piece(name: string, color: Color3, parent: Instance?): BasePart?
	local source = Assets.get(name)
	local part = source and source:FindFirstChildWhichIsA("PartOperation")
	if not part then
		Assets.want(name, Assets.NOW)
		return nil
	end
	local piece = part:Clone()
	piece.Name = name
	piece.UsePartColor = true
	piece.Color = color
	piece.CastShadow = false
	piece.Parent = parent
	return piece
end

-- For models made with `dynamic`.
function Models.move(model: Model, cframe: CFrame)
	local root = model.PrimaryPart
	if root then
		root.CFrame = cframe
	end
end

return Models
