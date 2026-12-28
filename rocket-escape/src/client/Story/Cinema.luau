--!strict
-- A stage high in the sky for the short story scenes: camera, light, effects, captions. The scenes are in Scenes.luau.
-- The camera stands at -Z and looks at +Z, so models with their usual turn face it; the right of the screen is -X.
-- A tap shortens the next wait, the button Skip all of them: a scene then runs to its end at once.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Story = require(ReplicatedStorage.Shared.Config.Story)
local Client = script.Parent.Parent
local Assets = require(Client.Core.Assets)
local Enchanted = require(Client.Core.Enchanted)
local Locale = require(Client.Core.Locale)
local Models = require(Client.Core.Models)
local Settings = require(Client.Core.Settings)
local Signal = require(Client.Core.Signal)
local Sound = require(Client.Core.Sound)
local Atmosphere = require(Client.World.Atmosphere)
local PetFollow = require(Client.World.PetFollow)
local Kit = require(Client.UI.Kit)
local Theme = require(Client.UI.Theme)

local CENTRE = CFrame.new(-6000, 3000, 0) -- far away from all worlds, the plate of the stage is at this height
local LETTERS = 42 -- of a caption per second
local CENTER = Enum.TextXAlignment.Center
local player = Players.LocalPlayer

local Cinema = {
	playing = false,
	changed = Signal.new(), -- true when a scene begins, false when the player is back
}
type View = { eye: Vector3, aim: Vector3, fov: number }
export type Actor = {
	model: Model,
	place: CFrame,
	lift: number, -- studs above its place
	size: Vector3,
	motion: PetFollow.Motion?,
	look: Enchanted.Look?,
}
type Look = { turn: number?, color: Color3?, motion: PetFollow.Motion?, paint: Color3? }
type Fields = {
	folder: Folder,
	layer: Frame,
	color: Color3,
	acts: { (now: number, dt: number) -> boolean? }, -- called every frame until they return true
	from: View,
	to: View,
	began: number, -- of the way of the camera
	seconds: number,
	swing: number, -- radians, the camera sways around what it looks at
	power: number, -- of the shaking
	tapped: boolean,
	skipped: boolean,
	closed: boolean,
	before: { cframe: CFrame, fov: number }?,
	connection: RBXScriptConnection?,
	caption: { frame: Frame, label: TextLabel, face: ViewportFrame }?,
	heading: Frame?,
}
local Show = {}
Show.__index = Show
export type Show = typeof(setmetatable({} :: Fields, Show))

local root: Frame? = nil
local curtain: Frame? = nil

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

---------------------------------------------------------------- time
-- Yields; returns true when a tap has ended it.
function Show.wait(self: Show, seconds: number): boolean
	local till = os.clock() + seconds
	self.tapped = false
	while not self.skipped and not self.tapped and not self.closed and os.clock() < till do
		RunService.PreRender:Wait()
	end
	local tapped = self.tapped
	self.tapped = false
	return tapped
end

-- Calls step(0..1) every frame for so many seconds and goes on at once; the last call is always step(1).
function Show.during(self: Show, seconds: number, step: (number) -> ())
	if self.skipped then
		step(1)
		return
	end
	local began = os.clock()
	table.insert(self.acts, function(now: number)
		local k = if self.skipped then 1 else math.clamp((now - began) / seconds, 0, 1)
		step(k)
		return k >= 1
	end)
end

function Show.sound(self: Show, name: string, pitch: number?)
	if not self.skipped then
		Sound.play(name, pitch)
	end
end

---------------------------------------------------------------- camera
function Show.at(_: Show, x: number, y: number, z: number): Vector3
	return CENTRE * Vector3.new(x, y, z)
end

-- The camera goes to a new place; seconds = 0 is a cut.
function Show.look(self: Show, eye: Vector3, aim: Vector3, seconds: number, fov: number?)
	local k = if self.seconds > 0 then smooth((os.clock() - self.began) / self.seconds) else 1
	local from, to = self.from, self.to
	self.from = { eye = from.eye:Lerp(to.eye, k), aim = from.aim:Lerp(to.aim, k), fov = from.fov + (to.fov - from.fov) * k }
	self.to = { eye = eye, aim = aim, fov = fov or 55 }
	self.began, self.seconds = os.clock(), if self.skipped then 0 else seconds
