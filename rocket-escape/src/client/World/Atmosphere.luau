--!strict
-- Sky and light of every planet, the road to space during a flight, local gravity.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Worlds = require(ReplicatedStorage.Shared.Config.Worlds)
local Models = require(script.Parent.Parent.Core.Models)
local Settings = require(script.Parent.Parent.Core.Settings)
local State = require(script.Parent.Parent.Core.State)

local player = Players.LocalPlayer
local AtmosphereController = {}

local function child(class: string, parent: Instance): any
	local item = parent:FindFirstChildOfClass(class)
	if not item then
		item = Instance.new(class :: any)
		item.Parent = parent
	end
	return item
end

local air = child("Atmosphere", Lighting) :: Atmosphere
local sky = child("Sky", Lighting) :: Sky
local grade = child("ColorCorrectionEffect", Lighting) :: ColorCorrectionEffect
local bloom = child("BloomEffect", Lighting) :: BloomEffect
local clouds: Clouds? = nil
local WHITE = Color3.new(1, 1, 1)

type Look = {
	clock: number,
	ambient: Color3,
	outdoor: Color3,
	brightness: number,
	haze: number,
	density: number,
	color: Color3,
	decay: Color3,
	stars: number,
	clouds: number,
	sun: Color3,
	saturation: number,
	space: boolean?, -- no air: the painted sky of space is all around
}

-- The sun shines in space too, the painted sky hides that it is day.
local SPACE: Look = {
	clock = 14.6,
	ambient = Color3.fromHex("6A6FB0"),
	outdoor = Color3.fromHex("7C82C8"),
	brightness = 3,
	haze = 0,
	density = 0,
	color = Color3.fromHex("20284A"),
	decay = Color3.fromHex("10142A"),
	stars = 5000,
	clouds = 0,
	sun = Color3.fromHex("FFF4E0"),
	saturation = 0.15,
	space = true,
}

local function look(world: string): Look
	if world == "Galaxy" then
		return SPACE
	end
	return (Worlds.ById[world] or Worlds.List[1]).sky :: any
end

---------------------------------------------------------------- the painted sky
local DOME = 9.6 -- scale: 960 studs from the camera
local dome: { Model } = {}
local domeTurn = CFrame.identity

local function showDome(on: boolean)
	if on and #dome == 0 then
		for _, name in { "SkySpace1", "SkySpace2" } do
			table.insert(dome, Models.create(name, CFrame.identity, { scale = DOME, shadow = false }))
		end
	end
	for _, model in dome do
		model.Parent = if on then Workspace else nil
	end
end

local function followCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		for _, model in dome do
			if model.Parent then
				model:PivotTo(CFrame.new(camera.CFrame.Position) * domeTurn)
			end
		end
	end
end

---------------------------------------------------------------- light
local function apply(to: Look, seconds: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(Lighting, info, {
		ClockTime = to.clock,
		Ambient = to.ambient,
		OutdoorAmbient = to.outdoor,
		Brightness = to.brightness,
		ColorShift_Top = to.sun:Lerp(Color3.new(), 0.85),
	}):Play()
	TweenService:Create(grade, info, { Saturation = to.saturation, TintColor = WHITE }):Play()
	if to.space then
		-- only the colour of the fog that was there stays while it melts
		TweenService:Create(air, info, { Density = 0, Haze = 0 }):Play()
	else
		TweenService:Create(air, info, { Density = to.density, Haze = to.haze, Color = to.color, Decay = to.decay }):Play()
	end
	sky.StarCount = to.stars
	showDome(to.space == true)
	if clouds then
		clouds.Enabled = to.clouds > 0 and not Settings.low()
		clouds.Cover = to.clouds
	end
end

function AtmosphereController.world(id: string, seconds: number?)
	domeTurn = CFrame.identity
	apply(look(id), seconds or 0.6)
	local world = Worlds.ById[id]
	-- Only this client's own character feels it.
	Workspace.Gravity = if world then world.gravity else 90
end

-- The rocket flies into a cloud: nothing but the nearest things stays visible.
function AtmosphereController.fog(color: Color3, seconds: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(air, info, { Density = 0.82, Haze = 10, Color = color, Decay = color }):Play()
	TweenService:Create(Lighting, info, { Ambient = color:Lerp(Color3.new(), 0.25), OutdoorAmbient = color:Lerp(Color3.new(), 0.25) }):Play()
end

-- Out of the clouds into space. forward: direction of the flight, the finest nebulae lie there.
function AtmosphereController.space(seconds: number, forward: Vector3)
	if #dome == 0 or not dome[1].Parent then -- otherwise it is the sky of the world the rocket comes from
		domeTurn = CFrame.lookAlong(Vector3.zero, forward) * CFrame.Angles(0.35, 0.5, 0)
	end
	apply(SPACE, seconds)
end

-- Colour of the light in a part of space.
function AtmosphereController.tint(color: Color3, seconds: number)
	TweenService:Create(grade, TweenInfo.new(seconds), { TintColor = color }):Play()
end

function AtmosphereController.start()
	air.Offset = 0.2
	bloom.Intensity = 0.55
	bloom.Size = 22
	bloom.Threshold = 1.15
	grade.Contrast = 0.06
	local terrain = Workspace.Terrain
	clouds = child("Clouds", terrain)
	if clouds then
		clouds.Density = 0.45
		clouds.Color = Color3.fromHex("FFFFFF")
	end
	local function quality()
		Lighting.GlobalShadows = not Settings.low()
		bloom.Enabled = not Settings.low()
	end
	State.changed:connect(function(fields)
		if fields.settings then
			quality()
		end
	end)
	quality()
	local function refresh()
		if not player:GetAttribute("Flying") then
			AtmosphereController.world(tostring(player:GetAttribute("World") or "Earth"))
		end
	end
	player:GetAttributeChangedSignal("World"):Connect(refresh)
	RunService.PreRender:Connect(followCamera)
	refresh()
end

return AtmosphereController
