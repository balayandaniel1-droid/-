--!strict
-- What is known about the models of ReplicatedStorage.Models (drawn in Blender, see tools/models.py).
-- The invisible part Root marks the origin of a model.
local ModelInfo = require(script.Parent.ModelInfo)

local ModelLibrary = {}

function ModelLibrary.info(name: string): ModelInfo.Info?
	return ModelInfo[name]
end

return ModelLibrary
