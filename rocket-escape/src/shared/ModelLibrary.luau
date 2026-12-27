--!strict
-- What is known about the models of ServerStorage.Models (drawn in Blender, see tools/models.py).
-- The invisible part Root marks the origin of a model: the ground point of props, the nozzle level of rockets.
local ModelInfo = require(script.Parent.ModelInfo)

local ModelLibrary = {}

function ModelLibrary.info(name: string): ModelInfo.Info?
	return ModelInfo[name]
end

-- The models do not collide themselves: simple invisible boxes do.
function ModelLibrary.addHitboxes(model: Model, name: string, cframe: CFrame, scale: number)
	local info = ModelInfo[name]
	for _, box in info and info.solid or {} do
		local part = Instance.new("Part")
		part.Name = "Hitbox"
		part.Size = Vector3.new(box[4], box[5], box[6]) * scale
		part.CFrame = cframe * CFrame.new(Vector3.new(box[1], box[2], box[3]) * scale)
		part.Transparency = 1
		part.Anchored = true
		part.CanTouch = false
		part.Parent = model
	end
end

return ModelLibrary