end

function Show.shake(self: Show, power: number)
	self.power = math.max(self.power, power)
end

local function film(self: Show, now: number, dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local k = if self.seconds > 0 and not self.skipped then smooth((now - self.began) / self.seconds) else 1
	local eye, aim = self.from.eye:Lerp(self.to.eye, k), self.from.aim:Lerp(self.to.aim, k)
	if self.swing > 0 then
		eye = aim + CFrame.Angles(0, math.sin(now * 0.45) * self.swing, 0) * (eye - aim)
	end
	local shake = CFrame.identity
	if self.power > 0.01 and Settings.get("shake") ~= false then
		local t = now * 27
		shake = CFrame.new(math.noise(t, 0, 0) * self.power, math.noise(0, t, 0) * self.power, 0) * CFrame.Angles(0, 0, math.noise(0, 0, t) * self.power * 0.05)
	end
	self.power *= 0.06 ^ dt
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(eye, aim) * shake
	camera.FieldOfView = self.from.fov + (self.to.fov - self.from.fov) * k
end

---------------------------------------------------------------- actors
-- A model on the stage. motion: how it moves on the spot.
function Show.actor(self: Show, name: string, place: Vector3, scale: number, options: Look?): Actor
	local settings: Look = options or {}
	local info = Models.info(name)
	local spot = CFrame.new(place) * CFrame.Angles(0, settings.turn or 0, 0)
	local paint = settings.paint
	local actor: Actor = {
		model = Models.create(name, spot, {
			scale = scale,
			dynamic = true,
			parent = self.folder,
			color = settings.color,
			ready = if paint
				then function(model)
					Enchanted.paint(Enchanted.glowing(model), paint)
				end
				else nil,
		}),
		place = spot,
		lift = 0,
		size = (if info then info.size else Vector3.one) * scale,
		motion = settings.motion,
	}
	table.insert(self.acts, function(now: number)
		if not actor.model.Parent then
			return true
		end
		local motion = actor.motion
		local at = actor.place * CFrame.new(0, actor.lift, 0)
		Models.move(actor.model, if motion then at * CFrame.new(0, motion.y, 0) * motion.move(now, 7) else at)
		if actor.look then
			actor.look.move(at, now)
		end
		return false
	end)
	return actor
end

-- Falls from above and lands with a jump of dust.
function Show.fall(self: Show, actor: Actor, height: number, seconds: number)
	actor.lift = height
	self:during(seconds, function(k)
		actor.lift = height * (1 - k * k)
	end)
end

function Show.enchant(self: Show, actor: Actor, enchant: string)
	actor.look = Enchanted.dress(enchant, actor.model, actor.size, 9, self.folder)
end

---------------------------------------------------------------- light and effects
local function neon(self: Show, shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = self.folder
	return part
end

function Show.lamp(self: Show, at: Vector3, color: Color3, brightness: number, range: number): PointLight
	local part = neon(self, Enum.PartType.Ball, Vector3.one, CFrame.new(at), color, 1)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = part
	return light
end

-- A ring of light runs over the plate.
function Show.shock(self: Show, at: Vector3, color: Color3, wide: number, seconds: number?)
	if self.skipped then
		return
	end
	local turn = CFrame.Angles(0, 0, math.pi / 2)
	local disc = neon(self, Enum.PartType.Cylinder, Vector3.new(0.12, 2, 2), CFrame.new(at) * turn, color, 0.25)
	self:during(seconds or 0.55, function(k)
		local size = 2 + (wide - 2) * (1 - (1 - k) ^ 3)
		disc.Size = Vector3.new(0.12, size, size)
		disc.Transparency = 0.25 + 0.75 * k
		if k >= 1 then
			disc:Destroy()
		end
	end)
end

function Show.sparks(self: Show, at: Vector3, color: Color3, count: number, speed: number, texture: string?)
	if self.skipped or not Settings.effects() then
		return
	end
	local part = neon(self, Enum.PartType.Ball, Vector3.one, CFrame.new(at), color, 1)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = `rbxasset://textures/particles/{texture or "sparkles"}_main.dds`
	emitter.Color = ColorSequence.new(color:Lerp(Theme.White, 0.4), color)
	emitter.Size = if texture == "smoke" then NumberSequence.new(1.5, 5) else NumberSequence.new(1.6, 0)
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Lifetime = NumberRange.new(0.5, 1.2)
	emitter.Speed = NumberRange.new(speed * 0.4, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 2
	emitter.LightEmission = if texture == "smoke" then 0.1 else 0.9
	emitter.LightInfluence = 0
	emitter.Parent = part
	emitter:Emit(if Settings.low() then count // 2 else count)
	Debris:AddItem(part, 1.6)
end

function Show.land(self: Show, actor: Actor, color: Color3)
	local at = actor.place.Position + Vector3.new(0, 0.15, 0)
	self:shock(at, color, 30)
	self:sparks(at, Color3.fromHex("B9C2E8"), 16, 24, "smoke")
	self:shake(1.4)
	self:sound("hit", 0.7)
end

-- A beam of light that grows out of a point; `aim` is its direction, it turns around the height of the point.
function Show.beam(self: Show, at: Vector3, aim: CFrame, color: Color3, long: number, wide: number, seconds: number): Part
	local part = neon(self, Enum.PartType.Cylinder, Vector3.new(0.1, wide, wide), CFrame.new(at), color, 0.3)
	local began = os.clock()
	table.insert(self.acts, function(now: number)
		if not part.Parent then
			return true
		end
		local length = math.max(0.1, long * smooth((now - began) / seconds))
		part.Size = Vector3.new(length, wide, wide)
		part.CFrame = CFrame.new(at) * CFrame.Angles(0, now * 0.7, 0) * aim * CFrame.new(length / 2, 0, 0)
		return false
	end)
	return part
end

-- Rays like a rising sun behind something, thin as fog: they must not hurt the eyes.
function Show.sun(self: Show, at: Vector3, color: Color3, wide: number, transparency: number): { Part }
	local rays = {}
	local long = wide * 0.42
	for i = 1, 14 do
		rays[i] = neon(
			self,
			Enum.PartType.Block,
			Vector3.new(wide * (if i % 2 == 0 then 0.035 else 0.075), long, 0.1),
			CFrame.new(at),
			color,
			transparency + (if i % 2 == 0 then 0.1 else 0)
		)
	end
	table.insert(self.acts, function(now: number)
		for i, ray in rays do
			if not ray.Parent then
				return true
			end
			ray.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, i * math.pi * 2 / #rays + now * 0.22) * CFrame.new(0, wide * 0.08 + long / 2, 0)
		end
		return false
	end)
	return rays
end

-- Pieces fly apart and fall.
function Show.shatter(self: Show, at: Vector3, color: Color3, size: number)
	if self.skipped then
		return
	end
	for i = 1, if Settings.low() then 7 else 14 do
		local angle = i * 2.4
		local speed = Vector3.new(math.cos(angle) * (9 + i % 4 * 4), 14 + i % 5 * 4, math.sin(angle) * (9 + i % 3 * 5))
		local piece = neon(self, Enum.PartType.Block, Vector3.new(size * 0.32, size * 0.26, 0.3), CFrame.new(at), color, 0)
		piece.Material = Enum.Material.SmoothPlastic
		self:during(1.3, function(k)
			local t = k * 1.3
			piece.CFrame = CFrame.new(at + speed * t - Vector3.new(0, 26 * t * t, 0)) * CFrame.Angles(t * 7 + i, t * 5, i)
			piece.Transparency = math.max(0, k * 3 - 2)
			if k >= 1 then
				piece:Destroy()
			end
		end)
	end
end

---------------------------------------------------------------- the screen
function Show.flash(self: Show, color: Color3, seconds: number)
	local cover = curtain
	if cover and not self.skipped then
		cover.BackgroundColor3 = color
		cover.BackgroundTransparency = 0
		Kit.tween(cover, seconds, { BackgroundTransparency = 1 })
	end
end

-- Black bars above and below like in a film, the lower one holds the captions of Bolt; and the button Skip.
function Show.bars(self: Show)
	local compact = Kit.compact
	local low, high = if compact then 72 else 104, if compact then 20 else 44
	local function bar(name: string, side: number, height: number): Frame
		local frame = Kit.frame({
			Name = name,
			AnchorPoint = Vector2.new(0.5, side),
			Position = UDim2.new(0.5, 0, side, 0),
			Size = UDim2.new(1, 0, 0, height),
			Parent = self.layer,
		})
		-- the bar itself goes under the cutout and the round corners of a phone
		Kit.frame({
			Name = "Black",
			AnchorPoint = Vector2.new(0.5, side),
			Position = UDim2.new(0.5, 0, side, if side == 1 then 100 else -100),
			Size = UDim2.new(1, 500, 1, 100),
			BackgroundColor3 = Color3.new(),
			BackgroundTransparency = 0.12,
			Parent = frame,
		})
		return frame
	end
	bar("Top", 0, high)
	local bottom = bar("Bottom", 1, low)
	local size = if compact then 88 else 128
	local face = Kit.icon("Robot", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, if compact then 6 else 24, 1, if compact then -2 else -6),
		Size = UDim2.fromOffset(size, size),
		Visible = false,
		ZIndex = 2,
		Parent = bottom,
	})
	local label = Kit.text("", if compact then 22 else 32, {
		Name = "Caption",
		Position = UDim2.fromOffset(size + (if compact then 14 else 36), 0),
		Size = UDim2.new(1, -size - (if compact then 28 else 72), 1, 0),
		TextWrapped = true,
		ZIndex = 2,
		Parent = bottom,
	})
	self.caption = { frame = bottom, label = label, face = face }
	Kit.button({
		name = "Skip",
		text = Locale.t("skip"),
		color = Theme.Grey,
		textSize = if compact then 17 else 24,
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -10, 0, Kit.topInset() + (if compact then 6 else 12)),
		size = UDim2.fromOffset(if compact then 126 else 176, if compact then 36 else 50),
		parent = self.layer,
		onClick = function()
			self:skip()
		end,
	})
end

function Show.unbar(self: Show)
	for _, name in { "Top", "Bottom", "Skip" } do
		local item = self.layer:FindFirstChild(name)
		if item then
			item:Destroy()
		end
	end
	self.caption = nil
end

-- Bolt says a line letter by letter. A tap shows all of it, the next one goes on.
function Show.say(self: Show, line: Story.Line, ...: any)
	local caption = self.caption
	if not caption or self.skipped then
		return
	end
	local text = Locale.pick(line)
	if select("#", ...) > 0 then
		text = string.format(text, ...)
	end
	local label = caption.label
	local count = utf8.len(text) or #text
	label.Text = text
	label.MaxVisibleGraphemes = 0
	caption.face.Visible = true
	Kit.pop(caption.face, 0.8)
	for i = 0, 2 do
		task.delay(i * 0.11, function()
			if not self.closed then
				self:sound("beep", 1.5 + (i * 7 % 3) * 0.2)
			end
		end)
	end
	local began, talking = os.clock(), true
	table.insert(self.acts, function(now: number)
		if talking and not self.closed then
			label.MaxVisibleGraphemes = math.floor((now - began) * LETTERS)
		end
		return not talking
	end)
	self:wait(count / LETTERS)
	talking = false
	label.MaxVisibleGraphemes = -1
	self:wait(1.3 + count * 0.03)
	label.Text = ""
	caption.face.Visible = false
end

-- Big letters that hit the screen; "" takes them away.
function Show.title(self: Show, text: string, color: Color3, under: string?)
	if self.heading then
		self.heading:Destroy()
		self.heading = nil
	end
	if text == "" or self.skipped then
		return
	end
	local compact = Kit.compact
	local size = Kit.fit(text, if compact then 56 else 88, Kit.width * 0.8)
	local frame = Kit.frame({
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.2, if compact then 8 else 0),
		Size = UDim2.new(1, 0, 0, size * 1.2),
		ZIndex = 3,
		Parent = self.layer,
	})
	Kit.text(text, size, { Name = "Big", Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER, FontFace = Theme.FontHeavy, TextColor3 = color, Parent = frame })
	if under then
		Kit.text(under, if compact then 21 else 32, {
			Name = "Small",
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, if compact then 26 else 40),
			TextXAlignment = CENTER,
			Parent = frame,
		})
	end
	Kit.pop(frame, 2.2)
	self.heading = frame
