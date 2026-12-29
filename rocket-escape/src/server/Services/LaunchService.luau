--!strict
-- Launches. A flight goes by itself: the server draws how high it will be and what it brings,
-- the client shows it (client/Flight) and has nothing to report.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local Eggs = require(Shared.Config.Eggs)
local Worlds = require(Shared.Config.Worlds)
local Stats = require(Shared.Stats)
local FlightModel = require(Shared.FlightModel)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local WorldService = require(script.Parent.WorldService)
local BaseService = require(script.Parent.BaseService)
local EventService = require(script.Parent.EventService)
local PetService = require(script.Parent.PetService)

type Flight = {
	plan: FlightModel.Plan,
	usual: number, -- height without luck, for the race
	pad: BasePart,
	liftoff: number, -- server time
}

local LaunchService = {}
local flights: { [Player]: Flight } = {}
local lastLaunch: { [Player]: number } = {}
local rng = Random.new()

local GROUP_TIME = 12
local PAD_REACH = 40
-- Where people stand next to a pad: in front of the rocket, looking at it.
local STAND = CFrame.new(0, -1.8, -28) * CFrame.Angles(0, math.pi, 0)
local group: { endsAt: number, members: { Player } }? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function portPads(): { BasePart }
	local port = WorldService.folder("Earth")
	local pads = port and port:FindFirstChild("Pads")
	local list = {}
	for _, pad in if pads then pads:GetChildren() else {} do
		if pad:IsA("BasePart") then
			table.insert(list, pad)
		end
	end
	table.sort(list, function(a: BasePart, b: BasePart): boolean
		return a.Name < b.Name
	end)
	return list
end

