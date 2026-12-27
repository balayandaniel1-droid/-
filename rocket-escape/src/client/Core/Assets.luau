--!strict
-- Models and lists of the map come from the server when they are needed (server AssetService),
-- the most urgent first and only a few at a time, so that nothing else has to wait for them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelInfo = require(ReplicatedStorage.Shared.ModelInfo)
local Net = require(ReplicatedStorage.Shared.Net)

local Assets = {
	NOW = 1, -- on the screen
	NEAR = 2, -- around the player
	FAR = 3, -- the rest of the world
	LATER = 4, -- useful in a while
}
local AT_ONCE, KILOBYTES = 12, 500 -- on their way at the same time
local LIST = 20 -- kilobytes of a list of the map

type Order = { name: string, rank: number, number: number }
local queue: { Order } = {}
local ordered: { [string]: Order } = {}
local onWay: { [string]: number } = {}
local ready: { [string]: Instance } = {}
local waiting: { [string]: { (Instance) -> () } } = {}
local count, weight, number = 0, 0, 0
local asking = false
local started = false

function Assets.size(name: string): number
	local info = ModelInfo[name]
	return if info then info.kb else LIST
end

-- Sends the next names; all requests of one frame go together.
local function ask()
	if asking then
		return
	end
	asking = true
	task.defer(function()
		asking = false
		if not started or #queue == 0 then
			return
		end
		table.sort(queue, function(a: Order, b: Order): boolean
			return if a.rank == b.rank then a.number > b.number else a.rank > b.rank
		end)
		local names = {}
		while #queue > 0 and count < AT_ONCE and (weight < KILOBYTES or count == 0) do
			local order = table.remove(queue) :: Order
			local size = Assets.size(order.name)
			onWay[order.name] = size
			count += 1
			weight += size
			table.insert(names, order.name)
		end
		if #names > 0 then
			Net.Assets:FireServer(names)
		end
	end)
end

function Assets.get(name: string): Instance?
	return ready[name]
end

-- rank: Assets.NOW .. LATER; asking again with a better rank moves a model forward.
function Assets.want(name: string, rank: number, done: ((Instance) -> ())?)
	local item = ready[name]
	if item then
		if done then
			done(item)
		end
		return
	end
	if done then
		waiting[name] = waiting[name] or {}
		table.insert(waiting[name], done)
	end
	local order = ordered[name]
	if not order then
		number += 1
		order = { name = name, rank = rank, number = number }
		ordered[name] = order
		table.insert(queue, order)
	elseif rank < order.rank then
		order.rank = rank
	end
	ask()
end

-- What share of these things is here, counted in bytes.
function Assets.share(names: { string }): number
	local all, here = 0, 0
	for _, name in names do
		local size = Assets.size(name)
		all += size
		here += if ready[name] then size else 0
	end
	return if all > 0 then here / all else 1
end

local function arrived(item: Instance)
	local name = item.Name
	if ready[name] then
		return
	end
	-- The parts of a model may come a moment after the model.
	local parts = item:GetAttribute("Parts")
	local limit = os.clock() + 10
	while type(parts) == "number" and #item:GetChildren() < parts and os.clock() < limit do
		task.wait()
	end
	ready[name] = item
	if onWay[name] then
		count -= 1
		weight -= onWay[name]
		onWay[name] = nil
	end
	ask()
	local list = waiting[name]
	waiting[name] = nil
	for _, done in list or {} do
		task.spawn(done, item)
	end
end

function Assets.start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local box = gui:WaitForChild("Assets")
	box.ChildAdded:Connect(arrived)
	for _, item in box:GetChildren() do
		task.spawn(arrived, item)
	end
	started = true
	ask()
end

return Assets
