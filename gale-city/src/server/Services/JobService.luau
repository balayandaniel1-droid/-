--!strict
-- Taxi and courier trips, escapes from the patrol, coins for drifts and jumps. All payments are worked out here
-- from what the server itself has seen: places, times and the way of the car.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local City = require(Shared.City)
local GameConfig = require(Shared.Config.GameConfig)
local Stats = require(Shared.Stats)
local CarService = require(script.Parent.CarService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local Router = require(script.Parent.Router)
local StoryService = require(script.Parent.StoryService)

type Job = { kind: string, stage: string, from: City.Stop, to: City.Stop, distance: number, began: number, par: number }
type Chase = { began: number, way: number }

local JobService = {}
local jobs: { [Player]: Job } = {}
local chases: { [Player]: Chase } = {}
local rested: { [Player]: number } = {} -- when the next escape may be paid
local style: { [Player]: { coins: number, at: number } } = {}
local random = Random.new()
local ALARM = GameConfig.ALARM

local function tell(player: Player)
	local job = jobs[player]
	Router.push(
		player,
		"job",
		if job
			then {
				kind = job.kind,
				stage = job.stage,
				from = job.from.id,
				to = job.to.id,
				par = job.par,
				distance = job.distance,
			}
			else {}
	)
end

-- A random stop whose way from x, z has a good length.
local function choose(x: number, z: number, least: number, most: number, except: string?): (City.Stop, number)
	local good: { { stop: City.Stop, way: number } } = {}
	local far, farWay = City.stops[1], 0
	for _, stop in City.stops do
		if stop.id ~= except then
			local _, way = City.route(x, z, stop.x, stop.z)
			if way >= least and way <= most then
				table.insert(good, { stop = stop, way = way })
			end
			if way > farWay then
				far, farWay = stop, way
			end
		end
	end
	if #good == 0 then
		return far, farWay
	end
	local pick = good[random:NextInteger(1, #good)]
	return pick.stop, pick.way
end

local function take(player: Player, kind: string): (boolean, any?)
	local car, data = CarService.get(player), DataService.get(player)
	if (kind ~= "taxi" and kind ~= "courier") or not car or not data then
		return false, "badRequest"
	elseif jobs[player] then
		return false, "hasJob"
	elseif not car.driving then
		return false, "noCar"
	end
	local from = choose(car.place.x, car.place.z, 60, 330)
	-- the very first trips are short
	local most = if data.stats.rides < 2 then 460 else 1200
	local to, distance = choose(from.x, from.z, 260, most, from.id)
	jobs[player] = { kind = kind, stage = "fetch", from = from, to = to, distance = distance, began = os.clock(), par = Stats.par(distance) }
	tell(player)
	return true
end

local function finish(player: Player, job: Job, data: any)
	local seconds = os.clock() - job.began
	local rule = if job.kind == "taxi" then GameConfig.TAXI :: any else GameConfig.COURIER :: any
	local quick = seconds <= job.par
	local coins = (rule.base + rule.per100 * job.distance / 100) * Stats.pay(data)
	if job.kind == "taxi" then
		data.series = if seconds <= job.par * 1.8 then data.series + 1 else 0
		coins *= 1 + math.min(data.series, GameConfig.TAXI.seriesMax) * GameConfig.TAXI.series
		DataService.mark(player, "series")
	end
	if quick then
		coins *= 1 + rule.quick
	end
	coins = math.floor(coins)
	jobs[player] = nil
	EconomyService.add(player, coins)
	EconomyService.bump(player, if job.kind == "taxi" then "rides" else "parcels")
	Router.push(player, "paid", { kind = job.kind, coins = coins, quick = quick, seconds = math.floor(seconds), series = data.series })
	tell(player)
	StoryService.progress(player, if job.kind == "taxi" then "ride" else "parcel")
end

local function check(player: Player, job: Job)
	local car, data = CarService.get(player), DataService.get(player)
	if not car or not data or not car.driving or math.abs(car.place.speed) > GameConfig.STOP_SPEED then
		return
	end
	local goal = if job.stage == "fetch" then job.from else job.to
	if (car.place.x - goal.x) ^ 2 + (car.place.z - goal.z) ^ 2 > GameConfig.STOP_RADIUS ^ 2 then
		return
	end
	if job.stage == "fetch" then
		job.stage, job.began = "carry", os.clock()
		tell(player)
	else
		finish(player, job, data)
	end
end

local function escaped(player: Player): (boolean, any?)
	local chase, car = chases[player], CarService.get(player)
	chases[player] = nil
	local now = os.clock()
	if not chase or not car then
		return false, "badRequest"
	end
	local seconds = now - chase.began
	-- who only stood somewhere has not escaped
	if seconds < ALARM.shortest or car.travelled - chase.way < 150 or now < (rested[player] or 0) then
		return true, 0
	end
	rested[player] = now + 15
	local coins = math.floor(ALARM.reward * math.clamp(seconds // 20 + 1, 1, 3) + ALARM.perSecond * math.min(seconds, ALARM.longest))
	EconomyService.add(player, coins)
	EconomyService.bump(player, "escapes")
	StoryService.progress(player, "escape")
	return true, coins
end

local function caught(player: Player): (boolean, any?)
	local data = DataService.get(player)
	if not chases[player] or not data then
		return false, "badRequest"
	end
	chases[player] = nil
	local fine = math.min(ALARM.fineMax, math.floor(data.coins * ALARM.fine))
	EconomyService.spend(player, fine)
	local job = jobs[player]
	if job then
		jobs[player] = nil
		tell(player)
	end
	return true, { fine = fine, job = job ~= nil }
end

-- Points of a drift or a jump. The number of coins in a minute has a limit, so false numbers are of no use.
local function show(player: Player, kind: string, points: number): (boolean, any?)
	local data, car = DataService.get(player), CarService.get(player)
	if not data or not car or not car.driving or (kind ~= "drift" and kind ~= "jump") or points < 1 then
		return false, "badRequest"
	end
	local now = os.clock()
	local entry = style[player] or { coins = GameConfig.STYLE_PER_MINUTE, at = now }
	style[player] = entry
	entry.coins = math.min(GameConfig.STYLE_PER_MINUTE, entry.coins + (now - entry.at) * GameConfig.STYLE_PER_MINUTE / 60)
	entry.at = now
	local coins = math.floor(math.min(points * GameConfig.DRIFT_COINS, entry.coins, 90))
	entry.coins -= coins
	EconomyService.add(player, coins)
	if kind == "jump" then
		EconomyService.bump(player, "jumps")
		StoryService.progress(player, "jump")
	else
		data.stats.best = math.max(data.stats.best, math.floor(math.min(points, 99999)))
		DataService.mark(player, "stats")
	end
	return true, coins
end

function JobService.start()
	Router.on("job", { "string" }, 0.4, take)
	Router.on("cancel", {}, 0.4, function(player)
		local data = DataService.get(player)
		if not jobs[player] or not data then
			return false, "busy"
		end
		jobs[player] = nil
		data.series = 0
		DataService.mark(player, "series")
		tell(player)
		return true
	end)
	Router.on("alarm", {}, 0.5, function(player)
		local car = CarService.get(player)
		if not car or not car.driving then
			return false, "busy"
		end
		chases[player] = chases[player] or { began = os.clock(), way = car.travelled }
		return true
	end)
	Router.on("escaped", {}, 1, escaped)
	Router.on("caught", {}, 1, caught)
	Router.on("style", { "string", "number" }, 0.5, show)
	Players.PlayerRemoving:Connect(function(player)
		jobs[player], chases[player], rested[player], style[player] = nil, nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			for player, job in table.clone(jobs) do
				check(player, job)
			end
		end
	end)
end

return JobService