-- Everybody flies from the pad of the own base; without a base, or standing at a free pad of the spaceport, from there.
local function padOf(player: Player): BasePart?
	local own, pads = BaseService.part(player, "Pad"), portPads()
	for _, pad in pads do
		if WorldService.near(player, pad.Position, PAD_REACH) then
			local free = true
			for _, flight in flights do
				free = free and flight.pad ~= pad
			end
			if free then
				return pad
			end
		end
	end
	return own or pads[player.UserId % math.max(#pads, 1) + 1]
end

local function goTo(player: Player, pad: BasePart): boolean
	player:SetAttribute("World", "Earth")
	return WorldService.teleport(player, pad.CFrame * STAND)
end

-- The flight is over: eggs, records, new worlds.
local function finish(player: Player, flight: Flight)
	if flights[player] ~= flight then
		return
	end
	flights[player] = nil
	lastLaunch[player] = os.clock()
	player:SetAttribute("Flying", nil)
	local root = WorldService.root(player)
	if root then
		root.Anchored = false
	end
	local data = DataService.get(player)
	if not data then
		return
	end

	local plan, stats = flight.plan, data.stats
	local egg, before = Eggs.ById[plan.egg], Eggs.at(stats.bestDistance)
	local record, levels = plan.height > stats.bestDistance, math.max(0, egg.index - before.index)
	stats.launches += 1
	stats.totalDistance += plan.height
	local final = stats.bestDistance < Worlds.TOP and plan.height >= Worlds.TOP -- the First Star
	stats.bestDistance = math.max(stats.bestDistance, plan.height)
	stats.boosts += #plan.boosts
	DataService.mark(player, "stats")
	local worlds = WorldService.discover(player, plan.height)
	local guardians = PetService.welcome(player)
	local reward: { [string]: number } = {
		gems = levels * GameConfig.LEVEL_GEMS + Stats.flightGems(data),
		rp = table.find(Worlds.List, Worlds.ById[egg.world]) :: number,
	}
	if levels > 0 then
		reward.coins = EconomyService.earnings(player, levels * GameConfig.LEVEL_MINUTES * 60)
	end
	EconomyService.give(player, reward)
	PetService.addEggs(player, plan.egg, plan.eggs)
	EventService.submitRace(player, plan.height / flight.usual)

	local leaderstats = player:FindFirstChild("leaderstats")
	local best = leaderstats and leaderstats:FindFirstChild("Best, m")
	if best and best:IsA("NumberValue") then
		best.Value = math.floor(stats.bestDistance)
	end
	Router.push(player, "result", {
		height = plan.height,
		record = record,
		egg = plan.egg,
		eggs = plan.eggs,
		newLevel = levels > 0,
		worlds = worlds,
		guardians = guardians,
		final = final,
		reward = reward,
	})
	Router.pushAll("landed", { user = player.UserId, height = plan.height, record = record })
end

local function begin(player: Player, pad: BasePart, bonus: number): (boolean, any?)
	local data = DataService.get(player)
	if not data or not WorldService.root(player) then
		return false, "error"
	elseif flights[player] then
		return false, "flying"
	elseif lastLaunch[player] and os.clock() - lastLaunch[player] < GameConfig.LAUNCH_COOLDOWN then
		return false, "busy"
	end
	local usual = Stats.flight(data).height * (1 + bonus)
	local height, boosts = FlightModel.draw(usual, Stats.boostChance(data), rng, data.stats.launches == 0)
	local plan: FlightModel.Plan = {
		height = height,
		boosts = boosts,
		egg = Eggs.at(height).id,
		eggs = if rng:NextNumber() < Stats.twin(data) then 2 else 1,
		seed = rng:NextInteger(1, 2 ^ 30),
	}
	goTo(player, pad)
	local flight: Flight = { plan = plan, usual = usual, pad = pad, liftoff = now() + GameConfig.COUNTDOWN }
	flights[player] = flight
	player:SetAttribute("Flying", true)
	local root = WorldService.root(player)
	if root then
		root.Anchored = true
	end
	Router.pushAll("launch", { user = player.UserId, rocket = data.rocket, pad = pad.CFrame, liftoff = flight.liftoff })
	task.delay(GameConfig.COUNTDOWN + FlightModel.LIFTOFF + FlightModel.time(height), finish, player, flight)
	return true, { rocket = data.rocket, pad = pad.CFrame, liftoff = flight.liftoff, plan = plan }
end

local function launch(player: Player): (boolean, any?)
	local pad = padOf(player)
	if not pad then
		return false, "error"
	end
	return begin(player, pad, 0)
end

-- "Skip": the same egg without watching to the end.
local function skip(player: Player): (boolean, any?)
	local flight = flights[player]
	if not flight or now() < flight.liftoff then
		return false, "busy"
	end
	finish(player, flight)
	return true
end

-- HUD button "Home": in front of the own rocket.
local function goToPad(player: Player): (boolean, any?)
	local pad = BaseService.part(player, "Pad") or padOf(player)
	if player:GetAttribute("Flying") then
		return false, "flying"
	end
	return pad ~= nil and goTo(player, pad), "error"
end

-- Group launch from the spaceport: everybody near the console starts together and flies higher.
local function joinGroup(player: Player): (boolean, any?)
	local port = WorldService.folder("Earth")
	local console = port and port:FindFirstChild("GroupConsole")
	local pads = portPads()
	if not console or not console:IsA("BasePart") then
		return false, "error"
	elseif flights[player] or not WorldService.near(player, console.Position, 60) then
		return false, "tooFar"
	end
	local current = group
	if current then
		if table.find(current.members, player) then
			return false, "busy"
		elseif #current.members >= #pads then
			return false, "groupFull"
		end
		table.insert(current.members, player)
	else
		current = { endsAt = now() + GROUP_TIME, members = { player } }
		group = current
		task.delay(GROUP_TIME, function()
			group = nil
			Router.pushAll("group", false)
			local ready = {}
			for _, member in (current :: any).members do
				if member.Parent and WorldService.near(member, console.Position, 120) and not flights[member] then
					table.insert(ready, member)
				end
			end
			local bonus = if #ready >= 2 then GameConfig.GROUP_LAUNCH_BONUS else 0
			for i, member in ready do
				if pads[i] then
					local ok, info = begin(member, pads[i], bonus)
					if ok then
						Router.push(member, "groupStart", info)
					end
				end
			end
		end)
	end
	Router.pushAll("group", { count = #(current :: any).members, endsAt = (current :: any).endsAt })
	return true
end

function LaunchService.start()
	Router.on("launch", {}, 0.5, launch)
	Router.on("skip", {}, 0.5, skip)
	Router.on("goToPad", {}, 1, goToPad)
	Router.on("joinGroup", {}, 1, joinGroup)

	-- Left during a flight: the egg waits in the nest.
	DataService.onLeave(function(player)
		local flight = flights[player]
		if flight then
			finish(player, flight)
		end
		lastLaunch[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		if group then
			local index = table.find(group.members, player)
			if index then
				table.remove(group.members, index)
			end
		end
	end)
end

return LaunchService
