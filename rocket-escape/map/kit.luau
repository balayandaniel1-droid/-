-- Building blocks for the map. Runs in Lune, not in the game.
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local Loader = require("../tests/loader")
local ctx = Loader.context()
local MeshIndex = ctx.require(Loader.tree("src/shared", "Shared").MeshIndex)

local Kit = { MeshIndex = MeshIndex, dump = {} }

function Kit.folder(parent, name, class)
	local f = Instance.new(class or "Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function colour(hex)
	return if type(hex) == "string" then Color3.fromHex(hex) else hex
end

-- options: material, transparency, collide, shape, name, shadow
function Kit.part(parent, size, cframe, hex, options)
	options = options or {}
	local p = Instance.new(options.class or "Part")
	p.Name = options.name or "Block"
	p.Size = size
	p.CFrame = cframe
	p.Color = colour(hex or "FFFFFF")
	p.Material = Enum.Material[options.material or "SmoothPlastic"]
	p.Anchored = true
	p.Transparency = options.transparency or 0
	p.CanCollide = options.collide ~= false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if options.shape then
		p.Shape = Enum.PartType[options.shape]
	end
	if options.shadow == false or options.transparency == 1 then
		p.CastShadow = false
	end
	if options.collide == false then
		p.CanTouch = false
		p.CanQuery = false
	end
	p.Parent = parent
	if (options.transparency or 0) < 1 then
		local c = { cframe:GetComponents() }
		table.insert(Kit.dump, {
			k = "part",
			shape = options.shape or "Block",
			size = { size.X, size.Y, size.Z },
			cf = c,
			color = p.Color:ToHex(),
			mat = options.material or "SmoothPlastic",
			tr = options.transparency or 0,
		})
	end
	return p
end

-- Flat disc whose top is at y.
function Kit.disc(parent, center, radius, top, height, hex, options)
	options = options or {}
	options.shape = "Cylinder"
	return Kit.part(parent, Vector3.new(height, radius * 2, radius * 2), CFrame.new(center + Vector3.new(0, top - height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), hex, options)
end

-- Marker for a Blender model plus its collision boxes.
function Kit.prop(parent, model, cframe, scale, options)
	options = options or {}
	scale = scale or 1
	local info = MeshIndex.Assets[model]
	assert(info, "no model " .. model)
	local m = Instance.new("Part")
	m.Name = options.name or model
	m.Size = Vector3.new(1, 1, 1)
	m.CFrame = cframe
	m.Transparency = 1
	m.Anchored = true
	m.CanCollide, m.CanTouch, m.CanQuery, m.CastShadow = false, false, false, false
	m:SetAttribute("Model", model)
	m:SetAttribute("Scale", scale)
	if options.deco then
		m:SetAttribute("Deco", true) -- hidden on low graphics
	end
	for key, value in options.attributes or {} do
		m:SetAttribute(key, value)
	end
	m:AddTag("Visual")
	m.Parent = parent
	if options.solid ~= false then
		for _, solid in info.solid or {} do
			Kit.part(m, Vector3.new(table.unpack(solid[2])) * scale, cframe * CFrame.new(Vector3.new(table.unpack(solid[1])) * scale), nil, { transparency = 1, name = "Hitbox" })
		end
	end
	table.insert(Kit.dump, { k = "prop", model = model, scale = scale, cf = { cframe:GetComponents() } })
	return m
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

-- action: "Open" + window, "Launch", "Group", "Portal", "Trial", "Hatch"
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

function Kit.at(x, y, z, deg)
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(deg or 0), 0)
end

-- Position on a circle, front (-Z) looks at the centre.
function Kit.polar(center, angle, radius, y)
	local a = math.rad(angle)
	local pos = center + Vector3.new(math.sin(a) * radius, y or 0, math.cos(a) * radius)
	return CFrame.new(pos) * CFrame.Angles(0, a, 0)
end

function Kit.rng(seed)
	return ctx.env.Random.new(seed)
end

-- Scatters models in a ring, keeping away from the `avoid` circles { Vector3, radius }.
function Kit.scatter(parent, center, seed, list, inner, outer, avoid, y)
	local rng = Kit.rng(seed)
	for _, entry in list do
		local model, count, lo, hi, space, deco = table.unpack(entry)
		local placed, tries = 0, 0
		while placed < count and tries < count * 30 do
			tries += 1
			local angle = rng:NextNumber(0, 360)
			local radius = math.sqrt(rng:NextNumber(inner * inner, outer * outer))
			local pos = Kit.polar(center, angle, radius, y or 0).Position
			local free = true
			for _, zone in avoid do
				local d = zone[1] - pos
				if math.sqrt(d.X * d.X + d.Z * d.Z) < zone[2] + space then
					free = false
					break
				end
			end
			if free then
				placed += 1
				table.insert(avoid, { pos, space })
				Kit.prop(parent, model, CFrame.new(pos) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 360)), 0), rng:NextNumber(lo, hi), { deco = deco, solid = not deco })
			end
		end
	end
end

-- Invisible wall around a world.
function Kit.border(parent, center, radius)
	local n = 28
	for i = 1, n do
		local cf = Kit.polar(center, 360 / n * i, radius, 60)
		Kit.part(parent, Vector3.new(2 * math.pi * radius / n + 6, 180, 4), cf, nil, { transparency = 1, name = "Border" })
	end
end

function Kit.road(parent, from, to, width, top, body, edge)
	local d = to - from
	local cf = CFrame.lookAt(from, to) * CFrame.new(0, top - 0.5, -d.Magnitude / 2)
	Kit.part(parent, Vector3.new(width, 1, d.Magnitude), cf, body)
	for _, side in { -1, 1 } do
		Kit.part(parent, Vector3.new(1, 1, d.Magnitude), cf * CFrame.new(side * (width / 2 + 0.3), 0.12, 0), edge, { material = "Neon", shadow = false })
	end
	return cf
end

return Kit
