--!strict
-- Sky and light of every planet, the way to space during a flight, local gravity.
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

-- Above the clouds: the rings of SkyAir are painted, see climb().
local HIGH: Look = {
	clock = 14.2,
	ambient = Color3.fromHex("8089C4"),
	outdoor = Color3.fromHex("95A2DC"),
	brightness = 3,
	haze = 0,
	density = 0,
	color = Color3.fromHex("CFE8FF"),
	decay = Color3.fromHex("7FA6FF"),
	stars = 5000,
	clouds = 0,
	sun = Color3.fromHex("FFF6E6"),
	saturation = 0.16,
	space = true,
}

-- Every world has dust of its own colour around it.
local DUST: { [string]: { color: Color3, density: number, tint: Color3 } } = {
	Moon = { color = Color3.fromHex("6F83E0"), density = 0, tint = Color3.fromHex("FFFFFF") },
	Mars = { color = Color3.fromHex("E8623A"), density = 0.2, tint = Color3.fromHex("FFEBDD") },
	Crystal = { color = Color3.fromHex("9A48FF"), density = 0.21, tint = Color3.fromHex("F3E8FF") },
	Ice = { color = Color3.fromHex("6FD2FF"), density = 0.21, tint = Color3.fromHex("E6F6FF") },
	Golden = { color = Color3.fromHex("FFB23A"), density = 0.21, tint = Color3.fromHex("FFF1D6") },
	Galaxy = { color = Color3.fromHex("4A1F8C"), density = 0.1, tint = Color3.fromHex("F4E8FF") },
}

for _, world in Worlds.List do
	if world.things then
		DUST[world.id] = { color = world.color, density = 0.2, tint = Color3.new(1, 1, 1):Lerp(world.color, 0.12) }
	end
end

local function look(world: string): Look
	if world == "Galaxy" then
		return SPACE
	end
	return (Worlds.ById[world] or Worlds.List[1]).sky :: any
end

---------------------------------------------------------------- the painted skies
local DOME = 9.6 -- scale: 960 studs from the camera
local PARTS: { [string]: { string } } = { space = { "SkySpace1", "SkySpace2" }, air = { "SkyAir", "SkyStars" } }
local domes: { [string]: { Model } } = {}
local shownDome: string? = nil
local domeTurn = CFrame.identity
local dressed: (Model) -> ()

local function dome(name: string): { Model }
	local models = domes[name]
	if not models then
		models = {}
		for _, part in PARTS[name] do
			table.insert(models, Models.create(part, CFrame.identity, { scale = DOME, shadow = false, ready = dressed }))
		end
		domes[name] = models
	end
	return models
end

local function showDome(name: string?)
	shownDome = name
	if name then
		dome(name)
	end
	for key, models in domes do
		for _, model in models do
			model.Parent = if key == name then Workspace else nil
		end
	end
end

local function followCamera()
	local camera = Workspace.CurrentCamera
	if camera and shownDome then
		for _, model in domes[shownDome] do
			model:PivotTo(CFrame.new(camera.CFrame.Position) * domeTurn)
		end
	end
end

-- The rings of SkyAir from the ground to the zenith: edges in degrees over the horizon (blender/sky.py).
local EDGES = { -90, -46, -28, -19, -13, -8.5, -5, -2.5, 0, 2, 4, 6.5, 9.5, 13, 17, 22, 28, 35, 43, 52, 63, 75, 90 }
local rings: { { part: BasePart, angle: number } } = {}
local stars: { BasePart } = {}
local painted = -1

local function three(a: string, b: string, c: string): (number) -> Color3
	local low, middle, high = Color3.fromHex(a), Color3.fromHex(b), Color3.fromHex(c)
	return function(k: number): Color3
		return if k < 0.5 then low:Lerp(middle, k * 2) else middle:Lerp(high, k * 2 - 1)
	end
end
local ZENITH = three("2F7FE8", "123C96", "070B26")
local HORIZON = three("C4E4FA", "86C6F6", "4C9BF2")
local GROUND = three("DDEAF4", "9CCBEE", "2A6FD0")

