-- Writes what the camera sees as JSON for blender/scene.py: models, parts and a simple model of the particles.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Picture = {}
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local rng = {}
function rng:NextNumber(low, high)
	return low + (high - low) * math.random()
end

---------------------------------------------------------------- particles
local live = {} -- { emitter, born, life, position, velocity, k (random 0..1), offset for locked ones }
local SIDE = {
	Top = Vector3.new(0, 1, 0),
	Bottom = Vector3.new(0, -1, 0),
	Front = Vector3.new(0, 0, -1),
	Back = Vector3.new(0, 0, 1),
	Left = Vector3.new(-1, 0, 0),
	Right = Vector3.new(1, 0, 0),
}

local function place(emitter)
	local parent = emitter.Parent
	if not parent then
		return nil
	elseif parent.ClassName == "Attachment" then
		local raw = rawget(parent, "_props")
		return parent.Parent and parent.Parent.CFrame * (raw.CFrame or CFrame.new(raw.Position or Vector3.zero)), Vector3.zero
	end
	return parent.CFrame, parent.Size
end

local function spawn(emitter, now)
	local at, box = place(emitter)
	if not at then
		return
	end
	local raw = rawget(emitter, "_props")
	local spread = raw.SpreadAngle or roblox.Vector2.new(0, 0)
	local side = SIDE[if raw.EmissionDirection then raw.EmissionDirection.Name else "Top"]
	local turn = CFrame.Angles(math.rad(rng:NextNumber(-spread.X, spread.X)), 0, math.rad(rng:NextNumber(-spread.Y, spread.Y)))
	local direction = if math.abs(side.Y) > 0.5 then turn:VectorToWorldSpace(side) else side
	local start = Vector3.new(rng:NextNumber(-0.5, 0.5) * box.X, rng:NextNumber(-0.5, 0.5) * box.Y, rng:NextNumber(-0.5, 0.5) * box.Z)
	if raw.Shape and raw.Shape.Name == "Sphere" then
		local out = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
		start = out * box * 0.5
		direction = if raw.ShapeInOut and raw.ShapeInOut.Name == "Inward" then out * -1 else out
	end
	local speed, life = raw.Speed or roblox.NumberRange.new(5), raw.Lifetime or roblox.NumberRange.new(5, 10)
	local velocity = direction * rng:NextNumber(speed.Min, speed.Max)
	local locked = raw.LockedToPart == true
	table.insert(live, {
		emitter = emitter,
		born = now,
		life = rng:NextNumber(life.Min, life.Max),
		position = if locked then start else at * start,
		velocity = if locked then velocity else at:VectorToWorldSpace(velocity),
		locked = locked,
		raw = raw,
	})
end

-- roots: where to look for emitters; called every frame with the time of the frame.
function Picture.step(roots, now, dt)
	for _, root in roots do
		for _, item in root:GetDescendants() do
			if item.ClassName == "ParticleEmitter" then
				local raw = rawget(item, "_props")
				local burst = rawget(item, "_burst") or 0
				rawset(item, "_burst", 0)
				if raw.Enabled ~= false then
					local owed = (rawget(item, "_owed") or 0) + (raw.Rate or 20) * dt
					burst += math.floor(owed)
					rawset(item, "_owed", owed % 1)
				end
				for _ = 1, burst do
					spawn(item, now)
				end
			end
		end
	end
	for i = #live, 1, -1 do
		local p = live[i]
		if now - p.born > p.life or not p.emitter.Parent then
			table.remove(live, i)
		else
			p.velocity = (p.velocity + (p.raw.Acceleration or Vector3.zero) * dt) * 0.5 ^ ((p.raw.Drag or 0) * dt)
			p.position += p.velocity * dt
		end
	end
end

