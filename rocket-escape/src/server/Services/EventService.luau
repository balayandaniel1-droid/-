--!strict
-- Server events. State for everybody: Workspace attributes EventId and EventEnds (server time).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Events = require(ReplicatedStorage.Shared.Config.Events)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local WorldService = require(script.Parent.WorldService)

local EventService = {}
local current: string? = nil
local race: { [Player]: number } = {}
local pickups: { [string]: { part: BasePart, kind: string, taken: { [Player]: boolean } } } = {}
local nextPickup = 0
local rng = Random.new()

local objects = Instance.new("Folder")
objects.Name = "EventObjects"

function EventService.coinMultiplier(): number
	return if current == "DoubleCoins" then 2 else 1
end

function EventService.current(): string?
	return current
end

-- score: distance compared with what this rocket normally flies, so beginners can win too.
function EventService.submitRace(player: Player, score: number)
	if current == "SpaceRace" and score > (race[player] or 0) then
		race[player] = score
		local board = {}
		for racer, value in race do
			table.insert(board, { name = racer.DisplayName, score = math.floor(value * 100) })
		end
		table.sort(board, function(a: any, b: any): boolean
			return a.score > b.score
		end)
		Router.pushAll("race", board)
	end
end

local function addPickup(kind: string, model: string, position: Vector3)
	nextPickup += 1
	local id = tostring(nextPickup)
	local part = Instance.new("Part")
	part.Name = id
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(position)
	part:SetAttribute("Model", model)
	part:SetAttribute("Scale", 1)
	part:SetAttribute("Pickup", kind)
	CollectionService:AddTag(part, "Visual")
	CollectionService:AddTag(part, "Pickup")
	part.Parent = objects
	pickups[id] = { part = part, kind = kind, taken = {} }
end

local function clearPickups()
	for _, pickup in pickups do
		pickup.part:Destroy()
	end
	table.clear(pickups)
end

local function take(player: Player, id: string): (boolean, any?)
	local pickup = pickups[id]
	if not pickup or pickup.taken[player] then
		return false, "gone"
	elseif not WorldService.near(player, pickup.part.Position, 20) then
		return false, "tooFar"
	end
	pickup.taken[player] = true
	local reward
	if pickup.kind == "meteor" then
		-- First come, first served.
		pickups[id] = nil
		pickup.part:Destroy()
		reward = { coins = EconomyService.flightShare(player, Events.METEOR_FLIGHT_SHARE), rp = Events.METEOR_RP }
		EconomyService.bump(player, "meteors")
	else
		reward = { coins = EconomyService.flightShare(player, Events.PORTAL_ORB_SHARE), rp = Events.PORTAL_ORB_RP }
	end
	EconomyService.give(player, reward)
	return true, reward
end

local run: { [string]: (number) -> () } = {}

function run.MeteorShower(duration: number)
	local port = WorldService.folder("Earth")
	local center = port and port:FindFirstChild("Arrival")
	if not center or not center:IsA("BasePart") then
		return
	end
	local finish = os.clock() + duration
	while os.clock() < finish - 5 do
		local angle, distance = rng:NextNumber(0, math.pi * 2), rng:NextNumber(30, 150)
		addPickup("meteor", "Meteor", center.Position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance))
		task.wait((duration - 5) / Events.METEORS)
	end
	task.wait(math.max(0, finish - os.clock()))
end

function run.DoubleCoins(duration: number)
	task.wait(duration)
end

function run.SpaceRace(duration: number)
	table.clear(race)
	Router.pushAll("race", {})
	task.wait(duration)
	local list = {}
	for player, score in race do
		if player.Parent and DataService.get(player) then
			table.insert(list, { player = player, score = score })
		end
	end
	table.sort(list, function(a: any, b: any): boolean
		return a.score > b.score
	end)
	local podium = {}
	for place, entry in list do
		local gems = Events.RACE_GEMS[place] or Events.RACE_JOIN_GEMS
		-- One participant alone gets the consolation prize only.
		if #list == 1 then
			gems = Events.RACE_JOIN_GEMS
		elseif place == 1 then
			EconomyService.bump(entry.player, "raceWins")
		end
		EconomyService.add(entry.player, "gems", gems)
		if place <= 3 then
			table.insert(podium, { name = entry.player.DisplayName, score = math.floor(entry.score * 100), gems = gems })
		end
	end
	Router.pushAll("raceEnd", podium)
	table.clear(race)
end

function run.GalaxyPortal(duration: number)
	local zone = WorldService.folder("Galaxy")
	local orbs = zone and zone:FindFirstChild("Orbs")
	for _, spot in if orbs then orbs:GetChildren() else {} do
		if spot:IsA("BasePart") then
			addPickup("orb", "FuelOrb", spot.Position)
		end
	end
	task.wait(duration)
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("World") == "Galaxy" then
			WorldService.enter(player, "Earth")
		end
	end
end

local function enterPortal(player: Player): (boolean, any?)
	local port = WorldService.folder("Earth")
	local portal = port and port:FindFirstChild("Portal")
	if current ~= "GalaxyPortal" then
		return false, "portalClosed"
	elseif not portal or not portal:IsA("BasePart") or not WorldService.near(player, portal.Position, 40) then
		return false, "tooFar"
	end
	return WorldService.enter(player, "Galaxy"), "error"
end

local function leavePortal(player: Player): (boolean, any?)
	return player:GetAttribute("World") == "Galaxy" and WorldService.enter(player, "Earth"), "error"
end

function EventService.start()
	objects.Parent = Workspace
	Router.on("pickup", { "string" }, 0, take)
	Router.on("enterPortal", {}, 1, enterPortal)
	Router.on("leavePortal", {}, 1, leavePortal)
	Players.PlayerRemoving:Connect(function(player)
		race[player] = nil
		for _, pickup in pickups do
			pickup.taken[player] = nil
		end
	end)
	task.spawn(function()
		task.wait(Events.FIRST_DELAY)
		local bag = {}
		while true do
			-- A shuffled bag: every event happens once before any repeats.
			if #bag == 0 then
				bag = table.clone(Events.List)
			end
			local event = table.remove(bag, rng:NextInteger(1, #bag)) :: any
			current = event.id
			Workspace:SetAttribute("EventEnds", Workspace:GetServerTimeNow() + event.time)
			Workspace:SetAttribute("EventId", event.id)
			local ok, err = pcall(run[event.id], event.time)
			if not ok then
				warn(`[Event] {event.id}: {err}`)
			end
			current = nil
			clearPickups()
			Workspace:SetAttribute("EventId", nil)
			Workspace:SetAttribute("EventEnds", nil)
			task.wait(Events.PAUSE)
		end
	end)
end

return EventService
