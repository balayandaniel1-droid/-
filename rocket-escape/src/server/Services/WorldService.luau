--!strict
-- Opening planets, travel, hidden relics and planet trials.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Worlds = require(ReplicatedStorage.Shared.Config.Worlds)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local WorldService = {
	homes = {} :: { [Player]: BasePart }, -- where players appear on their bases, see BaseService
}
local TRIAL_COOLDOWN = 60
local TRIAL_SPEED = GameConfig.WALK_SPEED * 1.5 -- nobody runs a trial faster than this
local trials: { [Player]: boolean } = {}
local trialAt: { [Player]: number } = {}

local map = Workspace:WaitForChild("Map")

-- Workspace.Map.Worlds.<id>; Earth lives in Workspace.Map.SharedSpaceport
function WorldService.folder(id: string): Instance?
	if id == "Earth" then
		return map:FindFirstChild("SharedSpaceport")
	end
	local worlds = map:FindFirstChild("Worlds")
	return worlds and worlds:FindFirstChild(id)
end

function WorldService.root(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	return nil
end

function WorldService.near(player: Player, position: Vector3, distance: number): boolean
	local root = WorldService.root(player)
	return root ~= nil and (root.Position - position).Magnitude <= distance
end

function WorldService.teleport(player: Player, cframe: CFrame): boolean
	local character = player.Character
	if not character or not WorldService.root(player) or player:GetAttribute("Flying") then
		return false
	end
	character:PivotTo(cframe + Vector3.new(0, 4, 0))
	Router.push(player, "placed", cframe.LookVector) -- the camera turns there
	return true
end

function WorldService.enter(player: Player, id: string): boolean
	local folder = WorldService.folder(id)
	local spawnPart = folder and folder:FindFirstChild("Arrival")
	if spawnPart and spawnPart:IsA("BasePart") and WorldService.teleport(player, spawnPart.CFrame) then
		player:SetAttribute("World", id)
		return true
	end
	return false
end

local function travel(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	if not data or not Worlds.ById[id] then
		return false, "badRequest"
	elseif not data.worlds[id] then
		return false, "worldLocked"
	elseif player:GetAttribute("Flying") then
		return false, "flying"
	end
	local home = WorldService.homes[player]
	if id == "Earth" and home then
		player:SetAttribute("World", id)
		return WorldService.teleport(player, home.CFrame), "error"
	end
	return WorldService.enter(player, id), "error"
end

local function openWorld(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local world = Worlds.ById[id]
	if not data or not world then
		return false, "badRequest"
	elseif data.worlds[id] then
		return false, "owned"
	elseif data.stats.bestDistance < world.distance then
		return false, "needDistance"
	elseif not EconomyService.spend(player, "coins", world.price) then
		return false, "noCoins"
	end
	data.worlds[id] = true
	DataService.mark(player, "worlds")
	return true
end

-- The client touches a relic and asks; the server checks where the player really is.
local function takeRelic(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local worldId, index = string.match(id, "^(%a+)_(%d)$")
	local folder = worldId and data and data.worlds[worldId] and WorldService.folder(worldId)
	local relics = folder and folder:FindFirstChild("Relics")
	local part = relics and index and relics:FindFirstChild(index)
	if not data or not part or not part:IsA("BasePart") then
		return false, "badRequest"
	elseif data.relics[id] then
		return false, "owned"
	elseif not WorldService.near(player, part.Position, 22) then
		return false, "tooFar"
	end
	data.relics[id] = true
	DataService.mark(player, "relics")
	EconomyService.give(player, { rp = Worlds.RELIC_RP, gems = Worlds.RELIC_GEMS })
	return true, { rp = Worlds.RELIC_RP, gems = Worlds.RELIC_GEMS }
end

local function startTrial(player: Player, id: string): (boolean, any?)
	local data = DataService.get(player)
	local world = Worlds.ById[id]
	local folder = data and world and data.worlds[id] and WorldService.folder(id)
	local trial = folder and folder:FindFirstChild("Trial")
	if not data or not trial or not world.trial then
		return false, "badRequest"
	elseif trials[player] or player:GetAttribute("Flying") then
		return false, "busy"
	elseif trialAt[player] and os.clock() - trialAt[player] < TRIAL_COOLDOWN then
		return false, "cooldown"
	end
	local first = trial:FindFirstChild("0")
	if not first or not first:IsA("BasePart") or not WorldService.near(player, first.Position, 26) then
		return false, "tooFar"
	end
	local settings = world.trial
	local total = #trial:GetChildren() - 1
	trials[player] = true
	task.spawn(function()
		local started = os.clock()
		local deadline = started + settings.time
		local nextIndex = 1
		local last, length = first.Position, 0
		-- Checkpoints are counted from the position known to the server, the client reports nothing.
		while player.Parent and os.clock() < deadline and nextIndex <= total and WorldService.root(player) do
			local point = trial:FindFirstChild(tostring(nextIndex))
			if point and point:IsA("BasePart") and WorldService.near(player, point.Position, 13) then
				local run = length + (point.Position - last).Magnitude
				if os.clock() - started >= run / TRIAL_SPEED then
					last, length = point.Position, run
					nextIndex += 1
					Router.push(player, "trialPoint", nextIndex)
				end
			end
			task.wait(0.1)
		end
		trials[player] = nil
		if not player.Parent then
			return
		end
		trialAt[player] = os.clock()
		local reward
		if nextIndex > total then
			reward = { coins = EconomyService.flightShare(player, 1.5) }
			if not data.trials[id] then
				data.trials[id] = true
				DataService.mark(player, "trials")
				reward.gems = settings.gems
				reward.rp = settings.rp
			end
			EconomyService.give(player, reward)
		end
		Router.push(player, "trialEnd", reward or false)
	end)
	return true, { time = settings.time, total = total }
end

function WorldService.start()
	DataService.onReady(function(player)
		player:SetAttribute("World", "Earth")
	end)
	Router.on("travel", { "string" }, 1, travel)
	Router.on("openWorld", { "string" }, 0.3, openWorld)
	Router.on("relic", { "string" }, 0.3, takeRelic)
	Router.on("trial", { "string" }, 1, startTrial)
	Players.PlayerRemoving:Connect(function(player)
		trials[player] = nil
		trialAt[player] = nil
	end)
end

return WorldService