local function skyColor(angle: number, share: number): Color3
	local over = angle + 14 * share -- the horizon sinks
	if over >= 0 then
		return ZENITH(share):Lerp(HORIZON(share), math.exp(-over / (30 - 22 * share)))
	end
	return GROUND(share):Lerp(HORIZON(share), math.exp(over / 7))
end

local function paint(share: number)
	for _, ring in rings do
		ring.part.Color = skyColor(ring.angle, share)
	end
	for _, part in stars do
		part.Transparency = math.clamp(2.2 - share * 3, 0, 1)
	end
end

-- The parts of SkyAir and SkyStars are here.
function dressed(model: Model)
	for _, part in model:GetChildren() do
		if part:IsA("PartOperation") and model.Name == "SkyStars" then
			table.insert(stars, part)
		elseif part:IsA("PartOperation") and model.Name == "SkyAir" then
			local number = math.round(part.Color.R * 25.5) -- the model holds the number of a ring as its colour
			if EDGES[number + 1] then
				part.UsePartColor = true
				part:SetAttribute("Ring", number)
				table.insert(rings, { part = part, angle = (EDGES[number] + EDGES[number + 1]) / 2 })
			end
		end
	end
	paint(math.max(0, painted))
end

-- share: 0 right above the clouds, 1 at the edge of space
function AtmosphereController.climb(share: number)
	if math.abs(share - painted) >= 0.008 then
		painted = share
		dome("air")
		paint(share)
	end
end

---------------------------------------------------------------- light
-- The looks were drawn for a dim screen: a share of their light is enough, otherwise the eyes hurt.
local LIGHT, SHADE, COLOURFUL = 0.6, 0.7, 0.35
local EXPOSURE, RANGE = -0.25, 1.5 -- in the middle of the slider, from its left to its right end

local function dim(color: Color3): Color3
	return Color3.new(color.R * SHADE, color.G * SHADE, color.B * SHADE)
end

local function apply(to: Look, seconds: number)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(Lighting, info, {
		ClockTime = to.clock,
		Ambient = dim(to.ambient),
		OutdoorAmbient = dim(to.outdoor),
		Brightness = to.brightness * LIGHT,
		ColorShift_Top = to.sun:Lerp(Color3.new(), 0.85),
	}):Play()
	TweenService:Create(grade, info, { Saturation = to.saturation * COLOURFUL, TintColor = WHITE }):Play()
	if to.space then
		-- only the colour of the fog that was there stays while it melts
		TweenService:Create(air, info, { Density = 0, Haze = 0 }):Play()
	else
		TweenService:Create(air, info, { Density = to.density, Haze = to.haze, Color = to.color, Decay = to.decay }):Play()
	end
	sky.StarCount = to.stars
	showDome(if to == HIGH then "air" elseif to.space then "space" else nil)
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

-- Out of the clouds under the dark blue sky.
function AtmosphereController.high(seconds: number)
	domeTurn = CFrame.identity
	painted = -1
	AtmosphereController.climb(0)
	apply(HIGH, seconds)
end

-- Into open space.
function AtmosphereController.space(seconds: number)
	domeTurn = CFrame.Angles(0.35, 0.5, 0)
	apply(SPACE, seconds)
end

-- Dust and light around a world, "Galaxy" behind the last one.
function AtmosphereController.zone(world: string, seconds: number)
	local dust = DUST[world] or DUST.Galaxy
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(air, info, { Density = dust.density, Haze = dust.density * 6, Color = dust.color, Decay = dust.color:Lerp(Color3.new(), 0.4) }):Play()
	TweenService:Create(grade, info, { TintColor = dust.tint }):Play()
end

function AtmosphereController.start()
	air.Offset = 0.2
	bloom.Intensity = 0.22
	bloom.Size = 18
	bloom.Threshold = 1.6
	grade.Contrast = 0.03
	local terrain = Workspace.Terrain
	clouds = child("Clouds", terrain)
	if clouds then
		clouds.Density = 0.45
		clouds.Color = Color3.fromHex("FFFFFF")
	end
	local function quality()
		Lighting.GlobalShadows = not Settings.low()
		bloom.Enabled = not Settings.low()
		Lighting.ExposureCompensation = EXPOSURE + ((Settings.get("bright") or 0.5) - 0.5) * RANGE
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
