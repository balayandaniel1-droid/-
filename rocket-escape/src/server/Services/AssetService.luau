--!strict
-- Models are big, so they are not in ReplicatedStorage: a client asks for those it needs (client/Core/Assets).
-- ServerStorage.Models holds the models, ServerStorage.Places the lists of what stands where on the map.
-- Copies go to Player.PlayerGui.Assets: only this player receives them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Net = require(ReplicatedStorage.Shared.Net)

local AssetService = {}
local MOST = 16 -- names in one message
local boxes: { [Player]: ScreenGui } = {}

local function source(name: string): Instance?
	for _, folder in { "Models", "Places" } do
		local home = ServerStorage:FindFirstChild(folder)
		local item = home and home:FindFirstChild(name)
		if item then
			return item
		end
	end
	return nil
end

local function add(player: Player)
	-- A ScreenGui that survives a new character; it draws nothing.
	local box = Instance.new("ScreenGui")
	box.Name = "Assets"
	box.ResetOnSpawn = false
	box.Enabled = false
	box.Parent = player:WaitForChild("PlayerGui")
	boxes[player] = box
end

function AssetService.start()
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		task.spawn(add, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		boxes[player] = nil
	end)
	Net.Assets.OnServerEvent:Connect(function(player: Player, names: any)
		local box = boxes[player]
		if not box or type(names) ~= "table" or #names > MOST then
			return
		end
		for _, name in names do
			-- Everything is sent once, so nobody can make the server copy without end.
			local item = if type(name) == "string" and not box:FindFirstChild(name) then source(name) else nil
			if item then
				local copy = item:Clone()
				copy:SetAttribute("Parts", #copy:GetChildren())
				copy.Parent = box
			end
		end
	end)
end

return AssetService
