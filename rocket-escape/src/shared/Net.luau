--!strict
-- Remotes: ReplicatedStorage.Remotes
--   Request (RemoteFunction)  client asks, server checks and answers { ok, data or error key }
--   Push    (RemoteEvent)     server -> client: "state" patches and named events
--   Assets  (RemoteEvent)     client -> server: names of models it needs now, see AssetService
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local folder: Instance
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	folder.Name = "Remotes"
	local REMOTES: { [string]: string } = { Request = "RemoteFunction", Push = "RemoteEvent", Assets = "RemoteEvent" }
	for name, class in REMOTES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new(class :: any)
			remote.Name = name
			remote.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

Net.Request = folder:WaitForChild("Request") :: RemoteFunction
Net.Push = folder:WaitForChild("Push") :: RemoteEvent
Net.Assets = folder:WaitForChild("Assets") :: RemoteEvent

return Net
