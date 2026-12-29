--!strict
-- The buildings of the eight bases: the same site for everybody, more buildings with every level, decorations of the owner.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Base = require(ReplicatedStorage.Shared.Config.Base)
local ModelLibrary = require(ReplicatedStorage.Shared.ModelLibrary)
local Assets = require(script.Parent.Parent.Core.Assets)
local Models = require(script.Parent.Parent.Core.Models)
local Scenery = require(script.Parent.Scenery)

local player = Players.LocalPlayer
local Bases = {}

local decorById: { [string]: Base.Decor } = {}
for _, decor in Base.Decor do
	decorById[decor.id] = decor
end

local function own(base: Instance): boolean
	return base:GetAttribute("Owner") == player.UserId
end

-- Buildings of the levels and decorations.
local function furnish(base: Instance)
	local center, slots = base:FindFirstChild("Center"), base:FindFirstChild("Slots")
	local old = base:FindFirstChild("Built")
	if old then
		old:Destroy()
	end
	local level = base:GetAttribute("Level")
	if type(level) ~= "number" or not center or not center:IsA("BasePart") then
		return
	end
	local built = Instance.new("Folder")
	built.Name = "Built"
	local function put(name: string, scale: number, cframe: CFrame)
		local model = Models.create(name, cframe, { scale = scale, parent = built, rank = if own(base) then Assets.NEAR else Assets.FAR })
		ModelLibrary.addHitboxes(model, name, cframe, scale)
	end
	for i = 2, level do
		for _, item in Base.Buildings[i] or {} do
			put(item[1], item[2], center.CFrame * CFrame.new(item[3], item[4], item[5]) * CFrame.Angles(0, math.rad(item[6]), 0))
		end
	end
	local decor = base:GetAttribute("Decor")
	for slot, id in if type(decor) == "string" then HttpService:JSONDecode(decor) else {} do
		local item = decorById[id]
		local spot = slots and slots:FindFirstChild(slot)
		if item and spot and spot:IsA("BasePart") then
			put(item.model, item.scale, spot.CFrame)
		end
	end
	built.Parent = base
end

function Bases.start()
	local home = Workspace:WaitForChild("Map"):WaitForChild("PersonalBases")
	local list = home:GetChildren()
	table.sort(list, function(a: Instance, b: Instance): boolean
		return own(a) and not own(b)
	end)
	for _, base in list do
		local queued = false
		local function refresh()
			if not queued then
				queued = true
				task.defer(function()
					queued = false
					furnish(base)
				end)
			end
		end
		for _, name in { "Level", "Decor", "Owner" } do
			base:GetAttributeChangedSignal(name):Connect(refresh)
		end
		refresh()
	end
	Scenery.list("Base", Assets.NOW, function(rows)
		for _, base in list do
			local center, models, floor = base:FindFirstChild("Center"), base:FindFirstChild("Models"), base:FindFirstChild("Floor")
			if center and center:IsA("BasePart") and models and floor then
				local rank = if own(base) then Assets.NOW else Assets.FAR
				Scenery.build(rows, center.CFrame, { M = models, F = floor }, center.Position, rank, function()
					return true
				end)
			end
		end
	end)
end

return Bases
