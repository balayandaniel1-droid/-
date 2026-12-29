--!strict
-- The yards of all bases as this client sees them: pets that walk around freely, eggs in the nest, letters above them.
-- PetService publishes who lives there (attributes Pets and Eggs of a base); every client moves the pets on its own.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Enchants = require(Shared.Config.Enchants)
local Pets = require(Shared.Config.Pets)
local Rarity = require(Shared.Config.Rarity)
local Format = require(Shared.Format)
local Income = require(Shared.Income)
local Client = script.Parent.Parent
local Enchanted = require(Client.Core.Enchanted)
local Locale = require(Client.Core.Locale)
local Models = require(Client.Core.Models)
local Sound = require(Client.Core.Sound)
local State = require(Client.Core.State)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Parts = require(Client.UI.Parts)
local PetFollow = require(script.Parent.PetFollow)
local Sign = require(script.Parent.Sign)

local player = Players.LocalPlayer
local Yard = {}

local HALF = 19 -- studs from the middle of the yard to its fence, less the room for a pet
local FLOOR = 0.25 -- the grass of the yard above the point in its middle
local DRAWN, MOVING = 330, 150 -- from how far the pets of other bases are drawn, from how far they move
local FALL = 0.45 -- seconds a new pet falls into the yard
local NEAR = 11 -- a resting pet looks at its owner from this distance
local FEW, SMALL = 8, 0.58 -- more pets than FEW are drawn smaller and smaller, down to SMALL
local BIG = 0.8
local GIANT = 11 -- studs, no pet is wider or taller than this
-- Eggs in the nest, the best one in the middle.
local NEST = {
	CFrame.new(0, 0.55, 0),
	CFrame.new(-1.75, 0.35, -0.5) * CFrame.Angles(0, 0, 0.35),
	CFrame.new(1.75, 0.35, -0.5) * CFrame.Angles(0, 0, -0.35),
	CFrame.new(-1, 0.35, 1.6) * CFrame.Angles(0.35, 0, 0.2),
	CFrame.new(1, 0.35, 1.6) * CFrame.Angles(0.35, 0, -0.2),
}

type Walker = {
	uid: string,
	key: string, -- "LavaGolem/Fire": what the base publishes
	pet: Pets.Pet,
	enchant: string?,
	model: Model,
	scale: number,
	look: Enchanted.Look?,
	disc: Part,
	label: BillboardGui,
	income: TextLabel,
	radius: number,
	motion: PetFollow.Motion,
	-- where it is, in the space of the yard
	x: number,
	z: number,
	heading: number,
	speed: number,
	pace: number,
	goalX: number,
	goalZ: number,
	rest: number, -- walks again after this time
	born: number,
}
type Site = {
	base: Instance,
	middle: CFrame,
	own: boolean,
	drawn: boolean,
	scale: number,
	walkers: { [string]: Walker },
	nest: BasePart?,
	eggs: { Model },
	eggKey: string,
	hint: BillboardGui?,
	hintText: TextLabel?,
}
local sites: { Site } = {}
local folder = Instance.new("Folder")
folder.Name = "Yards"
local rng = Random.new()

local function decode(value: any): { [any]: any }
	local ok, list = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	return if ok and type(list) == "table" then list else {}
end

---------------------------------------------------------------- pets
local function remove(site: Site, walker: Walker)
	if walker.look then
		walker.look.destroy()
	end
	walker.model:Destroy()
	walker.disc:Destroy()
	walker.label:Destroy()
	site.walkers[walker.uid] = nil
end

local function height(walker: Walker, now: number): number
	local fall = math.max(0, 1 - (now - walker.born) / FALL)
	return FLOOR + walker.motion.y * walker.scale + 14 * fall * fall
end

