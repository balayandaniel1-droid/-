--!strict
-- Sky and light of every planet, the road to space during a flight, local gravity.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Worlds = require(ReplicatedStorage.Shared.Config.Worlds)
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
}

local SPACE: Look = {
	clock = 0,
	ambient = Color3.fromHex("6A72A8"),
	outdoor = Color3.fromHex("7A84C0"),
	brightness = 2.2,
	haze = 0,
	density = 0,
	color = Color3.fromHex("20284A"),
	decay = Color3.fromHex("10142A"),
	stars = 5000,
	clouds = 0,
	sun = Color3.fromHex("E8EEFF"),
	saturation = 0.15,
}
local GALAXY: Look = table.clone(SPACE)
GALAXY.ambient = Color3.fromHex("8A62C8")
GALAXY.outdoor = Color3.fromHex("9B74E0")
GALAXY.saturation = 0.25

local function look(world: string): Look
	if world == "Galaxy" then
		return GALAXY
	end
	return (Worlds.ById[world] or Worlds.List[1]).sky :: any
end

local function apply(to: Look, seconds: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(Lighting, info, {
		ClockTime = to.clock,
		Ambient = to.ambient,
		OutdoorAmbient = to.outdoor,
		Brightness = to.brightness,
		ColorShift_Top = to.sun:Lerp(Color3.new(), 0.85),
	}):Play()
	TweenService:Create(air, info, { Density = to.density, Haze = to.haze, Color = to.color, Decay = to.decay }):Play()
	TweenService:Create(grade, info, { Saturation = to.saturation }):Play()
	sky.StarCount = to.stars
	if clouds then
		clouds.Enabled = to.clouds > 0 and not Settings.low()
		clouds.Cover = to.clouds
	end
end

function AtmosphereController.world(id: string, seconds: number?)
	apply(look(id), seconds or 0.6)
	local world = Worlds.ById[id]
	-- Only this client's own character feels it.
	Workspace.Gravity = if world then world.gravity else 90
end

function AtmosphereController.space(seconds: number)
	apply(SPACE, seconds)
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
	refresh()
end

return AtmosphereController
