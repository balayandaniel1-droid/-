--!strict
-- Single entry for client requests: checks argument types and limits the rate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)

type Handler = (player: Player, ...any) -> (boolean, any?)
type Route = { args: { string }, gap: number, handler: Handler }

local Router = {}
local routes: { [string]: Route } = {}
local lastCall: { [Player]: { [string]: number } } = {}
local budget: { [Player]: { tokens: number, at: number } } = {}

local BUDGET, REFILL = 30, 15 -- requests in a burst, requests per second

-- One budget for everything a player sends.
function Router.allow(player: Player, cost: number?): boolean
	local now = os.clock()
	local entry = budget[player]
	if not entry then
		entry = { tokens = BUDGET, at = now }
		budget[player] = entry
	end
	entry.tokens = math.min(BUDGET, entry.tokens + (now - entry.at) * REFILL)
	entry.at = now
	local price = cost or 1
	if entry.tokens < price then
		return false
	end
	entry.tokens -= price
	return true
end

function Router.valid(value: any, kind: string): boolean
	if type(value) ~= kind then
		return false
	end
	if kind == "number" then
		return value == value and math.abs(value) < 1e15
	elseif kind == "string" then
		return #value <= 64
	end
	return true
end

-- gap: minimum seconds between two calls of this action by one player.
function Router.on(action: string, args: { string }, gap: number, handler: Handler)
	assert(routes[action] == nil, "duplicate route " .. action)
	routes[action] = { args = args, gap = gap, handler = handler }
end

function Router.push(player: Player, name: string, data: any?)
	if player.Parent then
		Net.Push:FireClient(player, name, data)
	end
end

function Router.pushAll(name: string, data: any?)
	Net.Push:FireAllClients(name, data)
end

local function handle(player: Player, action: any, ...: any): (boolean, any?)
	local route = type(action) == "string" and routes[action]
	if not route or not Router.allow(player) then
		return false, "busy"
	end
	for i, kind in route.args do
		if not Router.valid((select(i, ...)), kind) then
			return false, "badRequest"
		end
	end
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end
	local now = os.clock()
	if calls[action] and now - calls[action] < route.gap then
		return false, "busy"
	end
	calls[action] = now
	local ran, ok, result = pcall(route.handler, player, ...)
	if not ran then
		warn(`[Router] {action}: {ok}`)
		return false, "error"
	end
	return ok, result
end

function Router.start()
	Net.Request.OnServerInvoke = handle
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
		budget[player] = nil
	end)
end

return Router
