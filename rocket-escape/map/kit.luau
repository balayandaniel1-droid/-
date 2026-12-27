-- Building blocks for the map. Runs in Lune, not in the game.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Loader = require("../tests/loader")
local ctx = Loader.context()
local ModelInfo = ctx.require(Loader.tree("src/shared", "Shared").ModelInfo)
local heights = serde.decode("json", fs.readFile(Loader.root .. "map/heights.json"))

local Kit = { dump = {} } -- dump: what is drawn, for blender/map_preview.py

function Kit.folder(parent, name, class)
	local f = Instance.new(class or "Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- options: class, name, material, transparency, collide, shape, shadow
function Kit.part(parent, size, cframe, hex, options)
	options = options or {}
	local clear = options.transparency or 0
	local p = Instance.new(options.class or "Part")
	p.Name = options.name or "Block"
	p.Size = size
	p.CFrame = cframe
	p.Color = Color3.fromHex(hex or "FFFFFF")
	p.Material = Enum.Material[options.material or "SmoothPlastic"]
	p.Anchored = true
	p.Transparency = clear
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if options.shape then
		p.Shape = Enum.PartType[options.shape]
	end
	p.CastShadow = options.shadow ~= false and clear < 1
	if options.collide == false then
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	end
	p.Parent = parent
	if clear < 1 then
		table.insert(Kit.dump, {
			k = "part",
			shape = options.shape or "Block",
			size = { size.X, size.Y, size.Z },
			cf = { cframe:GetComponents() },
			color = p.Color:ToHex(),
			mat = options.material or "SmoothPlastic",
			tr = clear,
		})
	end
	return p
end

-- Flat disc whose top is at the height `top`.
function Kit.disc(parent, center, radius, top, height, hex, options)
	options = options or {}
	options.shape = "Cylinder"
	local cframe = CFrame.new(center + Vector3.new(0, top - height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	return Kit.part(parent, Vector3.new(height, radius * 2, radius * 2), cframe, hex, options)
end

-- Invisible floor to walk on: models themselves do not collide.
function Kit.floor(parent, size, cframe)
	return Kit.part(parent, size, cframe, nil, { transparency = 1, name = "Floor" })
end

-- Models are not in the map file: assets/places/<name>.txt lists them, the clients build them (client/World/Scenery).
local places = {} -- [name] = { models = { names }, rows = { { model, layer, x, y, z, turn, scale, flags, spin, float } } }
local layers = {} -- [folder] = { place, origin }

-- Models put into this folder belong to the place `name`; origin: they are written down relative to it.
function Kit.layer(folder, name, origin)
	places[name] = places[name] or { models = {}, rows = {} }
	layers[folder] = { place = places[name], origin = origin or CFrame.new() }
	return folder
end

-- Draws nothing new: this folder looks like another one that is already written down.
function Kit.copy(folder)
	layers[folder] = {}
	return folder
end

local function round(value)
	return math.round(value * 100) / 100
end

-- options: solid = false, shadow = false, spin (degrees a second), float (studs)
local NOT_SOLID, NO_SHADOW = 1, 2
function Kit.prop(parent, model, cframe, scale, options)
	options = options or {}
	scale = scale or 1
	assert(ModelInfo[model], "no model " .. model)
	local layer = layers[parent]
	assert(layer, "no layer for " .. model)
	local shadow = options.shadow ~= false and parent.Name ~= "Deco"
	if layer.place then
		local place = layer.place
		local index = table.find(place.models, model)
		if not index then
			table.insert(place.models, model)
			index = #place.models
		end
		local own = layer.origin:ToObjectSpace(cframe)
		local rx, ry, rz = own:ToEulerAnglesYXZ()
		rx, ry, rz = math.deg(rx), math.deg(ry), math.deg(rz)
		local turn = if math.abs(rx) + math.abs(rz) < 0.05 then round(ry) else { round(rx), round(ry), round(rz) }
		local flags = (if options.solid == false then NOT_SOLID else 0) + (if shadow then 0 else NO_SHADOW)
		local row = { index, string.sub(parent.Name, 1, 1), round(own.X), round(own.Y), round(own.Z), turn, round(scale) }
		if flags > 0 or options.spin or options.float then
			table.insert(row, flags)
		end
		if options.spin or options.float then
			table.insert(row, options.spin or 0)
			table.insert(row, options.float or 0)
		end
		table.insert(place.rows, row)
	end
	table.insert(Kit.dump, { k = "prop", model = model, scale = scale, cf = { cframe:GetComponents() }, light = not shadow })
end

function Kit.writePlaces(path)
	if fs.isDir(path) then
		fs.removeDir(path)
	end
	fs.writeDir(path)
	for name, place in places do
		fs.writeFile(`{path}/Place{name}.txt`, serde.encode("json", place))
	end
end

-- A thing only the client draws (relics: everybody finds them alone).
function Kit.marker(parent, name, model, position, attributes)
	local p = Kit.point(parent, name, CFrame.new(position), Vector3.new(1, 1, 1), attributes, "Visual")
	p:SetAttribute("Model", model)
	table.insert(Kit.dump, { k = "prop", model = model, scale = 1, cf = { p.CFrame:GetComponents() } })
	return p
end

-- Invisible named point.
function Kit.point(parent, name, cframe, size, attributes, tag)
	local p = Kit.part(parent, size or Vector3.new(2, 1, 2), cframe, nil, { transparency = 1, collide = false, name = name })
	for key, value in attributes or {} do
		p:SetAttribute(key, value)
	end
	if tag then
		p:AddTag(tag)
	end
	return p
end

-- action: "Open" + window, "Launch", "Group", "Portal", "Trial", "Stand" + number, "Eggs"
function Kit.prompt(part, action, textEn, textRu, value, distance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.ActionText = textEn
	prompt.ObjectText = ""
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = distance or 16
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Action", action)
	prompt:SetAttribute("Value", value or "")
	prompt:SetAttribute("en", textEn)
	prompt:SetAttribute("ru", textRu)
	prompt.Parent = part
	return prompt
end

-- Position on a circle, front (-Z) looks at the centre.
function Kit.polar(center, angle, radius, y)
	local a = math.rad(angle)
	local pos = center + Vector3.new(math.sin(a) * radius, y or 0, math.cos(a) * radius)
	return CFrame.new(pos) * CFrame.Angles(0, a, 0)
end

-- A round thing made of equal slices; the kinds take turns.
function Kit.slices(parent, center, kinds, deg)
	for i = 0, 360 // deg - 1 do
		Kit.prop(parent, kinds[i % #kinds + 1], CFrame.new(center) * CFrame.Angles(0, math.rad(i * deg), 0))
	end
end

-- The ground of a world. Returns its height at (x, z).
-- like: grounds of the same shape when these ones are only painted anew
function Kit.land(parent, center, kinds, like)
	like = like or kinds
	local first = heights[like[1]]
	Kit.slices(parent, center, kinds, first.deg)
	return function(x: number, z: number): number
		local dx, dz = x - center.X, z - center.Z
		local angle = (math.deg(math.atan2(dx, dz)) + first.deg / 2) % 360
		local slice = angle // first.deg
		local grid = heights[like[slice % #like + 1]]
		local row = math.min(math.sqrt(dx * dx + dz * dz) / grid.step, #grid.rows - 1.001)
		local column = (angle - slice * first.deg) / first.deg * grid.turns
		local r0, c0 = row // 1, math.min(column // 1, grid.turns - 1)
		local a, b = grid.rows[r0 + 1], grid.rows[r0 + 2]
		local u, v = row - r0, column - c0
		local h = (a[c0 + 1] * (1 - v) + a[c0 + 2] * v) * (1 - u) + (b[c0 + 1] * (1 - v) + b[c0 + 2] * v) * u
		return center.Y + h / 10
	end
end

function Kit.rng(seed)
	return ctx.env.Random.new(seed)
end

-- Scatters models over a ring of the ground, away from the `avoid` circles { Vector3, radius }.
-- list: { model, how many, smallest scale, largest scale, free space around, sink }
function Kit.scatter(parent, center, seed, list, inner, outer, avoid, height, steep)
	local rng = Kit.rng(seed)
	for _, entry in list do
		local model, count, lo, hi, space, sink = table.unpack(entry)
		local placed, tries = 0, 0
		while placed < count and tries < count * 40 do
			tries += 1
			local pos = Kit.polar(center, rng:NextNumber(0, 360), math.sqrt(rng:NextNumber(inner * inner, outer * outer))).Position
			local y = height(pos.X, pos.Z)
			local slope = math.max(math.abs(height(pos.X + 4, pos.Z) - y), math.abs(height(pos.X, pos.Z + 4) - y)) / 4
			local free = slope < (steep or 0.45)
			for _, zone in avoid do
				local dx, dz = zone[1].X - pos.X, zone[1].Z - pos.Z
				if free and math.sqrt(dx * dx + dz * dz) < zone[2] + space then
					free = false
				end
			end
			if free then
				placed += 1
				table.insert(avoid, { pos, space })
				local scale = rng:NextNumber(lo, hi)
				local cframe = CFrame.new(pos.X, y - ((sink or 0) + slope * 2) * scale, pos.Z) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 360)), 0)
				Kit.prop(parent, model, cframe, scale)
			end
		end
	end
end

-- Invisible wall around a world.
function Kit.border(parent, center, radius)
	local n = 28
	for i = 1, n do
		local cf = Kit.polar(center, 360 / n * i, radius, 80)
		Kit.part(parent, Vector3.new(2 * math.pi * radius / n + 6, 260, 4), cf, nil, { transparency = 1, name = "Border" })
	end
end

return Kit
