--!strict
-- Launches and flights. The client steers and says "touched item N at step K";
-- the server replays the same simulation, checks every touch and computes the reward itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local Worlds = require(Shared.Config.Worlds)
local Stats = require(Shared.Stats)
local FlightModel = require(Shared.FlightModel)
local FlightCourse = require(Shared.FlightCourse)
local Net = require(Shared.Net)
local Router = require(script.Parent.Router)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local WorldService = require(script.Parent.WorldService)
local BaseService = require(script.Parent.BaseService)
local EventService = require(script.Parent.EventService)

type Flight = {
	state: FlightModel.State?,
	stats: any,
	seed: number,
	options: any,
	cache: any,
	taken: { [number]: boolean },
	x: number,
	y: number,
	hitStep: number,
	liftoff: number, -- server time of lift-off
	begin: number, -- server time when the simulation starts
	quality: number,
	timed: boolean,
	world: string,
	multiplier: number,
	pad: BasePart,
	finished: boolean,
}

local LaunchService = {}
local flights: { [Player]: Flight } = {}
local lastLaunch: { [Player]: number } = {}
local DT = FlightModel.DT

-- The camera shows the lift-off for this long, then the flight itself starts.
local CINEMATIC = 2.8
local MAX_LAG_STEPS = 90
local GROUP_TIME = 12
-- Where people stand next to a pad: in front of the rocket, looking at it.
local STAND = CFrame.new(0, -1.8, -28) * CFrame.Angles(0, math.pi, 0)
local group: { endsAt: number, members: { Player } }? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function stepNow(flight: Flight): number
	return math.floor((now() - flight.begin) / DT)
end