local function add(site: Site, uid: string, key: string, before: Walker?)
	local id, enchantId = Enchants.split(key)
	local pet = Pets.ById[id]
	local info = pet and Models.info(pet.model)
	if not pet or not info then
		return
	end
	local scale = math.min(site.scale, GIANT / math.max(info.size.X, info.size.Y, info.size.Z))
	local size = info.size * scale
	local color = Rarity.Color[pet.rarity]
	local radius = math.clamp(math.max(size.X, size.Z) / 2, 1.5, 5)
	local model = Models.create(pet.model, site.middle, { dynamic = true, scale = scale, parent = folder })
	model:SetAttribute("Pet", uid)
	local root = model.PrimaryPart :: BasePart

	local disc = Instance.new("Part")
	disc.Name = "RarityDisc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.1, radius * 1.7, radius * 1.7)
	disc.Color = color
	disc.Material = Enum.Material.SmoothPlastic
	disc.Transparency = 0.45
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Parent = folder

	-- Name, rarity, enchantment, income.
	local enchant = Enchants.ById[enchantId or ""]
	local tall = if enchant then 3.4 else 2.5
	local motion = PetFollow.motion(pet.model)
	local label = Sign.new(root, "Pet" .. uid, 8, tall, if site.own then 75 else 45, Vector3.new(0, size.Y + tall / 2 + 0.7, 0))
	Sign.line(label, 0, 1.05 / tall, Theme.White, true).Text = Locale.pick(pet.name)
	Sign.line(label, 1.05 / tall, 0.62 / tall, Parts.rarityColor(pet.rarity)).Text = Locale.t("rarity" .. pet.rarity)
	if enchant then
		Sign.line(label, 1.7 / tall, 0.85 / tall, Parts.enchantColor(enchant), true).Text = Parts.enchant(enchant)
	end
	site.walkers[uid] = {
		uid = uid,
		key = key,
		pet = pet,
		enchant = enchantId,
		model = model,
		scale = scale,
		look = if enchantId then Enchanted.dress(enchantId, model, size, radius + 0.6, folder) else nil,
		disc = disc,
		label = label,
		income = Sign.line(label, 1 - 0.82 / tall, 0.82 / tall, Theme.Coin, true),
		radius = radius,
		motion = motion,
		x = if before then before.x else rng:NextNumber(-HALF, HALF) * 0.8,
		z = if before then before.z else rng:NextNumber(-HALF, HALF) * 0.8,
		heading = if before then before.heading else rng:NextNumber(0, 2 * math.pi),
		speed = 0,
		pace = 0,
		goalX = if before then before.goalX else 0,
		goalZ = if before then before.goalZ else 0,
		rest = os.clock() + rng:NextNumber(0.4, 2),
		-- A new enchantment or size: the pet is already there, it does not fall down again.
		born = if before then 0 else os.clock(),
	}
end

-- One step of all pets of a yard.
local function walk(site: Site, now: number, dt: number, eye: Vector3?)
	local list: { Walker } = {}
	for _, walker in site.walkers do
		table.insert(list, walker)
	end
	local visitor = if eye then site.middle:PointToObjectSpace(eye) else nil
	for i, walker in list do
		local limit = HALF - walker.radius * 0.4
		local dx, dz = walker.goalX - walker.x, walker.goalZ - walker.z
		local far = math.sqrt(dx * dx + dz * dz)
		local wanted = 0
		local face: number? = nil
		if now < walker.rest then
			if visitor then
				local vx, vz = visitor.X - walker.x, visitor.Z - walker.z
				if vx * vx + vz * vz < NEAR * NEAR then
					face = math.atan2(-vx, -vz)
				end
			end
		elseif far < 1.2 or walker.pace == 0 then
			-- There. Rest for a while or run on to the next place.
			walker.goalX, walker.goalZ = rng:NextNumber(-limit, limit), rng:NextNumber(-limit, limit)
			walker.rest = if walker.pace > 0 and rng:NextNumber() < 0.55 then now + rng:NextNumber(0.8, 3.5) else now
			walker.pace = if rng:NextNumber() < 0.3 then rng:NextNumber(12, 16) else rng:NextNumber(5, 8.5)
		else
			wanted = walker.pace * math.min(1, 0.35 + far / 5)
			face = math.atan2(-dx, -dz)
		end
		walker.speed += (wanted - walker.speed) * (1 - math.exp(-5 * dt))
		if face then
			local difference = (face - walker.heading + math.pi) % (2 * math.pi) - math.pi
			walker.heading += difference * (1 - math.exp(-5 * dt))
		end
		walker.x -= math.sin(walker.heading) * walker.speed * dt
		walker.z -= math.cos(walker.heading) * walker.speed * dt
		-- Pets do not walk through each other.
		for k = i + 1, #list do
			local other = list[k]
			local ox, oz = other.x - walker.x, other.z - walker.z
			local room = (walker.radius + other.radius) * 0.85
			local distance = math.sqrt(ox * ox + oz * oz)
			if distance < room then
				local push = (room - distance) * math.min(1, 4 * dt) / 2
				local nx, nz = if distance > 0.05 then ox / distance else 1, if distance > 0.05 then oz / distance else 0
				walker.x -= nx * push
				walker.z -= nz * push
				other.x += nx * push
				other.z += nz * push
			end
		end
		walker.x = math.clamp(walker.x, -limit, limit)
		walker.z = math.clamp(walker.z, -limit, limit)
	end
	for _, walker in list do
		local spot = site.middle * CFrame.new(walker.x, 0, walker.z)
		Models.move(walker.model, spot * CFrame.new(0, height(walker, now), 0) * CFrame.Angles(0, walker.heading, 0) * walker.motion.move(now + walker.radius * 3, walker.speed))
		walker.disc.CFrame = spot * CFrame.new(0, FLOOR, 0) * CFrame.Angles(0, 0, math.rad(90))
		if walker.look then
			walker.look.move(spot * CFrame.new(0, FLOOR, 0), now)
		end
	end
