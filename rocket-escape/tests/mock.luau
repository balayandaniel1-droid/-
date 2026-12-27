-- A small Roblox stand-in: instances, signals, services and a virtual clock.
-- It is not the engine: physics, rendering and replication details can only be checked in Studio.
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Loader = require("./loader")

local Mock = {}

---------------------------------------------------------------- virtual time
local clock = 1000
local EPOCH = 1_800_000_000
local queue = {}
local order = 0
Mock.errors = {}
Mock.seenErrors = {}

local function resume(thread, ...)
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		local text = tostring(err)
		if Mock.seenErrors[text] then
			return
		end
		Mock.seenErrors[text] = true
		table.insert(Mock.errors, text .. "\n" .. debug.traceback(thread))
	end
end

local function schedule(at, thread, ...)
	order += 1
	table.insert(queue, { at = at, order = order, thread = thread, args = { ... } })
end

local task = {}
function task.spawn(fn, ...)
	local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
	resume(thread, ...)
	return thread
end
function task.defer(fn, ...)
	local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
	schedule(clock, thread, ...)
	return thread
end
function task.delay(seconds, fn, ...)
	local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
	schedule(clock + (seconds or 0), thread, ...)
	return thread
end
function task.wait(seconds)
	local started = clock
	schedule(clock + math.max(seconds or 0, 1 / 60), coroutine.running())
	coroutine.yield()
	return clock - started
end
function task.cancel(thread)
	for i = #queue, 1, -1 do
		if queue[i].thread == thread then
			table.remove(queue, i)
		end
	end
	pcall(coroutine.close, thread)
end
Mock.task = task

function Mock.now()
	return clock
end

---------------------------------------------------------------- signals
local Signal = {}
Signal.__index = Signal
function Mock.signal()
	return setmetatable({ list = {}, waiting = {} }, Signal)
end
function Signal:Connect(fn)
	local connection = { Connected = true }
	local entry = { fn = fn }
	function connection.Disconnect()
		connection.Connected = false
		local i = table.find(self.list, entry)
		if i then
			table.remove(self.list, i)
		end
	end
	table.insert(self.list, entry)
	return connection
end
function Signal:Once(fn)
	local c
	c = self:Connect(function(...)
		c:Disconnect()
		fn(...)
	end)
	return c
end
function Signal:Wait()
	table.insert(self.waiting, coroutine.running())
	return coroutine.yield()
end
function Signal:Fire(...)
	for _, entry in table.clone(self.list) do
		task.spawn(entry.fn, ...)
	end
	local waiting = self.waiting
	self.waiting = {}
	for _, thread in waiting do
		resume(thread, ...)
	end
end

---------------------------------------------------------------- instances
local Inst = {}
local methods = {}
local EVENTS = {}
for name in
	string.gmatch(
		"PlayerAdded PlayerRemoving Heartbeat RenderStepped PreRender Stepped ChildAdded ChildRemoved DescendantAdded AncestryChanged Destroying Died CharacterAdded CharacterRemoving OnServerEvent OnClientEvent Triggered PromptTriggered Activated MouseEnter MouseLeave MouseButton1Down MouseButton1Up PromptShown PromptHidden InputBegan InputEnded InputChanged FocusLost Completed Touched Changed Ended Loaded LastInputTypeChanged StateChanged MessageOut",
		"%S+"
	)
do
	EVENTS[name] = true
end
local SUPER = {
	BasePart = { Part = true, SpawnLocation = true, MeshPart = true, WedgePart = true, PartOperation = true },
	GuiObject = {
		Frame = true,
		TextLabel = true,
		TextButton = true,
		ImageLabel = true,
		ImageButton = true,
		ScrollingFrame = true,
		ViewportFrame = true,
		CanvasGroup = true,
		TextBox = true,
	},
	GuiButton = { TextButton = true, ImageButton = true },
	Folder = {},
	Model = {},
}
local tags = {} -- [tag] = { [instance] = true }
local tagAdded, tagRemoved = {}, {}
local DEFAULTS = {}