-- A pad is a part named "Pad" (base, planet) or inside a "Pads" folder. Attribute World tells where it is.
local function findPad(player: Player, data: any): (BasePart?, string)
	local root = WorldService.root(player)
	if not root then
		return nil, "Earth"
	end
	local best: BasePart? = nil
	local bestDistance, world = GameConfig.PAD_DISTANCE, "Earth"
	local function consider(part: Instance?, id: string)
		if part and part:IsA("BasePart") then
			local distance = (part.Position - root.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance, world = part, distance, id
			end
		end
	end
	consider(BaseService.part(player, "Pad"), "Earth")
	for _, entry in Worlds.List do
		if data.worlds[entry.id] then
			local folder = WorldService.folder(entry.id)
			local pads = folder and folder:FindFirstChild("Pads")
			for _, pad in if pads then pads:GetChildren() else {} do
				consider(pad, entry.id)
			end
		end
	end
	return best, world
end

local function begin(player: Player, pad: BasePart, world: string, bonus: number): (boolean, any?)
	local data = DataService.get(player)
	local root = WorldService.root(player)
	if not data or not root then
		return false, "error"
	elseif flights[player] then
		return false, "flying"
	elseif lastLaunch[player] and os.clock() - lastLaunch[player] < GameConfig.LAUNCH_COOLDOWN then
		return false, "busy"
	end
	local stats = Stats.flight(data)
	local options = { hazard = Worlds.ById[world].hazard, tutorial = data.stats.launches == 0 }
	local liftoff = now() + GameConfig.COUNTDOWN
	local flight: Flight = {
		state = nil,
		stats = stats,
		seed = math.random(1, 2 ^ 30),
		options = options,
		cache = {},
		taken = {},
		x = 0,
		y = 0,
		hitStep = 0,
		liftoff = liftoff,
		begin = liftoff + CINEMATIC,
		quality = 0,
		timed = false,
		world = world,
		multiplier = Worlds.ById[world].coins * (1 + bonus),
		pad = pad,
		finished = false,
	}
	flights[player] = flight
	player:SetAttribute("Flying", true)
	root.Anchored = true
	Router.pushAll("launch", { user = player.UserId, rocket = data.rocket, pad = pad.CFrame, liftoff = liftoff })
	return true,
		{
			seed = flight.seed,
			options = options,
			stats = stats,
			rocket = data.rocket,
			pad = pad.CFrame,
			liftoff = liftoff,
			begin = flight.begin,
			world = world,
		}
end

local function restore(player: Player, flight: Flight)
	player:SetAttribute("Flying", nil)
	local root = WorldService.root(player)
	if root then
		root.Anchored = false
		WorldService.teleport(player, flight.pad.CFrame * STAND)
	end
end

local function finish(player: Player, flight: Flight, state: FlightModel.State)
	if flight.finished then
		return
	end
	flight.finished = true
	flights[player] = nil
	lastLaunch[player] = os.clock()
	local data = DataService.get(player)
	if not data then
		return
	end

	local reward = FlightModel.reward(state, flight.multiplier * EventService.coinMultiplier())
	local stats = data.stats
	local record = state.m > stats.bestDistance
	stats.launches += 1
	stats.totalDistance += state.m
	stats.bestDistance = math.max(stats.bestDistance, state.m)
	stats.coinsCollected += state.coins
	stats.rings += state.count.ring or 0
	stats.orbs += state.count.orb or 0
	stats.boosters += state.count.booster or 0
	stats.clouds += state.count.cloud or 0
	stats.perfects += if flight.quality == 1 then 1 else 0
	stats.flightCoins += (reward.coins - stats.flightCoins) * 0.35
	DataService.mark(player, "stats")
	EconomyService.give(player, reward :: any)
	EventService.submitRace(player, state.m / (flight.stats.speed * flight.stats.fuel))

	local leaderstats = player:FindFirstChild("leaderstats")
	local best = leaderstats and leaderstats:FindFirstChild("Best, m")
	if best and best:IsA("NumberValue") then
		best.Value = math.floor(stats.bestDistance)
	end
	restore(player, flight)
	Router.push(player, "result", {
		distance = state.m,
		time = state.step * DT,
		record = record,
		reward = reward,
		coins = state.coins,
		rings = state.count.ring or 0,
		quality = flight.quality,
	})
	Router.pushAll("landed", { user = player.UserId, distance = state.m, record = record })
end

local function simulation(flight: Flight): FlightModel.State
	local existing = flight.state
	if existing then
		return existing
	end
	local state = FlightModel.new(flight.stats, flight.quality)
	flight.state = state
	return state
end

-- The player pressed the button during the countdown; time is taken from the server clock.
local function onTiming(player: Player, flight: Flight)
	if flight.timed or flight.state then
		return
	end
	flight.timed = true
	local offset = math.abs(now() - math.min(player:GetNetworkPing(), 0.4) - flight.liftoff)
	flight.quality = if offset <= GameConfig.PERFECT_WINDOW then 1 elseif offset <= GameConfig.GOOD_WINDOW then 0.5 else 0
	Router.push(player, "timing", flight.quality)
end

local function onHit(flight: Flight, id: any, step: any)
	if not Router.valid(id, "number") or not Router.valid(step, "number") or id % 1 ~= 0 or step % 1 ~= 0 then
		return
	end
	local current = stepNow(flight)
	if step < flight.hitStep or step > current + 20 or step < current - MAX_LAG_STEPS or flight.taken[id] then
		return
	end
	local item = FlightCourse.find(flight.cache, flight.seed, id, flight.options)
	if not item then
		return
	end
	local state = simulation(flight)
	if step < state.step then
		return
	end
	FlightModel.runTo(state, step)
	if state.done or math.abs(item.s - state.s) > 18 then
		return
	end
	-- Could the rocket get from the previous item to this one in time?
	local reach = flight.stats.control * 1.3 * (step - flight.hitStep) * DT + (flight.stats.radius + item.r) * 2 + 4
	local dx, dy = item.x - flight.x, item.y - flight.y
	if math.sqrt(dx * dx + dy * dy) > reach then
		return
	end
	flight.taken[id] = true
	flight.x, flight.y, flight.hitStep = item.x, item.y, step
	FlightModel.apply(state, item.kind)
end

-- Runs the rest of the flight; nil while the real time has not come yet.
local function complete(flight: Flight, slack: number): FlightModel.State?
	local copy = table.clone(simulation(flight))
	copy.count = table.clone(copy.count)
	FlightModel.runTo(copy, math.huge)
	return if stepNow(flight) >= copy.step + slack then copy else nil
end

local function onFlight(player: Player, action: any, a: any, b: any)
	local flight = flights[player]
	if not flight or not Router.allow(player, 0.35) then
		return
	end
	if action == "timing" then
		onTiming(player, flight)
	elseif now() < flight.begin - 0.5 then
		return
	elseif action == "hit" then
		onHit(flight, a, b)
	elseif action == "land" and Router.valid(a, "number") then
		-- Early landing: the result is what has been flown so far.
		local state = simulation(flight)
		FlightModel.runTo(state, math.clamp(math.floor(a), state.step, math.max(state.step, stepNow(flight))))
		finish(player, flight, state)
	elseif action == "end" then
		local state = complete(flight, -40)
		if state then
			finish(player, flight, state)
		end
	end
end

local function launch(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not data then
		return false, "error"
	end
	local pad, world = findPad(player, data)
	if not pad then
		return false, "tooFar"
	end
	return begin(player, pad, world, 0)
end

-- HUD button "To the pad": own base on Earth, the planet's pad elsewhere.
local function goToPad(player: Player): (boolean, any?)
	local data = DataService.get(player)
	local world = tostring(player:GetAttribute("World") or "Earth")
	if not data or player:GetAttribute("Flying") then
		return false, "flying"
	end
	local pad: Instance? = if world == "Earth" then BaseService.part(player, "Pad") else nil
	if not pad then
		local folder = WorldService.folder(world)
		local pads = folder and folder:FindFirstChild("Pads")
		local list = if pads then pads:GetChildren() else {}
		pad = list[player.UserId % math.max(#list, 1) + 1]
	end
	if pad and pad:IsA("BasePart") then
		return WorldService.teleport(player, pad.CFrame * STAND), "error"
	end
	return false, "error"
end

-- Group launch from the spaceport: everybody near the console starts together.
local function joinGroup(player: Player): (boolean, any?)
	local port = WorldService.folder("Earth")
	local console = port and port:FindFirstChild("GroupConsole")
	local pads = port and port:FindFirstChild("Pads")
	if not console or not console:IsA("BasePart") or not pads then
		return false, "error"
	elseif flights[player] or not WorldService.near(player, console.Position, 60) then
		return false, "tooFar"
	end
	local current = group
	if current then
		if table.find(current.members, player) then
			return false, "busy"
		elseif #current.members >= #pads:GetChildren() then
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
			local list = pads:GetChildren()
			table.sort(list, function(x: any, y: any): boolean
				return x.Name < y.Name
			end)
			for i, member in ready do
				local pad = list[i]
				if pad and pad:IsA("BasePart") then
					WorldService.teleport(member, pad.CFrame * STAND)
					local ok, info = begin(member, pad, "Earth", bonus)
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
	Net.Flight.OnServerEvent:Connect(onFlight)
	Router.on("launch", {}, 0.5, launch)
	Router.on("goToPad", {}, 1, goToPad)
	Router.on("joinGroup", {}, 1, joinGroup)

	-- Left during a flight: pay for what has been flown and forget the flight.
	DataService.onLeave(function(player)
		local flight = flights[player]
		if flight then
			local state = simulation(flight)
			FlightModel.runTo(state, math.max(0, stepNow(flight)))
			finish(player, flight, state)
		end
		flights[player] = nil
		lastLaunch[player] = nil
	end)

	-- Died or reset during the countdown: the flight goes on, the character is anchored again when it lands.
	task.spawn(function()
		while true do
			task.wait(1)
			local progress = {}
			for player, flight in table.clone(flights) do
				-- The client may have lost the connection or closed the app: finish without it.
				if now() > flight.begin then
					local state = complete(flight, 90)
					if state then
						finish(player, flight, state)
					else
						local known = simulation(flight)
						local ahead = math.max(0, (stepNow(flight) - known.step) * DT)
						table.insert(progress, { user = player.UserId, m = known.m + known.v * ahead })
					end
				end
			end
			-- Pilots see each other's distance on the track.
			if #progress > 1 then
				for player in flights do
					Router.push(player, "pilots", progress)
				end
			end
		end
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