end

-- The base publishes only the pets, so the income of guests is not known exactly: their labels show what
-- the pet earns without upgrades.
local function numbers(site: Site)
	for uid, walker in site.walkers do
		local rate = if site.own then Income.rate(State.data, uid) else walker.pet.income * Enchants.factor(walker.enchant)
		walker.income.Text = Locale.t("perSecond", Format.number(rate))
	end
end

---------------------------------------------------------------- eggs
local function eggs(site: Site)
	local nest = site.nest
	local value = site.base:GetAttribute("Eggs")
	local key = if site.drawn and type(value) == "string" then value else ""
	if nest and key ~= site.eggKey then
		site.eggKey = key
		for _, model in site.eggs do
			model:Destroy()
		end
		table.clear(site.eggs)
		for i, id in if key ~= "" then decode(key) else {} do
			local egg, at = Eggs.ById[id], NEST[i]
			if egg and at then
				table.insert(site.eggs, Models.create(egg.model, nest.CFrame * at, { dynamic = i == 1, scale = if i == 1 then 0.85 else 0.62, parent = folder }))
			end
		end
	end
	if site.own and nest and not site.hint then
		local hint = Sign.new(nest, "Nest", 11, 1.7, 110, Vector3.new(0, 5.6, 0))
		site.hint, site.hintText = hint, Sign.line(hint, 0, 1, Theme.White, true)
	end
	if site.hintText then
		local count = Parts.eggCount(State.data)
		site.hintText.Text = if count > 0 then Locale.t("nestEggs", count) else Locale.t("nestEmpty")
		site.hintText.TextColor3 = if count > 0 then Theme.Yellow else Theme.White
	end
end

---------------------------------------------------------------- bases
local function clear(site: Site)
	for _, walker in table.clone(site.walkers) do
		remove(site, walker)
	end
end

local function refresh(site: Site)
	local base = site.base
	local own = base:GetAttribute("Owner") == player.UserId
	if own ~= site.own then
		site.own = own
		clear(site)
		if site.hint then
			site.hint:Destroy()
			site.hint, site.hintText = nil, nil
		end
	end
	local value = base:GetAttribute("Pets")
	local pets = if site.drawn and type(value) == "string" then decode(value) else {}
	local count = 0
	for _ in pets do
		count += 1
	end
	local scale = math.max(SMALL, BIG - math.max(0, count - FEW) * 0.02)
	local sized = math.abs(scale - site.scale) > 0.001
	site.scale = scale
	for uid, walker in table.clone(site.walkers) do
		local key = pets[uid]
		if key ~= walker.key or sized then
			remove(site, walker)
			if type(key) == "string" then
				add(site, uid, key, walker)
			end
		end
	end
	for uid, key in pets do
		if type(key) == "string" and not site.walkers[uid] then
			add(site, uid, key)
		end
	end
	local prompt = site.nest and site.nest:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt.Enabled = own and Parts.eggCount(State.data) > 0
	end
	eggs(site)
	numbers(site)
end

local function ownSite(): Site?
	for _, site in sites do
		if site.own then
			return site
		end
	end
	return nil
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- true when the player is not on the own base
function Yard.away(): boolean
	local site, root = ownSite(), rootPart()
	return site ~= nil and root ~= nil and (root.Position - site.middle.Position).Magnitude > 125
end

---------------------------------------------------------------- coins jump out of the pets while they earn
type Piece = { model: Model, from: Vector3, speed: Vector3, born: number }
local pieces: { Piece } = {}
local THROW, GRAVITY = 0.75, 60
local SEEN = 90 -- studs from the camera

local function pay(site: Site)
	local list: { Walker } = {}
	for _, walker in site.walkers do
		table.insert(list, walker)
	end
	local walker = if #list > 0 then list[rng:NextInteger(1, #list)] else nil
	local root = walker and walker.model.PrimaryPart
	if walker and root then
		for i = 1, 2 do
			local angle = rng:NextNumber(0, 2 * math.pi)
			local from = root.Position + Vector3.new(0, walker.radius + 1.5, 0)
			table.insert(pieces, {
				model = Models.create("Coin", CFrame.new(from), { dynamic = true, scale = 0.3, shadow = false, parent = folder }),
				from = from,
				speed = Vector3.new(math.cos(angle) * 6, 17 + i * 3, math.sin(angle) * 6),
				born = os.clock(),
			})
		end
	end
