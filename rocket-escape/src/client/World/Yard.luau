--!strict
-- The yards of all bases as this client sees them: pets on the stands, eggs in the nest, letters above them.
-- BaseService builds the stands and publishes who stands there (attributes Pets, Eggs and Open of a base).
-- On the own base a coin turns over every plate with savings: walking over it collects them.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Eggs = require(Shared.Config.Eggs)
local Enchants = require(Shared.Config.Enchants)
local GameConfig = require(Shared.Config.GameConfig)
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

local TOP = 0.94 -- the surface of a stand
local PLATE = CFrame.new(0, 0.4, -5.4) -- the coin plate in front of a stand
local REACH = 3.2 -- studs from the middle of a plate
local DRAWN, MOVING = 330, 150 -- from how far the pets of other bases are drawn, from how far they move
local FALL = 0.45 -- seconds a new pet falls onto its stand
local ROOM = 5.2 -- the largest radius of an aura on a stand
-- Eggs in the nest, the best one in the middle.
local NEST = {
	CFrame.new(0, 0.55, 0),
	CFrame.new(-1.75, 0.35, -0.5) * CFrame.Angles(0, 0, 0.35),
	CFrame.new(1.75, 0.35, -0.5) * CFrame.Angles(0, 0, -0.35),
	CFrame.new(-1, 0.35, 1.6) * CFrame.Angles(0.35, 0, 0.2),
	CFrame.new(1, 0.35, 1.6) * CFrame.Angles(0.35, 0, -0.2),
}

type Stand = {
	index: number,
	spot: BasePart,
	key: string?, -- "LavaGolem/Fire": what the base publishes
	id: string?,
	enchant: string?,
	model: Model?,
	look: Enchanted.Look?,
	disc: Part?,
	label: BillboardGui?,
	income: TextLabel?,
	coin: Model?,
	saved: BillboardGui?,
	savedText: TextLabel?,
	born: number,
	asked: number,
}
type Site = {
	base: Instance,
	center: Vector3,
	own: boolean,
	drawn: boolean,
	stands: { Stand },
	nest: BasePart?,
	eggs: { Model },
	eggKey: string,
	hint: BillboardGui?,
	hintText: TextLabel?,
}
local sites: { Site } = {}
local folder = Instance.new("Folder")
folder.Name = "Yards"

local function decode(value: any): { [any]: any }
	local ok, list = pcall(function()
		return HttpService:JSONDecode(value)
	end)
	return if ok and type(list) == "table" then list else {}
end

---------------------------------------------------------------- pets
local function clearStand(stand: Stand)
	for _, item in { stand.model, stand.disc, stand.label, stand.coin, stand.saved } :: { any } do
		item:Destroy()
	end
	if stand.look then
		stand.look.destroy()
	end
	stand.key, stand.id, stand.enchant, stand.look = nil, nil, nil, nil
	stand.model, stand.disc, stand.label, stand.income = nil, nil, nil, nil
	stand.coin, stand.saved, stand.savedText = nil, nil, nil
end

local function place(stand: Stand, t: number): CFrame
	local motion = PetFollow.motion(stand.id or "")
	local fall = math.max(0, 1 - (t - stand.born) / FALL)
	return stand.spot.CFrame * CFrame.new(0, TOP + motion.y * 0.5 + 9 * fall * fall, 0) * motion.move(t + stand.index * 1.7, 5)
end

local function fillStand(stand: Stand, key: string, own: boolean, again: boolean)
	local id, enchantId = Enchants.split(key)
	local pet = Pets.ById[id]
	local info = Models.info(id)
	if not pet or not info then
		return
	end
	stand.key, stand.id, stand.enchant = key, id, enchantId
	stand.born = if again then 0 else os.clock()
	local model = Models.create(id, place(stand, os.clock()), { dynamic = true, parent = folder })
	stand.model = model
	if enchantId then
		stand.look = Enchanted.dress(enchantId, model, info.size, ROOM, folder)
	end
	local color = Rarity.Color[pet.rarity]
	local disc = Instance.new("Part")
	disc.Name = "RarityDisc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.12, 4.2, 4.2)
	disc.CFrame = stand.spot.CFrame * CFrame.new(0, TOP, 0) * CFrame.Angles(0, 0, math.rad(90))
	disc.Color = color
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.25
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Parent = folder
	stand.disc = disc

	local height = TOP + PetFollow.motion(id).y * 0.5 + info.size.Y + 1.9
	-- Name, rarity, enchantment, income.
	local enchant = Enchants.ById[enchantId or ""]
	local tall = if enchant then 3.6 else 2.7
	local label = Sign.new(stand.spot, "Pet" .. stand.index, 8.4, tall, 48, Vector3.new(0, height + (tall - 2.7) / 2, 0))
	Sign.line(label, 0, 1.13 / tall, Theme.White, true).Text = Locale.pick(pet.name)
	Sign.line(label, 1.13 / tall, 0.7 / tall, Parts.rarityColor(pet.rarity)).Text = Locale.t("rarity" .. pet.rarity)
	if enchant then
		Sign.line(label, 1.83 / tall, 0.9 / tall, Parts.enchantColor(enchant), true).Text = Parts.enchant(enchant)
	end
	stand.income = Sign.line(label, 1 - 0.87 / tall, 0.87 / tall, Theme.Coin, true)
	stand.label = label
	if own then
		local at = (stand.spot.CFrame * PLATE).Position - stand.spot.Position
		local saved = Sign.new(stand.spot, "Coins" .. stand.index, 5, 1.35, 60, at + Vector3.new(0, 3.5, 0))
		stand.savedText = Sign.line(saved, 0, 1, Theme.Yellow, true)
		stand.saved = saved
		stand.coin = Models.create("Coin", CFrame.new(0, -500, 0), { dynamic = true, scale = 0.42, shadow = false, parent = folder })
	end