end

---------------------------------------------------------------- beginning and end
function Show.skip(self: Show)
	self.skipped = true
end

-- Waits a moment for the models, then the curtain goes up.
function Show.ready(self: Show, names: { string }, limit: number?)
	for _, name in names do
		Assets.want(name, Assets.NOW)
	end
	local till = os.clock() + (limit or 5)
	while Assets.share(names) < 1 and os.clock() < till and not self.skipped do
		task.wait()
	end
	local cover = curtain
	if cover then
		Kit.tween(cover, 0.35, { BackgroundTransparency = 1 })
	end
end

-- Back to the player.
function Show.close(self: Show)
	if self.closed then
		return
	end
	self.closed = true
	local connection = self.connection
	if connection then
		connection:Disconnect()
	end
	self.layer:Destroy()
	self.folder:Destroy()
	Cinema.playing = false
	local camera, before = Workspace.CurrentCamera, self.before
	if camera and before and not player:GetAttribute("Flying") then
		camera.CFrame = before.cframe
		camera.FieldOfView = before.fov
		camera.CameraType = Enum.CameraType.Custom
	end
	Atmosphere.world(tostring(player:GetAttribute("World") or "Earth"), 0)
	self.skipped = false
	self:flash(Theme.Black, 0.4)
	Cinema.changed:fire(false)