end

local function fly(now: number)
	for i = #pieces, 1, -1 do
		local piece = pieces[i]
		local t = now - piece.born
		if t > THROW then
			piece.model:Destroy()
			table.remove(pieces, i)
		else
			local position = piece.from + piece.speed * t - Vector3.new(0, GRAVITY / 2 * t * t, 0)
			Models.move(piece.model, CFrame.new(position) * CFrame.Angles(t * 9, t * 7 + i, 0))
		end
	end
end

---------------------------------------------------------------- a look at a new pet
local showing = 0
-- The camera turns to a pet for a moment and comes back.
function Yard.show(uid: string)
	local site, camera, root = ownSite(), Workspace.CurrentCamera, rootPart()
	local walker = site and site.walkers[uid]
	if not site or not walker or not camera or not root or player:GetAttribute("Flying") or camera.CameraType ~= Enum.CameraType.Custom then
		return
	elseif (site.middle.Position - root.Position).Magnitude > MOVING then
		return
	end
	showing += 1
	local turn = showing
	local before = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	-- It lands in the middle and looks at the camera, which stands at the side of the rocket.
	walker.x, walker.z, walker.heading, walker.speed = 0, 0, math.rad(60), 0
	walker.born = os.clock() + 0.5
	walker.rest = walker.born + 2.2
	local eye = site.middle * CFrame.Angles(0, math.rad(60), 0) * CFrame.new(3, 6.5, -13)
	Kit.tween(camera, 0.5, { CFrame = CFrame.lookAt(eye.Position, (site.middle * CFrame.new(0, 3.6, 0)).Position) })
	task.wait(0.5 + FALL)
	Sound.play("equip", 0.8)
	task.wait(1.2)
	-- A flight may have taken the camera meanwhile.
	if turn == showing and not player:GetAttribute("Flying") then
		Kit.tween(camera, 0.35, { CFrame = before })
		task.wait(0.36)
		if not player:GetAttribute("Flying") then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
end

---------------------------------------------------------------- every frame
local function update(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	local root = rootPart()
	for _, site in sites do
		if site.drawn and (site.middle.Position - camera.CFrame.Position).Magnitude < MOVING then
			walk(site, now, math.min(dt, 0.1), if root then root.Position else nil)
			-- The next egg to open cannot wait.
			local first, nest = site.eggs[1], site.nest
			if first and nest then
				local shake = if site.own then math.max(0, math.sin(now * 1.6)) ^ 6 * math.sin(now * 38) * 0.16 else 0
				Models.move(first, nest.CFrame * NEST[1] * CFrame.Angles(0, 0, shake))
			end
		end
	end
	fly(now)
end

function Yard.start()
	folder.Parent = Workspace
	local map = Workspace:WaitForChild("Map")
	for _, base in map:WaitForChild("PersonalBases"):GetChildren() do
		local middle, nest = base:FindFirstChild("Yard"), base:FindFirstChild("EggNest")
		if middle and middle:IsA("BasePart") then
			local site: Site = {
				base = base,
				middle = middle.CFrame,
				own = false,
				drawn = false,
				scale = BIG,
				walkers = {},
				nest = if nest and nest:IsA("BasePart") then nest else nil,
				eggs = {},
				eggKey = "",
				hint = nil,
				hintText = nil,
			}
			table.insert(sites, site)
			for _, name in { "Owner", "Pets", "Eggs" } do
				base:GetAttributeChangedSignal(name):Connect(function()
					refresh(site)
				end)
			end
			refresh(site)
		end
	end
	local language = Locale.language()
	State.changed:connect(function(fields)
		if fields.settings and Locale.language() ~= language then
			language = Locale.language()
			for _, site in sites do
				clear(site) -- all letters are written anew
				refresh(site)
			end
		end
		local site = ownSite()
		if site and fields.eggs then
			refresh(site)
		end
	end)
	RunService.PreRender:Connect(update)
	local slow, second = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		slow += dt
		second += dt
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		if slow > 0.5 then
			slow = 0
			for _, site in sites do
				local drawn = site.own or (site.middle.Position - eye).Magnitude < DRAWN + (if site.drawn then 40 else 0)
				if drawn ~= site.drawn then
					site.drawn = drawn
					refresh(site)
				elseif site.own then
					numbers(site)
				end
			end
		end
		if second > 1 then
			second = 0
			local site = ownSite()
			if site and (site.middle.Position - eye).Magnitude < SEEN then
				pay(site)
			end
		end
	end)
end

return Yard