end

-- Income of a pet and the savings of the own stands. The base publishes only the pets, so the
-- income of guests is not known exactly: their labels show what the pet earns without upgrades.
local function numbers(site: Site)
	local data = State.data
	local now = Income.now()
	for _, stand in site.stands do
		local pet = Pets.ById[stand.id or ""]
		if pet and stand.income then
			local entry = if site.own then data.stands[tostring(stand.index)] else nil
			local rate = if entry then Income.rate(data, entry) else pet.income * Enchants.factor(stand.enchant)
			stand.income.Text = Locale.t("perSecond", Format.number(rate))
			local saved = if entry then math.floor(Income.saved(data, entry, now)) else 0
			if stand.savedText then
				stand.savedText.Text = if saved > 0 then Format.number(saved) else ""
			end
		end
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
local function refresh(site: Site)
	local base = site.base
	local own = base:GetAttribute("Owner") == player.UserId
	if own ~= site.own then
		site.own = own
		for _, stand in site.stands do
			clearStand(stand)
		end
		if site.hint then
			site.hint:Destroy()
			site.hint, site.hintText = nil, nil
		end
	end
	local open = base:GetAttribute("Open")
	local value = base:GetAttribute("Pets")
	local pets = if site.drawn and type(value) == "string" then decode(value) else {}
	for _, stand in site.stands do
		local key = pets[tostring(stand.index)]
		if key ~= stand.key then
			-- A new enchantment: the pet is already standing there, it does not fall down again.
			local again = type(key) == "string" and stand.id == Enchants.split(key)
			clearStand(stand)
			if type(key) == "string" then
				fillStand(stand, key, own, again)
			end
		end
		-- Only the owner chooses pets; a closed place leads to the window of the base.
		local prompt = stand.spot:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			local closed = stand.index > (if type(open) == "number" then open else 0)
			prompt.Enabled = own
			prompt:SetAttribute("en", if closed then "Unlock" else "Choose a pet")
			prompt:SetAttribute("ru", if closed then "Открыть место" else "Выбрать питомца")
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

-- true when the place of the own yard still has to be opened
function Yard.closed(slot: string): boolean
	local site = ownSite()
	local open = site and site.base:GetAttribute("Open")
	return (tonumber(slot) or 0) > (if type(open) == "number" then open else GameConfig.STANDS)
end

-- true when the player is not on the own base
function Yard.away(): boolean
	local site, character = ownSite(), player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return site ~= nil and root ~= nil and root:IsA("BasePart") and (root.Position - site.center).Magnitude > 125
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

---------------------------------------------------------------- collecting
type Piece = { model: Model, from: Vector3, speed: Vector3, born: number }
local pieces: { Piece } = {}
local THROW, GRAVITY = 0.75, 60

-- "+120" rises from the plate and coins jump out of it.
local function burst(at: Vector3, spot: BasePart, coins: number)
	local gui = Sign.new(spot, "Collected", 7, 2, 120, at - spot.Position + Vector3.new(0, 4, 0))
	Sign.line(gui, 0, 1, Theme.Yellow, true).Text = "+" .. Format.number(coins)
	Kit.tween(gui, 0.8, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + Vector3.new(0, 4, 0) })
	task.delay(0.8, function()
		gui:Destroy()
	end)
	for i = 1, 7 do
		local angle = i / 7 * 2 * math.pi
		table.insert(pieces, {
			model = Models.create("Coin", CFrame.new(at), { dynamic = true, scale = 0.3, shadow = false, parent = folder }),
			from = at,
			speed = Vector3.new(math.cos(angle) * 7, 20 + (i % 3) * 3, math.sin(angle) * 7),
			born = os.clock(),
		})
	end
end

local function collect(root: BasePart, site: Site)
	local now = os.clock()
	for _, stand in site.stands do
		local entry = State.data.stands[tostring(stand.index)]
		if entry and stand.id and stand.asked < now then
			local at = (stand.spot.CFrame * PLATE).Position
			local offset = root.Position - at
			if Vector2.new(offset.X, offset.Z).Magnitude < REACH and math.abs(offset.Y) < 8 and Income.saved(State.data, entry, Income.now()) >= 1 then
				stand.asked = now + 0.8
				task.spawn(function()
					local ok, coins = State.request("collect", tostring(stand.index))
					if ok then
						Sound.play("coin")
						burst(at, stand.spot, coins)
					end
				end)
			end
		end
	end