local function at(sequence, k)
	local points = sequence.Keypoints
	for i = 2, #points do
		if k <= points[i].Time then
			local a, b = points[i - 1], points[i]
			local t = (k - a.Time) / math.max(b.Time - a.Time, 1e-6)
			return if type(a.Value) == "number" then a.Value + (b.Value - a.Value) * t else a.Value:Lerp(b.Value, t)
		end
	end
	return points[#points].Value
end

local function particles(now)
	local list = {}
	for _, p in live do
		local raw, k = p.raw, math.clamp((now - p.born) / p.life, 0, 1)
		local position = p.position
		if p.locked then
			local base = place(p.emitter)
			position = if base then base * position else position
		end
		local color = if raw.Color then at(raw.Color, k) else roblox.Color3.new(1, 1, 1)
		table.insert(list, {
			at = { position.X, position.Y, position.Z },
			size = if raw.Size then at(raw.Size, k) else 1,
			alpha = 1 - (if raw.Transparency then at(raw.Transparency, k) else 0),
			color = { color.R, color.G, color.B },
			glow = raw.LightEmission or 0,
			image = string.match(raw.Texture or "", "([%w_]+)%.dds$") or "",
		})
	end
	return list
end

---------------------------------------------------------------- letters in the air (client/World/Sign)
local function signs(services, eye)
	local list = {}
	local player = services.Players.LocalPlayer
	local gui = player and player:FindFirstChild("PlayerGui")
	for _, sign in if gui then gui:GetChildren() else {} do
		local part = sign.ClassName == "BillboardGui" and sign.Enabled ~= false and sign.Adornee
		if not part then
			continue
		end
		local at = part.Position + (sign.StudsOffsetWorldSpace or Vector3.zero)
		if (at - eye).Magnitude > (sign.MaxDistance or math.huge) then
			continue
		end
		local lines = {}
		for _, label in sign:GetChildren() do
			if label.ClassName == "TextLabel" and label.Text ~= "" and label.Visible ~= false then
				local stroke = label:FindFirstChildOfClass("UIStroke")
				table.insert(lines, {
					text = label.Text,
					color = label.TextColor3:ToHex(),
					y = label.Position.Y.Scale,
					h = label.Size.Y.Scale,
					stroke = if stroke then stroke.Thickness else 0,
				})
			end
		end
		table.insert(list, { at = { at.X, at.Y, at.Z }, w = sign.Size.X.Scale, h = sign.Size.Y.Scale, lines = lines })
	end
	return list
end

---------------------------------------------------------------- the picture
-- info: ModelInfo; roots: parts of Workspace that the client made
function Picture.write(path, services, ModelInfo, now)
	local workspace = services.Workspace
	local list, camera, map = {}, workspace.CurrentCamera, workspace.Map
	local function walk(item)
		if item:IsA("Model") and ModelInfo[item.Name] and item.PrimaryPart and item.PrimaryPart.Name == "Root" then
			local paint, glow, clear, plain, shadow = nil, nil, 0, false, false
			local bands = nil -- SkyAir: every ring of the sky has its own colour
			for _, part in item:GetChildren() do
				if part ~= item.PrimaryPart and part.Name ~= "Hitbox" and not ModelInfo[part.Name] then -- flames are drawn below
					local raw = rawget(part, "_props")
					local ring = part:GetAttribute("Ring")
					if ring then
						bands = bands or {}
						bands[tostring(ring)] = part.Color:ToHex()
						plain = true
					elseif raw.UsePartColor and raw.Material and raw.Material.Name == "Neon" then
						glow = part.Color:ToHex()
					elseif raw.UsePartColor then
						paint = part.Color:ToHex()
					else
						plain = true
					end
					shadow = shadow or raw.CastShadow ~= false
					clear = math.max(clear, raw.LocalTransparencyModifier or 0, raw.Transparency or 0)
				end
			end
			if clear < 0.99 then
				-- the size of the root tells the scale even after a tween
				table.insert(list, {
					k = "prop",
					model = item.Name,
					cf = { item:GetPivot():GetComponents() },
					scale = item:GetScale(),
					color = paint or (not plain and glow) or nil,
					glow = glow,
					bands = bands,
					light = not shadow,
					tr = clear,
				})
			end
			for _, child in item.PrimaryPart:GetChildren() do
				walk(child)
			end
			for _, child in item:GetChildren() do
				if child.ClassName == "PartOperation" and ModelInfo[child.Name] then
					walk(child) -- flames
				end
			end
			return
		end
		local raw = rawget(item, "_props")
		local info = item.ClassName == "PartOperation" and ModelInfo[item.Name]
		if info then -- Models.piece: a part with a size of its own
			local weld = item:FindFirstChildOfClass("Weld")
			local cframe = if weld then weld.Part0.CFrame * weld.C0 else item.CFrame
			if (raw.Transparency or 0) < 0.99 then
				table.insert(list, {
					k = "prop",
					model = item.Name,
					cf = { cframe:GetComponents() },
					stretch = { item.Size.X / info.size.X, item.Size.Y / info.size.Y, item.Size.Z / info.size.Z },
					centre = { info.centre.X, info.centre.Y, info.centre.Z },
					color = item.Color:ToHex(),
					light = raw.CastShadow == false,
					tr = raw.Transparency or 0,
				})
			end
			return
		end
		if item:IsA("BasePart") and raw.Size and raw.Color and (raw.Transparency or 0) < 0.99 then
			table.insert(list, {
				k = "part",
				cf = { item.CFrame:GetComponents() },
				size = { item.Size.X, item.Size.Y, item.Size.Z },
				color = item.Color:ToHex(),
				mat = if raw.Material then raw.Material.Name else "Plastic",
				tr = raw.Transparency or 0,
				shape = if raw.Shape then raw.Shape.Name else "Block",
			})
		end
		for _, child in item:GetChildren() do
			if child ~= map then
				walk(child)
			end
		end
	end
	walk(workspace)
	for _, base in map.PersonalBases:GetChildren() do
		if base:FindFirstChild("Built") then
			walk(base.Built)
		end
	end
	-- the part of the map that is in Workspace now
	local world = nil
	for _, entry in map.Worlds:GetChildren() do
		world = if entry:FindFirstChild("Scenery") then entry.Name else world
	end
	world = if map.SharedSpaceport:FindFirstChild("Scenery") then "Earth" else world
	if services.Workspace:FindFirstChild("Cinema") then
		world = nil -- a story scene plays high in the sky
	end
	-- Models of the map that the client has made invisible.
	local hidden = {}
	for _, model in map:GetDescendants() do
		local part = if model:IsA("Model") then model:FindFirstChildWhichIsA("BasePart") else nil
		if part and rawget(part, "_props").LocalTransparencyModifier == 1 then
			local position = (model:FindFirstChild("Root") or part).Position
			table.insert(hidden, { position.X, position.Y, position.Z })
		end
	end
	local air = services.Lighting:FindFirstChildOfClass("Atmosphere")
	fs.writeFile(
		path,
		serde.encode("json", {
			items = list,
			hidden = hidden,
			world = world,
			clock = services.Lighting.ClockTime,
			density = air and rawget(air, "_props").Density or 0,
			air = air and rawget(air, "_props").Color and air.Color:ToHex() or nil,
			camera = { camera.CFrame:GetComponents() },
			fov = camera.FieldOfView,
			particles = particles(now),
			signs = signs(services, camera.CFrame.Position),
		})
	)
end

return Picture