-- Strict mode: instances behave like the real API (tests/api.json is cut from Roblox's API dump):
-- unknown, read-only or deprecated properties and wrong value types are errors.
local Api = serde.decode("json", fs.readFile(Loader.root .. "tests/api.json"))
Mock.strict = false
local NUMBER = { float = true, double = true, int = true, int64 = true }
local function problem(class, key, value)
	local info = Api[class]
	if not info then
		return "class " .. class .. " is not in tests/api.json"
	end
	local prop = info.props[key]
	if not prop then
		return key .. " is not a property of " .. class
	elseif prop[3] then
		return class .. "." .. key .. " is read-only"
	elseif prop[4] then
		return class .. "." .. key .. " is deprecated"
	elseif value == nil then
		return if prop[2] == "Class" then nil else class .. "." .. key .. " cannot be nil"
	end
	local kind, category = typeof(value), prop[2]
	local ok = true
	if category == "Primitive" then
		ok = if NUMBER[prop[1]] then kind == "number" and value == value else kind == (if prop[1] == "bool" then "boolean" else "string")
	elseif category == "Enum" then
		ok = kind == "EnumItem" and string.find(tostring(value), "Enum." .. prop[1] .. ".", 1, true) ~= nil
	elseif category == "Class" then
		ok = kind == "table"
	elseif category == "DataType" then
		ok = kind == prop[1] or prop[1] == "ContentId" and kind == "string" or prop[1] == "Content"
	end
	return if ok then nil else `{class}.{key} got {kind} {tostring(value)}, expected {prop[1]}`
end
local ZERO = {
	Visible = true,
	Enabled = true,
	BackgroundTransparency = 0,
	Rotation = 0,
	ZIndex = 1,
	LayoutOrder = 0,
	TextTransparency = 0,
	Transparency = 0,
	Volume = 0.5,
	PlaybackSpeed = 1,
	IsLoaded = true,
	Scale = 1,
	FieldOfView = 70,
	C0 = roblox.CFrame.new(),
	C1 = roblox.CFrame.new(),
	RichText = false,
	TextWrapped = false,
	ClipsDescendants = false,
	Text = "",
	TextSize = 14,
}

local function isDescendant(inst, root)
	local p = inst
	while p do
		if p == root then
			return true
		end
		p = rawget(p, "_props").Parent
	end
	return false
end

function Mock.new(class, name)
	local self = setmetatable({ _class = class, _props = { Name = name or class }, _children = {}, _attr = {}, _signals = {}, _changed = {}, _attrChanged = {} }, Inst)
	for key, value in DEFAULTS[class] or {} do
		self._props[key] = value
	end
	return self
end

local function setParent(self, parent)
	local props = rawget(self, "_props")
	local old = props.Parent
	if old == parent then
		return
	end
	if rawget(self, "_dead") and parent then
		error("The Parent property of " .. props.Name .. " is locked", 3)
	end
	if old then
		local list = rawget(old, "_children")
		table.remove(list, table.find(list, self))
	end
	props.Parent = parent
	if parent then
		assert(type(parent) == "table", "bad parent")
		if rawget(parent, "_children") and getmetatable(parent) == Inst then
			table.insert(rawget(parent, "_children"), self)
			parent.ChildAdded:Fire(self)
			local p = parent
			while p and getmetatable(p) == Inst do
				if rawget(p, "_signals").DescendantAdded then
					p.DescendantAdded:Fire(self)
				end
				p = rawget(p, "_props").Parent
			end
		end
	end
	if rawget(self, "_signals").AncestryChanged then
		self.AncestryChanged:Fire(self, parent)
	end
end

function Inst.__index(self, key)
	local method = methods[key]
	if method then
		return method
	end
	local props = rawget(self, "_props")
	if key == "ClassName" then
		return rawget(self, "_class")
	elseif props[key] ~= nil then
		return props[key]
	elseif key == "Position" and props.CFrame then
		return props.CFrame.Position
	elseif EVENTS[key] then
		local signals = rawget(self, "_signals")
		signals[key] = signals[key] or Mock.signal()
		return signals[key]
	elseif key == "Parent" or key == "OnServerInvoke" or key == "PrimaryPart" or key == "Character" or key == "RespawnLocation" then
		return nil
	end
	for _, child in rawget(self, "_children") do
		if rawget(child, "_props") and rawget(child, "_props").Name == key then
			return child
		end
	end
	local extra = rawget(self, "_extra")
	if extra and extra[key] ~= nil then
		return extra[key]
	end
	if Mock.strict and rawget(self, "_strict") then
		if key == "AbsoluteSize" or key == "AbsolutePosition" then
			local screen = Mock.screen
			if screen and rawget(self, "_class") == "ScreenGui" then
				-- The screen without the cutout of the phone.
				local safe = screen.safe
				return if key == "AbsoluteSize"
					then roblox.Vector2.new(screen.width - safe[1] - safe[3], screen.height - safe[2] - safe[4])
					else roblox.Vector2.new(safe[1], safe[2])
			end
			return if key == "AbsoluteSize" then roblox.Vector2.new(100, 50) else roblox.Vector2.new(-1000, -1000)
		elseif key == "WorldPosition" then
			return (props.Parent.CFrame * roblox.CFrame.new(props.Position or roblox.Vector3.zero)).Position
		elseif ZERO[key] ~= nil then
			return ZERO[key]
		end
		local class = rawget(self, "_class")
		local info = Api[class]
		if info and not info.props[key] then
			error(`{key} is not a valid member of {class} "{props.Name}"`, 2)
		elseif info and info.props[key][2] ~= "Class" then
			error(`the mock has no default for {class}.{key}`, 2)
		end
	end
	return nil
end

function Inst.__newindex(self, key, value)
	if key == "Parent" then
		return setParent(self, value)
	end
	local props = rawget(self, "_props")
	if key == "Position" and SUPER.BasePart[rawget(self, "_class")] then
		local old = props.CFrame
		key, value = "CFrame", if old then old - old.Position + value else roblox.CFrame.new(value)
	end
	if key == "Extra" then
		rawset(self, "_extra", value)
		return
	end
	if Mock.strict and rawget(self, "_strict") then
		local text = problem(rawget(self, "_class"), key, value)
		if text then
			error(text, 2)
		end
	end
	local old = props[key]
	props[key] = value
	if old ~= value then
		local changed = rawget(self, "_changed")[key]
		if changed then
			changed:Fire()
		end
	end
end

function Inst.__tostring(self)
	return rawget(self, "_props").Name
end

function methods.IsA(self, class)
	local own = rawget(self, "_class")
	return own == class or class == "Instance" or (SUPER[class] ~= nil and SUPER[class][own] == true)
end
function methods.GetChildren(self)
	return table.clone(rawget(self, "_children"))
end
function methods.GetDescendants(self)
	local list = {}
	local function walk(node)
		for _, child in rawget(node, "_children") do
			table.insert(list, child)
			walk(child)
		end
	end
	walk(self)
	return list
end
function methods.FindFirstChild(self, name, recursive)
	for _, child in rawget(self, "_children") do
		if child.Name == name then
			return child
		end
	end
	if recursive then
		for _, child in self:GetDescendants() do
			if child.Name == name then
				return child
			end
		end
	end
	local extra = rawget(self, "_extra")
	return extra and extra[name]
end
function methods.FindFirstChildOfClass(self, class)
	for _, child in rawget(self, "_children") do
		if child.ClassName == class then
			return child
		end
	end
	return nil
end
function methods.FindFirstChildWhichIsA(self, class)
	for _, child in rawget(self, "_children") do
		if child:IsA(class) then
			return child
		end
	end
	return nil
end
function methods.FindFirstAncestorWhichIsA(self, class)
	local p = self.Parent
	while p do
		if p:IsA(class) then
			return p
		end
		p = p.Parent
	end
	return nil
end
function methods.WaitForChild(self, name, timeout)
	local limit = clock + (timeout or 30)
	while true do
		local child = self:FindFirstChild(name)
		if child or clock > limit then
			if not child and not timeout then
				error("Infinite yield possible on " .. self.Name .. ":WaitForChild(" .. name .. ")", 2)
			end
			return child
		end
		task.wait(0.05)
	end
end
function methods.IsDescendantOf(self, other)
	return self ~= other and isDescendant(self, other)
end
function methods.GetAttribute(self, name)
	return rawget(self, "_attr")[name]
end
function methods.GetAttributes(self)
	return table.clone(rawget(self, "_attr"))
end
function methods.SetAttribute(self, name, value)
	local attr = rawget(self, "_attr")
	assert(type(value) ~= "table", "attribute cannot be a table")
	if attr[name] ~= value then
		attr[name] = value
		local changed = rawget(self, "_attrChanged")[name]
		if changed then
			changed:Fire()
		end
	end
end
function methods.GetAttributeChangedSignal(self, name)
	local map = rawget(self, "_attrChanged")
	map[name] = map[name] or Mock.signal()
	return map[name]
end
function methods.GetPropertyChangedSignal(self, name)
	local map = rawget(self, "_changed")
	map[name] = map[name] or Mock.signal()
	return map[name]
end
function methods.Destroy(self)
	if rawget(self, "_dead") then
		return
	end
	if rawget(self, "_signals").Destroying then
		self.Destroying:Fire()
	end
	setParent(self, nil)
	rawset(self, "_dead", true)
	for tag, set in tags do
		if set[self] then
			set[self] = nil
			if tagRemoved[tag] then
				tagRemoved[tag]:Fire(self)
			end
		end
	end
	for _, child in self:GetChildren() do
		child:Destroy()
	end
end
function methods.ClearAllChildren(self)
	for _, child in self:GetChildren() do
		child:Destroy()
	end
end
function methods.Clone(self)
	local copy = Mock.new(self.ClassName)
	rawset(copy, "_strict", Mock.strict)
	rawset(copy, "_scale", rawget(self, "_scale"))
	for key, value in rawget(self, "_props") do
		if key ~= "Parent" then
			rawget(copy, "_props")[key] = value
		end
	end
	for key, value in rawget(self, "_attr") do
		rawget(copy, "_attr")[key] = value
	end
	local primary = rawget(self, "_props").PrimaryPart
	for _, child in rawget(self, "_children") do
		local twin = child:Clone()
		twin.Parent = copy
		if child == primary then
			rawget(copy, "_props").PrimaryPart = twin
		end
	end
	return copy
end
function methods.GetPivot(self)
	if self:IsA("BasePart") then
		return self.CFrame
	end
	local root = self.PrimaryPart
	return if root then root.CFrame else rawget(self, "_props").WorldPivot or roblox.CFrame.new()
end
local function eachPart(self, fn)
	for _, item in self:GetDescendants() do
		if item:IsA("BasePart") then
			fn(item)
		end
	end
end
function methods.PivotTo(self, cframe)
	if self:IsA("BasePart") then
		self.CFrame = cframe
		return
	end
	local move = cframe * self:GetPivot():Inverse()
	eachPart(self, function(part)
		part.CFrame = move * part.CFrame
	end)
	rawget(self, "_props").WorldPivot = cframe
end
function methods.ScaleTo(self, scale)
	assert(scale > 0, "ScaleTo: bad scale")
	local pivot, k = self:GetPivot(), scale / (rawget(self, "_scale") or 1)
	eachPart(self, function(part)
		local own = pivot:ToObjectSpace(part.CFrame)
		part.Size *= k
		part.CFrame = pivot * (own - own.Position + own.Position * k)
	end)
	rawset(self, "_scale", scale)
end
function methods.GetScale(self)
	return rawget(self, "_scale") or 1
end
function methods.TakeDamage() end
function methods.Play(self)
	rawget(self, "_props").IsPlaying = true
	if self.ClassName == "Tween" then
		local play = rawget(self, "_play")
		if play then
			play()
		else
			self.Completed:Fire()
		end
	end
end
methods.Stop = function(self)
	rawget(self, "_props").IsPlaying = false
end
methods.Cancel = function() end
function methods.Emit(self, count)
	rawset(self, "_burst", (rawget(self, "_burst") or 0) + (count or 16)) -- drawn by tests/picture.luau
end
methods.CaptureFocus = function() end
methods.Clear = function() end

---------------------------------------------------------------- remotes: values are copied like over the network
local function copyValue(value, depth)
	depth = depth or 0
	assert(depth < 12, "remote payload is too deep")
	if type(value) == "table" and getmetatable(value) ~= Inst then
		local out = {}
		local hasString, hasNumber = false, false
		for k, v in value do
			hasString = hasString or type(k) == "string"
			hasNumber = hasNumber or type(k) == "number"
			assert(type(k) == "string" or type(k) == "number", "bad key in a remote payload")
			assert(type(v) ~= "function", "function in a remote payload")
			out[k] = copyValue(v, depth + 1)
		end
		assert(not (hasString and hasNumber), "mixed keys are lost in a remote payload")
		return out
	end
	return value
end
Mock.copyValue = copyValue
Mock.inbox = {} -- [player] = { { name, data } }

function methods.FireClient(self, player, ...)
	assert(getmetatable(player) == Inst and player.ClassName == "Player", "FireClient: player expected")
	local args = copyValue({ ... })
	table.insert(Mock.inbox[player] or {}, { args[1], args[2] })
	if Mock.localPlayer == player then
		self.OnClientEvent:Fire(table.unpack(args))
	end
end
function methods.FireAllClients(self, ...)
	for _, player in Mock.services.Players:GetPlayers() do
		self:FireClient(player, ...)
	end
end
function methods.FireServer(self, ...)
	self.OnServerEvent:Fire(Mock.localPlayer, table.unpack(copyValue({ ... })))
end
function methods.InvokeServer(self, ...)
	task.wait(0.05)
	local args = { ... }
	for i = 1, select("#", ...) do
		args[i] = copyValue(args[i])
	end
	local ok, result = self.OnServerInvoke(Mock.localPlayer, table.unpack(args, 1, select("#", ...)))
	return ok, copyValue(result)
end

---------------------------------------------------------------- services
local services = {}
Mock.services = services
local game = Mock.new("DataModel", "game")
function Mock.inGame(inst)
	rawget(inst, "_props").Parent = game
end
local function service(name, extra)
	local s = Mock.new(name, name)
	s.Extra = extra or {}
	services[name] = s
	Mock.inGame(s)
	return s
end
local function methodTable(name, list)
	-- service specific methods are plain functions stored in extra
	local s = service(name)
	s.Extra = list
	return s
end

local playersList = {}
methodTable("Players", {
	GetPlayers = function()
		return table.clone(playersList)
	end,
	GetPlayerByUserId = function(_, id)
		for _, p in playersList do
			if p.UserId == id then
				return p
			end
		end
		return nil
	end,
	GetNameFromUserIdAsync = function(_, id)
		return "User" .. id
	end,
})
Mock.studio = false
methodTable("RunService", {
	IsServer = function()
		return Mock.side ~= "client"
	end,
	IsClient = function()
		return Mock.side == "client"
	end,
	IsStudio = function()
		return Mock.studio
	end,
	BindToRenderStep = function(_, name, _, fn)
		Mock.renderSteps[name] = fn
	end,
	UnbindFromRenderStep = function(_, name)
		Mock.renderSteps[name] = nil
	end,
})
Mock.renderSteps = {}
methodTable("HttpService", {
	JSONEncode = function(_, v)
		return if type(v) == "table" and next(v) == nil then "[]" else serde.encode("json", v)
	end,
	JSONDecode = function(_, v)
		return serde.decode("json", v)
	end,
	GenerateGUID = function()
		return "guid-" .. tostring(math.random(1e9))
	end,
})
local function tagSignal(map, tag)
	map[tag] = map[tag] or Mock.signal()
	return map[tag]
end
local function addTag(inst, tag)
	tags[tag] = tags[tag] or {}
	if not tags[tag][inst] then
		tags[tag][inst] = true
		if tagAdded[tag] then
			task.defer(function()
				tagAdded[tag]:Fire(inst)
			end)
		end
	end
end
methodTable("CollectionService", {
	AddTag = function(_, inst, tag)
		addTag(inst, tag)
	end,
	HasTag = function(_, inst, tag)
		return tags[tag] ~= nil and tags[tag][inst] == true
	end,
	GetTagged = function(_, tag)
		local list = {}
		for inst in tags[tag] or {} do
			table.insert(list, inst)
		end
		table.sort(list, function(a, b)
			return a.Name < b.Name
		end)
		return list
	end,
	GetInstanceAddedSignal = function(_, tag)
		return tagSignal(tagAdded, tag)
	end,
	GetInstanceRemovedSignal = function(_, tag)
		return tagSignal(tagRemoved, tag)
	end,
})
function methods.AddTag(self, tag)
	addTag(self, tag)
end
function methods.HasTag(self, tag)
	return tags[tag] ~= nil and tags[tag][self] == true
end

-- DataStore with failure injection
Mock.stores = {}
Mock.storeFailures = 0 -- how many next calls fail
Mock.storeCalls = 0
local function storeCall()
	task.wait(0.05)
	Mock.storeCalls += 1
	if Mock.storeFailures > 0 then
		Mock.storeFailures -= 1
		error("502: API Services rejected request with error. HTTP 500")
	end
end
local function getStore(_, name)
	if Mock.storeOff then
		error("You must publish this place to the web to access DataStore.")
	end
	Mock.stores[name] = Mock.stores[name] or {}
	local data = Mock.stores[name]
	return {
		GetAsync = function(_, key)
			storeCall()
			return data[key] and serde.decode("json", data[key])
		end,
		SetAsync = function(_, key, value)
			storeCall()
			data[key] = serde.encode("json", value)
		end,
		UpdateAsync = function(_, key, fn)
			storeCall()
			local value = fn(data[key] and serde.decode("json", data[key]))
			if value ~= nil then
				copyValue(value)
				data[key] = serde.encode("json", value)
				return serde.decode("json", data[key])
			end
			return nil
		end,
		GetSortedAsync = function()
			storeCall()
			local list = {}
			for key, value in data do
				table.insert(list, { key = key, value = serde.decode("json", value) })
			end
			table.sort(list, function(a, b)
				return a.value > b.value
			end)
			return {
				GetCurrentPage = function()
					return list
				end,
			}
		end,
	}
end
methodTable("DataStoreService", { GetDataStore = getStore, GetOrderedDataStore = getStore })

local workspace = methodTable("Workspace", {
	GetServerTimeNow = function()
		return (if Mock.realTime then EPOCH else 0) + clock
	end,
	Raycast = function()
		return nil
	end,
	BulkMoveTo = function(_, parts, cframes)
		assert(#parts == #cframes, "BulkMoveTo: lists of different length")
		for i, part in parts do
			part.CFrame = cframes[i]
		end
	end,
})
workspace.Gravity = 196.2
local camera = Mock.new("Camera", "CurrentCamera")
camera.CFrame = roblox.CFrame.new()
camera.FieldOfView = 70
camera.ViewportSize = roblox.Vector2.new(1280, 720)
camera.Parent = workspace
local terrain = Mock.new("Terrain", "Terrain")
terrain.Parent = workspace
workspace.Terrain = terrain
workspace.CurrentCamera = camera
service("ReplicatedStorage")
service("ServerScriptService")
service("ServerStorage")
service("Lighting")
service("SoundService")
service("StarterGui").Extra = { SetCoreGuiEnabled = function() end, SetCore = function() end }
service("Debris").Extra = {
	AddItem = function(_, item, seconds)
		if Mock.realTime then
			Mock.task.delay(seconds or 10, function()
				item:Destroy()
			end)
		end
	end,
}
service("ProximityPromptService")
Mock.missing = {} -- [asset id] = true: it does not load
service("ContentProvider").Extra = {
	PreloadAsync = function(_, list, report)
		for _, item in list do
			if report and type(item) == "table" and item:IsA("Sound") then
				report(item.SoundId, if Mock.missing[item.SoundId] then roblox.Enum.AssetFetchStatus.Failure else roblox.Enum.AssetFetchStatus.Success)
			end
		end
	end,
}
service("LogService")
service("Stats").Extra = {
	GetTotalMemoryUsageMb = function()
		return 512
	end,
}
service("TextService").Extra = {}
service("LocalizationService").RobloxLocaleId = "ru-ru"
service("GuiService").Extra = {
	GetGuiInset = function()
		return roblox.Vector2.new(0, 58), roblox.Vector2.new()
	end,
	IsTenFootInterface = function()
		return false
	end,
}
service("UserInputService").Extra = {
	TouchEnabled = false,
	KeyboardEnabled = true,
	IsKeyDown = function()
		return false
	end,
	GetFocusedTextBox = function() end,
	GetGamepadState = function()
		return {}
	end,
}
service("ContextActionService").Extra = { BindAction = function() end, UnbindAction = function() end, BindActionAtPriority = function() end }
-- Tweens jump to their goal, with Mock.realTime they run like in the game (tests/film.luau).
local tweens = {}
local CURVES = {
	Linear = function(k)
		return k
	end,
	Sine = function(k)
		return 1 - math.cos(k * math.pi / 2)
	end,
	Quad = function(k)
		return k * k
	end,
	Quint = function(k)
		return k ^ 5
	end,
	Back = function(k)
		return k * k * (2.70158 * k - 1.70158)
	end,
}
local function ease(k, style, direction)
	local curve = CURVES[style and style.Name or "Quad"] or CURVES.Quad
	local name = direction and direction.Name or "Out"
	if name == "In" then
		return curve(k)
	elseif name == "Out" then
		return 1 - curve(1 - k)
	end
	return if k < 0.5 then curve(k * 2) / 2 else 1 - curve(2 - k * 2) / 2
end
function Mock.stepTweens()
	for i = #tweens, 1, -1 do
		local t = tweens[i]
		local k = if t.time <= 0 then 1 else math.clamp((clock - t.start) / t.time, 0, 1)
		if k > 0 or t.time <= 0 then
			for key, goal in t.goal do
				-- a newer tween of the same property wins
				if t.from[key] == nil then
					local known, value = pcall(function()
						return t.inst[key]
					end)
					t.from[key] = if known then value else goal
				end
				local from, e = t.from[key], ease(k, t.style, t.direction)
				t.inst[key] = if k >= 1 or from == nil then goal elseif type(from) == "number" then from + (goal - from) * e else from:Lerp(goal, e)
			end
		end
		if k >= 1 then
			table.remove(tweens, i)
			t.tween.Completed:Fire()
		end
	end
end
service("TweenService").Extra = {
	Create = function(_, inst, info, goal)
		local tween = Mock.new("Tween")
		if Mock.realTime then
			rawset(tween, "_play", function()
				for i = #tweens, 1, -1 do
					for key in goal do
						if tweens[i].inst == inst then
							tweens[i].goal[key] = nil
						end
					end
				end
				table.insert(
					tweens,
					1,
					{ tween = tween, inst = inst, goal = table.clone(goal), from = {}, start = clock + (info[6] or 0), time = info[1] or 1, style = info[2], direction = info[3] }
				)
			end)
			return tween
		end
		for key, value in goal do
			inst[key] = value
		end
		return tween
	end,
	GetValue = function(_, a)
		return a
	end,
}
service("EncodingService").Extra = {
	Base64Decode = function(_, source)
		local text = buffer.tostring(source)
		local code = {}
		for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, -1) } do
			code[c] = i - 1
		end
		local size = #text // 4 * 3 - (if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0)
		local out = buffer.create(#text // 4 * 3)
		for i = 1, #text, 4 do
			local a, b, c, d = string.byte(text, i, i + 3)
			local n = code[a] * 262144 + code[b] * 4096 + (code[c] or 0) * 64 + (code[d] or 0)
			local at = (i - 1) // 4 * 3
			buffer.writeu8(out, at, n // 65536)
			buffer.writeu8(out, at + 1, n // 256 % 256)
			buffer.writeu8(out, at + 2, n % 256)
		end
		local exact = buffer.create(size)
		buffer.copy(exact, 0, out, 0, size)
		return exact
	end,
}
service("InsertService")
service("MarketplaceService")
service("StarterPlayer")

local closing = {}
function Mock.onClose()
	for _, fn in closing do
		task.spawn(fn)
	end
end
game.JobId = "job-1"
game.PlaceId = 1
game.Extra = {
	GetService = function(_, name)
		assert(services[name], "no service " .. name)
		return services[name]
	end,
	BindToClose = function(_, fn)
		table.insert(closing, fn)
	end,
	IsLoaded = function()
		return true
	end,
}
Mock.game = game

---------------------------------------------------------------- globals for the loaded scripts
Mock.warnings = {}
Mock.quiet = true
Mock.globals = {
	game = game,
	workspace = workspace,
	task = task,
	Instance = {
		new = function(class, parent)
			local inst = Mock.new(class)
			rawset(inst, "_strict", Mock.strict)
			if parent then
				inst.Parent = parent
			end
			return inst
		end,
	},
	os = {
		clock = function()
			return clock
		end,
		time = function()
			return math.floor(EPOCH + clock)
		end,
		date = os.date,
	},
	warn = function(...)
		local text = {}
		for _, v in { ... } do
			table.insert(text, tostring(v))
		end
		table.insert(Mock.warnings, table.concat(text, " "))
		if not Mock.quiet then
			print("WARN", ...)
		end
	end,
	print = function(...)
		if not Mock.quiet then
			print(...)
		end
	end,
	Content = {
		fromObject = function(mesh)
			return { mesh = mesh }
		end,
	},
	TweenInfo = {
		new = function(...)
			return { ... }
		end,
	},
	RaycastParams = {
		new = function()
			return {}
		end,
	},
	typeof = function(v)
		if type(v) == "table" and getmetatable(v) == Inst then
			return "Instance"
		end
		return typeof(v)
	end,
}

-- rbxm -> mock instances
local PROPS = {
	"Name",
	"Shape",
	"Material",
	"Size",
	"CFrame",
	"Color",
	"Transparency",
	"Anchored",
	"CanCollide",
	"CastShadow",
	"ActionText",
	"ObjectText",
	"MaxActivationDistance",
}
function Mock.import(source)
	local inst = Mock.new(source.ClassName)
	for _, prop in PROPS do
		local ok, value = pcall(function()
			return source[prop]
		end)
		if ok and value ~= nil then
			inst[prop] = value
		end
	end
	for key, value in source:GetAttributes() do
		inst:SetAttribute(key, value)
	end
	for _, tag in source:GetTags() do
		addTag(inst, tag)
	end
	for _, child in source:GetChildren() do
		Mock.import(child).Parent = inst
	end
	if source.ClassName == "Model" and source.PrimaryPart then
		inst.PrimaryPart = inst:FindFirstChild(source.PrimaryPart.Name)
	end
	return inst
end

function Mock.loadMap()
	local map = roblox.deserializeModel(fs.readFile(Loader.root .. "assets/Map.rbxm"))[1]
	Mock.import(map).Parent = workspace
end

-- ServerStorage.Models and Places: the files of assets/models and assets/places
function Mock.loadModels()
	local folder = Mock.new("Folder", "Models")
	for _, file in fs.readDir(Loader.root .. "assets/models") do
		Mock.import(roblox.deserializeModel(fs.readFile(`{Loader.root}assets/models/{file}`))[1]).Parent = folder
	end
	folder.Parent = services.ServerStorage
	local places = Mock.new("Folder", "Places")
	for _, file in fs.readDir(Loader.root .. "assets/places") do
		local list = Mock.new("StringValue", (string.gsub(file, "%.txt$", "")))
		list.Value = fs.readFile(`{Loader.root}assets/places/{file}`)
		list.Parent = places
	end
	places.Parent = services.ServerStorage
end

function Mock.boot()
	Mock.shared = Loader.tree("src/shared", "Shared")
	services.ReplicatedStorage.Extra = { Shared = Mock.shared }
end

function Mock.addPlayer(userId, name)
	local player = Mock.new("Player", name)
	player.UserId = userId
	player.DisplayName = name
	Mock.new("PlayerGui").Parent = player
	player.Extra = {
		GetNetworkPing = function()
			return 0.05
		end,
		RequestStreamAroundAsync = function() end,
		Kick = function(self, message)
			Mock.kicked = message
			Mock.removePlayer(self)
		end,
		LoadCharacterAsync = function(self)
			if self.Character then
				self.Character:Destroy()
			end
			local character = Mock.new("Model", name)
			local humanoid = Mock.new("Humanoid")
			humanoid.Health = 100
			humanoid.Parent = character
			local root = Mock.new("Part", "HumanoidRootPart")
			local spot = self.RespawnLocation
			root.CFrame = if spot then spot.CFrame + roblox.Vector3.new(0, 4, 0) else roblox.CFrame.new()
			root.Parent = character
			character.PrimaryPart = root
			character.Parent = workspace
			self.Character = character
			self.CharacterAdded:Fire(character)
		end,
	}
	Mock.inbox[player] = {}
	table.insert(playersList, player)
	player.Parent = services.Players
	services.Players.PlayerAdded:Fire(player)
	return player
end

function Mock.removePlayer(player)
	table.remove(playersList, table.find(playersList, player))
	services.Players.PlayerRemoving:Fire(player)
	player.Parent = nil
end

-- Runs everything scheduled within the next `seconds` of virtual time.
function Mock.run(seconds, frame)
	local finish = clock + seconds
	local step = frame or 1 / 30
	local nextFrame = clock + step
	while true do
		local best, bestIndex = nil, nil
		for i, entry in queue do
			if not best or entry.at < best.at or (entry.at == best.at and entry.order < best.order) then
				best, bestIndex = entry, i
			end
		end
		local at = math.min(best and best.at or math.huge, nextFrame)
		if at > finish then
			clock = finish
			return
		end
		clock = math.max(clock, at)
		if best and best.at <= nextFrame then
			table.remove(queue, bestIndex)
			resume(best.thread, table.unpack(best.args))
		else
			nextFrame += step
			Mock.stepTweens()
			services.RunService.Heartbeat:Fire(step)
			if Mock.side == "client" then
				services.RunService.PreRender:Fire(step)
				services.RunService.RenderStepped:Fire(step)
				for _, fn in table.clone(Mock.renderSteps) do
					task.spawn(fn, step)
				end
			end
		end
	end
end

-- Client request as the Router sees it.
function Mock.request(player, ...)
	local remote = services.ReplicatedStorage.Remotes.Request
	local result
	local args = copyValue({ ... })
	task.spawn(function()
		result = { remote.OnServerInvoke(player, table.unpack(args)) }
	end)
	local limit = 0
	while not result and limit < 200 do
		Mock.run(0.05)
		limit += 1
	end
	assert(result, "no answer from the server")
	return result[1], result[2]
end

function Mock.received(player, name)
	local last = nil
	for _, message in Mock.inbox[player] do
		if message[1] == name then
			last = message[2]
		end
	end
	return last
end

function Mock.clearInbox(player)
	table.clear(Mock.inbox[player])
end

return Mock
