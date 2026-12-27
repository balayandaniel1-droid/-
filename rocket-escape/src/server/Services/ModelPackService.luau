--!strict
-- Loads the creator's uploaded model packs into ReplicatedStorage.Assets (ids in Config/AssetIds).
-- With zero ids it does nothing: clients build the models from MeshData.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage.Shared.Config.AssetIds)

local ModelPackService = {}

function ModelPackService.start()
	for pack, id in AssetIds do
		if id ~= 0 then
			local folder = ReplicatedStorage:FindFirstChild("Assets") or Instance.new("Folder")
			folder.Name = "Assets"
			folder.Parent = ReplicatedStorage
			task.spawn(function()
				local ok, result = pcall(function()
					return AssetService:LoadAssetAsync(id)
				end)
				if ok and result then
					result.Name = pack
					result.Parent = folder
				else
					warn(`[Assets] {pack} ({id}): {result}`)
				end
			end)
		end
	end
end

return ModelPackService
