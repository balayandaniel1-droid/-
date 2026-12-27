--!strict
-- Profiles: load with a session lock, autosave, retries, safe shutdown, replication to the owner.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local GameConfig = require(Shared.Config.GameConfig)
local template = require(Shared.ProfileTemplate)
local Router = require(script.Parent.Router)

local STORE = "Profiles_v1"
local LOCK_TIMEOUT = GameConfig.AUTOSAVE_INTERVAL * 2 + 30
local LOAD_TRIES = if RunService:IsStudio() then 2 else 6 -- Studio may have no DataStore access at all
local SAVE_TRIES = 5

type Session = { data: any, lockId: string, dirty: { [string]: boolean }, saving: boolean, closed: boolean, temporary: boolean }

local DataService = {}
local sessions: { [Player]: Session } = {}
local readyHooks: { (Player, any) -> () } = {}
local leaveHooks: { (Player, any) -> () } = {}
local store: DataStore? = nil

local function key(player: Player): string
	return "u_" .. player.UserId
end

-- Adds fields that appeared after the save was made; wrong types fall back to defaults.
local function reconcile(data: any, defaults: any)
	for name, value in defaults do
		if type(data[name]) ~= type(value) then
			data[name] = value
		elseif type(value) == "table" then
			reconcile(data[name], value)
		end
	end
end

-- Saves of the first version, where rockets were steered and pets were worn: the levels of the upgrades move over.
-- Second version: pets stood on stands and saved coins there. Now they live in the yard and pay every second.
local function openYard(data: any)
	data.version = 3
	local yard, seen = {}, math.huge
	for i = 1, 12 do
		local stand = (data.stands or {})[tostring(i)]
		if stand then
			table.insert(yard, stand.pet)
			data.coins = (data.coins or 0) + math.floor(stand.saved or 0)
			seen = math.min(seen, stand.since or math.huge)
		end
	end
	data.yard, data.stands = yard, nil
	data.seen = if seen < math.huge then seen else 0
end

local function migrate(data: any)
	if data.version == 2 then
		openYard(data)
	end
	if data.version ~= 1 then
		return
	end
	local old = data.upgrades or {}
	data.version = 3
	data.upgrades = { power = old.power, fuel = old.fuel, speed = old.speed, luck = old.control, income = old.coins, twin = old.launch }
	data.tech, data.equipped = {}, nil
	data.quests = { story = if data.stats and (data.stats.launches or 0) > 0 then 2 else 1 }
end

local function backoff(try: number)
	task.wait(math.min(2 ^ try * 0.5, 8))
end

-- Returns the profile, or nil and a reason. The lock belongs to one visit, not to the server:
-- after a quick rejoin the new visit waits until the previous one has been saved.
local function load(player: Player, lockId: string): (any?, string?)
	local target = store
	if not target then
		return nil, "unavailable"
	end
	local reason = "error"
	for try = 1, LOAD_TRIES do
		local locked = false
		local ok, result = pcall(function()
			return target:UpdateAsync(key(player), function(saved: any)
				saved = saved or {}
				local lock = saved.lock
				locked = lock ~= nil and lock.id ~= lockId and os.time() - lock.at < LOCK_TIMEOUT and try < LOAD_TRIES
				if locked then
					return nil -- another server still owns this profile
				end
				saved.lock = { id = lockId, at = os.time() }
				return saved
			end)
		end)
		if ok and not locked and result then
			local data = result.data or {}
			migrate(data)
			reconcile(data, template())
			return data
		end
		reason = if locked then "locked" else "error"
		if not ok then
			warn(`[Data] load {player.UserId}, try {try}: {result}`)
		end
		if not player.Parent then
			return nil, "left"
		end
		backoff(try)
	end
	return nil, reason
end