end

-- The screen gets black, a scene can build its stage. Only one at a time.
function Cinema.open(color: Color3): Show?
	local parent, cover, camera = root, curtain, Workspace.CurrentCamera
	if Cinema.playing or not parent or not cover or not camera then
		return nil
	end
	Cinema.playing = true
	local folder = Instance.new("Folder")
	folder.Name = "Cinema"
	folder.Parent = Workspace
	local layer = Kit.frame({ Name = "Scene", Size = UDim2.fromScale(1, 1), Parent = parent })
	local start: View = { eye = CENTRE * Vector3.new(0, 8, -40), aim = CENTRE * Vector3.new(0, 6, 0), fov = 55 }
	local self: Show = setmetatable(
		{
			folder = folder,
			layer = layer,
			color = color,
			acts = {},
			from = start,
			to = start,
			began = 0,
			seconds = 0,
			swing = 0,
			power = 0,
			tapped = false,
			skipped = false,
			closed = false,
			before = { cframe = camera.CFrame, fov = camera.FieldOfView },
			connection = nil,
			caption = nil,
			heading = nil,
		} :: Fields,
		Show
	)
	cover.BackgroundColor3 = Theme.Black
	cover.BackgroundTransparency = 0
	local tap = Kit.cover({ Name = "Tap", BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 0, Parent = layer })
	tap.Activated:Connect(function()
		self.tapped = true
	end)
	Atmosphere.space(0)
	-- the stage, a white light in front of it, one of the colour of the scene behind it
	self:actor("Stage", self:at(0, 0, 0), 1, { paint = color })
	self:lamp(self:at(0, 14, -20), Color3.fromHex("FFF6E8"), 1.6, 46)
	self:lamp(self:at(0, 12, 16), color, 3.2, 40)
	self.connection = RunService.PreRender:Connect(function(dt)
		local now = os.clock()
		for i = #self.acts, 1, -1 do
			if self.acts[i](now, dt) then
				table.remove(self.acts, i)
			end
		end
		film(self, now, dt)
	end)
	Cinema.changed:fire(true)
	return self
end

function Cinema.start()
	local screen = Kit.screen("Cinema", 35)
	root = screen
	curtain = Kit.cover({ Name = "Curtain", BackgroundColor3 = Theme.Black, BackgroundTransparency = 1, ZIndex = 10, Parent = screen })
end

return Cinema
