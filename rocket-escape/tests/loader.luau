-- Loads game modules outside Roblox: src/shared becomes a tree that understands `script.Parent.Config.X`.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local Loader = { meshes = false } -- meshes = true: read the geometry too
Loader.root = (process.env.RE_ROOT or process.cwd) :: string
if string.sub(Loader.root, -1) ~= "/" then
	Loader.root ..= "/"
end

local Node = {}

local function newNode(name, path, isDir, parent)
	return setmetatable({ _name = name, _path = path, _dir = isDir, _parent = parent, _children = {} }, Node)
end

function Node.__index(self, key)
	if key == "Name" then
		return rawget(self, "_name")
	elseif key == "Parent" then
		return rawget(self, "_parent")
	elseif key == "WaitForChild" or key == "FindFirstChild" then
		return function(_, name)
			return self._children[name]
		end
	elseif key == "GetChildren" then
		return function()
			local list = {}
			for _, child in self._children do
				table.insert(list, child)
			end
			return list
		end
	elseif key == "IsA" then
		return function(_, class)
			return class == (if self._dir then "Folder" else "ModuleScript")
		end
	end
	local child = self._children[key]
	if child == nil then
		error(`{self._name} has no child {key}`, 2)
	end
	return child
end

-- Same naming rules as Rojo.
function Loader.tree(path: string, name: string, parent: any?): any
	local root = newNode(name, path, true, parent)
	for _, entry in fs.readDir(Loader.root .. path) do
		local full = path .. "/" .. entry
		if fs.isDir(Loader.root .. full) then
			root._children[entry] = Loader.tree(full, entry, root)
		elseif string.match(entry, "%.luau$") then
			local base = string.gsub(string.gsub(string.gsub(entry, "%.luau$", ""), "%.server$", ""), "%.client$", "")
			local node = newNode(base, full, false, root)
			-- Read now: Lune's file functions yield, which must not happen inside the simulated game.
			if Loader.meshes or not string.find(full, "MeshData") then
				rawset(node, "_source", fs.readFile(Loader.root .. full))
			end
			root._children[base] = node
		end
	end
	return root
end

function Loader.context(globals: { [string]: any }?)
	local cache = {}
	local env = {
		Vector3 = roblox.Vector3,
		Vector2 = roblox.Vector2,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		UDim2 = roblox.UDim2,
		UDim = roblox.UDim,
		Enum = roblox.Enum,
		NumberRange = roblox.NumberRange,
		NumberSequence = roblox.NumberSequence,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		ColorSequence = roblox.ColorSequence,
		ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		Rect = roblox.Rect,
		Font = roblox.Font,
		PhysicalProperties = roblox.PhysicalProperties,
	}
	-- Deterministic stand-in for Roblox's Random (same interface, different generator).
	env.Random = {
		new = function(seed)
			local state = (math.floor(seed or os.clock() * 1e6) * 48271 + 11) % 2147483647
			local rng = {}
			function rng:NextNumber(lo, hi)
				state = state * 48271 % 2147483647
				local value = state / 2147483647
				return if lo then lo + (hi - lo) * value else value
			end
			function rng:NextInteger(lo, hi)
				return math.min(hi, lo + math.floor(self:NextNumber() * (hi - lo + 1)))
			end
			return rng
		end,
	}
	for key, value in globals or {} do
		env[key] = value
	end
	local context = { env = env }
	function context.require(node)
		assert(type(node) == "table" and node._path, "require: not a module")
		if cache[node] then
			return cache[node][1]
		end
		local source = rawget(node, "_source") or fs.readFile(Loader.root .. node._path)
		-- Copied, not inherited: Luau resolves globals like Color3.new when the chunk is loaded.
		local moduleEnv = table.clone(env)
		moduleEnv.script, moduleEnv.require = node, context.require
		local bytecode = luau.compile(source, { optimizationLevel = 1, debugLevel = 1 })
		local fn = luau.load(bytecode, { debugName = node._path, environment = moduleEnv, injectGlobals = true })
		local result = fn()
		cache[node] = { result }
		return result
	end
	return context
end

return Loader
