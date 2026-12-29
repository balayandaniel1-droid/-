--!strict
-- Minimal event used between client modules.
local Signal = {}
Signal.__index = Signal

export type Signal = typeof(setmetatable({} :: { handlers: { (...any) -> () } }, Signal))

function Signal.new(): Signal
	return setmetatable({ handlers = {} }, Signal)
end

-- Returns a function that disconnects the handler.
function Signal.connect(self: Signal, handler: (...any) -> ()): () -> ()
	table.insert(self.handlers, handler)
	return function()
		local index = table.find(self.handlers, handler)
		if index then
			table.remove(self.handlers, index)
		end
	end
end

function Signal.fire(self: Signal, ...: any)
	for _, handler in table.clone(self.handlers) do
		task.spawn(handler, ...)
	end
end

return Signal