end

---------------------------------------------------------------- a look at a new pet
local showing = 0
-- The camera turns to a stand for a moment and comes back.
function Yard.show(slot: string)
	local site, camera, root = ownSite(), Workspace.CurrentCamera, rootPart()
	local stand = site and site.stands[tonumber(slot) or 0]
	if not stand or not camera or not root or player:GetAttribute("Flying") or camera.CameraType ~= Enum.CameraType.Custom then
		return
	elseif (stand.spot.Position - root.Position).Magnitude > MOVING then
		return
	end
	showing += 1
	local turn = showing
	local before = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	stand.born = os.clock() + 0.5
	-- Close, between the neighbours: farther away the launch tower and the tanks are in front of the first row.
	-- Every fourth stand is at the fence, there the camera comes from the other side.
	local side = if stand.index % 4 == 0 then -6 else 6
	local goal = CFrame.lookAt((stand.spot.CFrame * CFrame.new(side, 7.5, -10.5)).Position, (stand.spot.CFrame * CFrame.new(0, 4.6, 0)).Position)
	Kit.tween(camera, 0.5, { CFrame = goal })
	task.wait(0.5 + FALL)
	Sound.play("equip", 0.8)
	task.wait(1.1)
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
local function update()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	for _, site in sites do
		if site.drawn and (site.center - camera.CFrame.Position).Magnitude < MOVING then
			for _, stand in site.stands do
				if stand.model then
					Models.move(stand.model, place(stand, now))
				end
				if stand.look then
					stand.look.move(stand.spot.CFrame * CFrame.new(0, TOP, 0), now)
				end
				if stand.coin and stand.savedText then
					local visible = stand.savedText.Text ~= ""
					local lift = 1.9 + math.sin(now * 2.4 + stand.index) * 0.25
					Models.move(stand.coin, if visible then stand.spot.CFrame * PLATE * CFrame.new(0, lift, 0) * CFrame.Angles(0, now * 2.2, 0) else CFrame.new(0, -500, 0))
				end
			end
			-- The next egg to open cannot wait.
			local first, nest = site.eggs[1], site.nest
			if first and nest then
				local shake = if site.own then math.max(0, math.sin(now * 1.6)) ^ 6 * math.sin(now * 38) * 0.16 else 0
				Models.move(first, nest.CFrame * NEST[1] * CFrame.Angles(0, 0, shake))
			end
		end
	end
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

function Yard.start()
	folder.Parent = Workspace
	local map = Workspace:WaitForChild("Map")
	for _, base in map:WaitForChild("PersonalBases"):GetChildren() do
		local center, stands, nest = base:FindFirstChild("Yard"), base:FindFirstChild("Stands"), base:FindFirstChild("EggNest")
		if center and center:IsA("BasePart") and stands then
			local site: Site = {
				base = base,
				center = center.Position,
				own = false,
				drawn = false,
				stands = {},
				nest = if nest and nest:IsA("BasePart") then nest else nil,
				eggs = {},
				eggKey = "",
				hint = nil,
				hintText = nil,
			}
			for i = 1, GameConfig.STANDS do
				local spot = stands:FindFirstChild(tostring(i))
				if spot and spot:IsA("BasePart") then
					table.insert(site.stands, {
						index = i,
						spot = spot,
						key = nil,
						id = nil,
						enchant = nil,
						model = nil,
						look = nil,
						disc = nil,
						label = nil,
						income = nil,
						coin = nil,
						saved = nil,
						savedText = nil,
						born = 0,
						asked = 0,
					})
				end
			end
			table.insert(sites, site)
			for _, name in { "Owner", "Pets", "Eggs", "Open" } do
				base:GetAttributeChangedSignal(name):Connect(function()
					refresh(site)
				end)
			end
			refresh(site)
		end
	end
	local language = Locale.language()
	State.changed:connect(function()
		-- Another language: all letters are written anew.
		local anew = Locale.language() ~= language
		language = Locale.language()
		for _, site in sites do
			if anew then
				for _, stand in site.stands do
					clearStand(stand)
				end
			end
			if anew or site.own then
				refresh(site)
			end
		end
	end)
	RunService.PreRender:Connect(update)
	local quick, slow = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		quick += dt
		slow += dt
		if quick > 0.12 then
			quick = 0
			local root, site = rootPart(), ownSite()
			if root and site and State.data and not player:GetAttribute("Flying") then
				collect(root, site)
			end
		end
		if slow > 0.5 then
			slow = 0
			local camera = Workspace.CurrentCamera
			for _, site in sites do
				local distance = if camera then (site.center - camera.CFrame.Position).Magnitude else 0
				local drawn = site.own or distance < DRAWN + (if site.drawn then 40 else 0)
				if drawn ~= site.drawn then
					site.drawn = drawn
					refresh(site)
				elseif site.own then
					numbers(site)
				end
			end
		end
	end)
end

return Yard
