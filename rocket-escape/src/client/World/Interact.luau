--!strict
-- Prompts of the map, relics, falling meteors, portal orbs and trial checkpoints.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Signal = require(Client.Core.Signal)
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Flight = require(Client.Flight.Flight)

local player = Players.LocalPlayer
local Interact = {
	open = Signal.new(), -- window name, tab or nil
	stand = Signal.new(), -- number of a stand of the own base
	eggs = Signal.new(), -- the nest of the own base
	reward = Signal.new(), -- reward table, title key
	trial = Signal.new(), -- { world, index, total, endsAt } or nil when it is over
}

local RELIC_RADIUS, PICKUP_RADIUS = 9, 9
local asked: { [Instance]: number } = {}
local gate: Part? = nil
local trial: { world: string, index: number, total: number, endsAt: number, folder: Instance }? = nil

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local actions: { [string]: (string) -> () } = {}
function actions.Open(value)
	local parts = string.split(value, "/")
	Interact.open:fire(parts[1], parts[2])
end
function actions.Launch()
	Flight.launch()
end
function actions.Group()
	State.request("joinGroup")
end
function actions.Portal()
	State.request("enterPortal")
end
function actions.LeavePortal()
	State.request("leavePortal")
end
function actions.Stand(value)
	Interact.stand:fire(value)
end
function actions.Eggs()
	Interact.eggs:fire()
end
function actions.Trial(value)
	local ok, info = State.request("trial", value)
	local map = Workspace:FindFirstChild("Map")
	local worlds = map and map:FindFirstChild("Worlds")
	local world = worlds and worlds:FindFirstChild(value)
	local folder = world and world:FindFirstChild("Trial")
	if ok and folder then
		trial = { world = value, index = 1, total = info.total, endsAt = os.clock() + info.time, folder = folder }
		Interact.trial:fire(trial)
		Sound.play("beep")
	end
end

-- A glowing gate stands on the next checkpoint.
local function showGate()
	local current = trial
	local point = current and current.folder:FindFirstChild(tostring(current.index))
	if not current or not point or not point:IsA("BasePart") then
		if gate then
			gate.Parent = nil
		end
		return
	end
	local existing = gate
	local part: Part = existing or Instance.new("Part")
	if not existing then
		part.Name = "TrialGate"
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(60, 14, 14)
		part.Material = Enum.Material.ForceField
		part.Color = Color3.fromHex("65DFFF")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		gate = part
	end
	part.CFrame = point.CFrame * CFrame.new(0, 24, 0) * CFrame.Angles(0, 0, math.rad(90))
	part.Parent = Workspace
end

local function localise(prompt: ProximityPrompt)
	local value = prompt:GetAttribute(Locale.language())
	if type(value) == "string" then
		prompt.ActionText = value
	end
end

local function scan()
	local root = rootPart()
	if not root or player:GetAttribute("Flying") or not State.data then
		return
	end
	local now = os.clock()
	for _, relic in CollectionService:GetTagged("Relic") do
		local id = relic:GetAttribute("RelicId")
		if
			relic:IsA("BasePart")
			and type(id) == "string"
			and not State.data.relics[id]
			and (asked[relic] or 0) < now
			and (relic.Position - root.Position).Magnitude < RELIC_RADIUS
		then
			asked[relic] = now + 3
			task.spawn(function()
				local ok, reward = State.request("relic", id)
				if ok then
					Sound.play("rare")
					Interact.reward:fire(reward, "relicFound")
				end
			end)
		end
	end
	for _, pickup in CollectionService:GetTagged("Pickup") do
		if pickup:IsA("BasePart") and (asked[pickup] or 0) < now and (pickup.Position - root.Position).Magnitude < PICKUP_RADIUS then
			asked[pickup] = now + 600
			task.spawn(function()
				local ok, reward = State.request("pickup", pickup.Name)
				if ok then
					Sound.play("coin")
					Interact.reward:fire(reward)
					-- Orbs are personal: this one is gone only for this player.
					if pickup.Parent then
						pickup:Destroy()
					end
				end
			end)
		end
	end
end

function Interact.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local action = prompt:GetAttribute("Action")
		local handler = actions[tostring(action)]
		if handler and not player:GetAttribute("Flying") then
			Sound.play("click")
			handler(tostring(prompt:GetAttribute("Value") or ""))
		end
	end)
	ProximityPromptService.PromptShown:Connect(localise)
	State.on("trialPoint", function(index)
		if trial then
			trial.index = index
			Sound.play("ring")
			showGate()
			Interact.trial:fire(trial)
		end
	end)
	State.on("trialEnd", function(reward)
		trial = nil
		showGate()
		Interact.trial:fire(nil)
		if reward then
			Sound.play("reward")
			Interact.reward:fire(reward, "trialWon")
		else
			Sound.play("error")
			State.failed:fire("trialLost")
		end
	end)
	Interact.trial:connect(showGate)
	-- Prompts disappear during a flight and near a closed portal.
	local function prompts()
		ProximityPromptService.Enabled = not player:GetAttribute("Flying")
	end
	player:GetAttributeChangedSignal("Flying"):Connect(prompts)
	prompts()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed > 0.15 then
			elapsed = 0
			scan()
		end
	end)
end

return Interact