local function save(player: Player, release: boolean): boolean
	local session = sessions[player]
	local target = store
	if not session or session.temporary or not target then
		return false
	end
	while session.saving do
		task.wait()
	end
	if session.closed then
		return true
	end
	session.saving = true
	local saved = false
	for try = 1, SAVE_TRIES do
		local stolen = false
		local ok, err = pcall(function()
			target:UpdateAsync(key(player), function(old: any)
				old = old or {}
				if old.lock and old.lock.id ~= session.lockId then
					stolen = true
					return nil -- a newer session took over, its data wins
				end
				session.data.seen = math.floor(Workspace:GetServerTimeNow())
				old.data = session.data
				old.lock = if release then nil else { id = session.lockId, at = os.time() }
				return old
			end)
		end)
		if stolen then
			warn(`[Data] session of {player.UserId} was taken by another server`)
			break
		elseif ok then
			saved = true
			break
		end
		warn(`[Data] save {player.UserId}, try {try}: {err}`)
		backoff(try)
	end
	session.saving = false
	if release then
		session.closed = true
	end
	return saved
end

function DataService.get(player: Player): any?
	local session = sessions[player]
	return session and session.data
end

-- Call after changing data[name]: the owner receives the new value on the next frame.
function DataService.mark(player: Player, ...: string)
	local session = sessions[player]
	if session then
		for _, name in { ... } do
			session.dirty[name] = true
		end
	end
end

-- hook(player, data) runs once the profile is loaded.
function DataService.onReady(hook: (Player, any) -> ())
	table.insert(readyHooks, hook)
end

-- hook(player, data) runs before the final save.
function DataService.onLeave(hook: (Player, any) -> ())
	table.insert(leaveHooks, hook)
end

local function runHooks(hooks: { (Player, any) -> () }, player: Player, data: any)
	for _, hook in hooks do
		local ok, err = pcall(hook, player, data)
		if not ok then
			warn(`[Data] hook: {err}`)
		end
	end
end

local function join(player: Player)
	if sessions[player] then
		return
	end
	local lockId = HttpService:GenerateGUID(false)
	local data, reason = load(player, lockId)
	local temporary = false
	if not data then
		if reason == "left" or not player.Parent then
			return
		end
		if RunService:IsStudio() then
			-- Studio without API access: play with a temporary profile.
			data, temporary = template(), true
			player:SetAttribute("NoSave", true)
			warn("[Data] DataStore is unavailable in Studio, progress will not be saved")
		else
			-- Never let anybody play on an empty profile that could overwrite the real one.
			player:Kick(
				"Не удалось загрузить сохранение. Зайди ещё раз через минуту. / Could not load your save, please rejoin in a minute."
			)
			return
		end
	end
	if not player.Parent then
		-- Left while loading: release the lock.
		sessions[player] = { data = data, lockId = lockId, dirty = {}, saving = false, closed = false, temporary = temporary }
		save(player, true)
		sessions[player] = nil
		return
	end
	sessions[player] = { data = data, lockId = lockId, dirty = {}, saving = false, closed = false, temporary = temporary }
	runHooks(readyHooks, player, data)
	Router.push(player, "profile", data)
	player:SetAttribute("Loaded", true)
end

local function leave(player: Player)
	local session = sessions[player]
	if not session or session.closed then
		return
	end
	runHooks(leaveHooks, player, session.data)
	save(player, true)
	sessions[player] = nil
end

local function flush()
	for player, session in sessions do
		if next(session.dirty) then
			local patch = {}
			for name in session.dirty do
				patch[name] = session.data[name]
			end
			session.dirty = {}
			Router.push(player, "state", patch)
		end
	end
end

function DataService.start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE)
	end)
	if ok then
		store = result
	else
		warn(`[Data] {result}`)
	end
	-- The client asks for the profile when its scripts are ready (the first push may be too early).
	Router.on("profile", {}, 0, function(player)
		local data = DataService.get(player)
		return data ~= nil, data
	end)
end

function DataService.open()
	RunService.Heartbeat:Connect(flush)
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	task.spawn(function()
		while true do
			task.wait(GameConfig.AUTOSAVE_INTERVAL)
			for player in table.clone(sessions) do
				if player.Parent then
					save(player, false)
					task.wait(0.2)
				end
			end
		end
	end)
	game:BindToClose(function()
		local left = 0
		for player in table.clone(sessions) do
			left += 1
			task.spawn(function()
				leave(player)
				left -= 1
			end)
		end
		local deadline = os.clock() + 25
		while left > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
