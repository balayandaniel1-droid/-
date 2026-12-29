--!strict
-- Houses, lamps, trees, turbines that turn, boats on the waves, the evening light. Workspace.Scenery
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Scene = require(ReplicatedStorage.Shared.Scene)
local City = require(ReplicatedStorage.Shared.City)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local State = require(script.Parent.Parent.Core.State)

local Scenery = {}
local small: { Model } = {}
local spin: { { model: Model, at: CFrame, speed: number } } = {}
local boats: { { model: Model, at: CFrame, phase: number } } = {}

local function light()
	local function add(class: string, props: { [string]: any })
		local item = Lighting:FindFirstChildOfClass(class) or Instance.new(class :: any)
		for name, value in props do
			(item :: any)[name] = value
		end
		item.Parent = Lighting
	end
	add("Atmosphere", { Density = 0.3, Offset = 0.1, Color = Color3.fromHex("F0D6B8"), Decay = Color3.fromHex("8FA9C4"), Glare = 0.1, Haze = 1.4 })
	add("ColorCorrectionEffect", { Saturation = 0.08, Contrast = 0.06, TintColor = Color3.fromHex("FFF6EA") })
	add("BloomEffect", { Intensity = 0.25, Size = 20, Threshold = 1.6 })
end

local function quality(folder: Folder)
	local low = Settings.low()
	Lighting.GlobalShadows = not low
	for _, model in small do
		model.Parent = if low then nil else folder
	end
end

-- progress: share of the city that stands
function Scenery.build(progress: (number) -> ())
	light()
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"
	folder.Parent = Workspace
	local list = Scene.list()
	for i, item in list do
		local moving = item.spin == true or item.model == "Boat"
		local model = Models.create(item.model, item.cframe, { shadow = not item.small, dynamic = moving, parent = folder })
		if item.model == "Boat" then
			table.insert(boats, { model = model, at = item.cframe, phase = i })
		elseif item.spin then
			table.insert(spin, { model = model, at = item.cframe, speed = 0.7 + i % 3 * 0.12 })
		elseif item.small then
			table.insert(small, model)
		end
		if i % 24 == 0 then
			progress(i / #list)
			task.wait()
		end
	end
	-- the hostess of the cab company in front of the garage
	Models.create("Mira", CFrame.new(City.spawn.x + 9, 0.4, City.spawn.z - 10) * CFrame.Angles(0, math.rad(160), 0), { parent = folder })
	quality(folder)
	State.changed:connect(function(fields)
		if fields.settings then
			quality(folder)
		end
	end)
	RunService.PreRender:Connect(function()
		local t = os.clock()
		for _, item in spin do
			local root = item.model.PrimaryPart
			if root then
				root.CFrame = item.at * CFrame.Angles(0, 0, t * item.speed % (2 * math.pi))
			end
		end
		for _, item in boats do
			local root = item.model.PrimaryPart
			if root then
				root.CFrame = item.at
					* CFrame.new(0, math.sin(t + item.phase) * 0.6, 0)
					* CFrame.Angles(math.sin(t * 0.8 + item.phase) * 0.04, 0, math.sin(t * 0.6 + item.phase) * 0.06)
			end
		end
	end)
end

return Scenery
