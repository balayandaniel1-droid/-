--!strict
-- Read-only copy of the player's profile plus access to the server.
-- State.data changes only when the server says so.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
local Signal = require(script.Parent.Signal)

local State = {
	data = nil :: any,
	changed = Signal.new(), -- fired with { [field] = true }
	failed = Signal.new(), -- fired with an error key when a request was refused
}
local listeners: { [string]: { (any) -> () } } = {}

-- Named messages of the server, see Router.push.
function State.on(name: string, handler: (any) -> ())
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], handler)
end

local function replace(data: any)
	local fields = {}
	for name in data do
		fields[name] = true
	end
	State.data = data
	State.changed:fire(fields)
end

-- Asks the server. Yields. Returns ok and data (or an error key, already shown to the player).
function State.request(action: string, ...: any): (boolean, any)
	local args = table.pack(...)
	local sent, ok, result = pcall(function()
		return Net.Request:InvokeServer(action, table.unpack(args, 1, args.n))
	end)
	if not sent then
		warn(`[Client] {action}: {ok}`)
		State.failed:fire("error")
		return false, "error"
	end
	if not ok then
		State.failed:fire(if type(result) == "string" then result else "error")
	end
	return ok == true, result
end

function State.flight(action: string, a: any?, b: any?)
	Net.Flight:FireServer(action, a, b)
end

function State.start()
	Net.Push.OnClientEvent:Connect(function(name: string, data: any)
		if name == "profile" then
			replace(data)
		elseif name == "state" then
			local current = State.data
			if current then
				local fields = {}
				for field, value in data do
					current[field] = value
					fields[field] = true
				end
				State.changed:fire(fields)
			end
		end
		for _, handler in listeners[name] or {} do
			task.spawn(handler, data)
		end
	end)
	-- The first push may have come before this script was running.
	task.spawn(function()
		while not State.data do
			local sent, ok, data = pcall(function()
				return Net.Request:InvokeServer("profile")
			end)
			if sent and ok and type(data) == "table" and not State.data then
				replace(data)
			end
			task.wait(0.5)
		end
	end)
end

return State
