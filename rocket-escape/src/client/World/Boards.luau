--!strict
-- Screens and signs of the map: leaderboards, base signs, stats panel, rockets on the pads and in the hangar, portal.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Format)
local Rockets = require(Shared.Config.Rockets)
local Stats = require(Shared.Stats)
local Client = script.Parent.Parent
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Models = require(Client.Core.Models)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Leaderboard = require(Client.UI.Windows.Leaderboard)

local player = Players.LocalPlayer
local Boards = {}
local CENTER = Enum.TextXAlignment.Center

local function surface(part: BasePart, name: string, density: number): Frame
	local gui = Kit.new("SurfaceGui", {
		Name = name,
		Adornee = part,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = density,
		LightInfluence = 0,
		ResetOnSpawn = false,
		MaxDistance = 220,
		Parent = player:WaitForChild("PlayerGui"),
	})
	return Kit.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, Parent = gui })
end

---------------------------------------------------------------- leaderboards
local screens: { { board: any, frame: Frame, rows: Frame, title: TextLabel } } = {}
local function fillBoards()
	for _, screen in screens do
		screen.title.Text = Locale.t(screen.board.text)
		for _, child in screen.rows:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for place, entry in Leaderboard.tables[screen.board.id] or {} do
			if place > 10 then
				break
			end
			local row = Kit.frame({
				Name = "Row" .. place,
				Size = UDim2.new(1, 0, 0.1, -4),
				BackgroundColor3 = if place % 2 == 0 then Kit.tint(Theme.Ink, 0.08) else Kit.tint(Theme.Ink, 0.14),
				corner = 6,
				LayoutOrder = place,
				Parent = screen.rows,
			})
			Kit.text(
				`{place}`,
				26,
				{ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 44, 1, 0), TextColor3 = Leaderboard.medal(place), FontFace = Theme.FontHeavy, Parent = row }
			)
			Kit.text(
				entry.name,
				24,
				{ Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -290, 1, 0), TextColor3 = Theme.White, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row }
			)
			Kit.text(Leaderboard.value(screen.board.id, entry.value), 24, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 0),
				Size = UDim2.new(0, 220, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = Theme.Gold,
				Parent = row,
			})
		end
	end
end

local function leaderboards()
	for _, part in CollectionService:GetTagged("Leaderboard") do
		for _, board in Leaderboard.list do
			if part:IsA("BasePart") and part:GetAttribute("Board") == board.id then
				local frame = surface(part, "Board" .. board.id, 38)
				local head = Kit.frame({ Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = Theme.Blue, Parent = frame })
				Kit.icon(board.icon, { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(12, 3), Parent = head })
				local title =
					Kit.text("", 38, { Position = UDim2.fromOffset(88, 0), Size = UDim2.new(1, -100, 1, 0), TextColor3 = Theme.White, FontFace = Theme.FontHeavy, Parent = head })
				local rows = Kit.frame({ Position = UDim2.fromOffset(14, 82), Size = UDim2.new(1, -28, 1, -92), Parent = frame }, { Kit.list(false, 4) })
				table.insert(screens, { board = board, frame = frame, rows = rows, title = title })
			end
		end
	end
	State.on("boards", function(tables)
		Leaderboard.tables = tables
		fillBoards()
		if Kit.openWindow() == "Leaderboard" then
			Kit.refresh()
		end
	end)
	task.spawn(function()
		local ok, tables = State.request("boards")
		if ok then
			Leaderboard.tables = tables
			fillBoards()
		end
	end)
end

---------------------------------------------------------------- signs in the air
local function billboard(part: BasePart, name: string, width: number, height: number, distance: number): BillboardGui
	return Kit.new("BillboardGui", {
		Name = name,
		Adornee = part,
		Size = UDim2.new(width, 0, height, 0),
		MaxDistance = distance,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
end

-- One line of a sign; top and height are shares of the sign.
local function line(parent: Instance, top: number, height: number, color: Color3, heavy: boolean?): TextLabel
	return Kit.text("", 10, {
		Position = UDim2.fromScale(0, top),
		Size = UDim2.fromScale(1, height),
		TextScaled = true,
		TextXAlignment = CENTER,
		FontFace = if heavy then Theme.FontHeavy else nil,
		TextColor3 = color,
		outline = if heavy then 2 else 1.5,
		Parent = parent,
	})
end

---------------------------------------------------------------- bases
type Site = { base: Instance, title: TextLabel, sub: TextLabel, rocket: Model?, rocketId: string? }
local sites: { Site } = {}

local function visuals(): Instance
	return Workspace:FindFirstChild("Visuals") or Workspace
end

local function ownerOf(base: Instance): Player?
	local id = base:GetAttribute("Owner")
	return if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
end

local function refreshSite(site: Site)
	local base = site.base
	local owner = ownerOf(base)
	local name = base:GetAttribute("OwnerName")
	site.title.Text = if owner == player then Locale.t("myBase") elseif name then tostring(name) else Locale.t("freeBase")
	site.title.TextColor3 = if owner == player then Theme.Gold else Theme.White
	site.sub.Text = if owner then Locale.t("baseLevel", base:GetAttribute("Level") or 1) else ""
	-- The owner's rocket stands on the pad while it is not flying.
	local rocket = if owner and not owner:GetAttribute("Flying") then owner:GetAttribute("Rocket") else nil
	if rocket ~= site.rocketId then
		if site.rocket then
			site.rocket:Destroy()
			site.rocket = nil
		end
		site.rocketId = rocket :: any
		local pad = base:FindFirstChild("Pad")
		if type(rocket) == "string" and Models.exists(rocket) and pad and pad:IsA("BasePart") then
			site.rocket = Models.create(rocket, pad.CFrame, { parent = visuals() })
		end
	end
end

-- On other planets the own rocket waits on the landing pad.
local parked: Model? = nil
local parkedKey = ""
local function park()
	local world = tostring(player:GetAttribute("World") or "Earth")
	local rocket = player:GetAttribute("Rocket")
	local map = Workspace:FindFirstChild("Map")
	local worlds = map and map:FindFirstChild("Worlds")
	local place = worlds and worlds:FindFirstChild(world)
	local pads = place and place:FindFirstChild("Pads")
	local pad = pads and pads:FindFirstChild("Pad1")
	local visible = pad ~= nil and type(rocket) == "string" and Models.exists(rocket) and not player:GetAttribute("Flying")
	local key = if visible then `{world} {rocket}` else ""
	if key ~= parkedKey then
		parkedKey = key
		if parked then
			parked:Destroy()
			parked = nil
		end
		if visible and pad and pad:IsA("BasePart") then
			parked = Models.create(rocket :: string, pad.CFrame, { parent = visuals() })
		end
	end
end

local function refreshSites()
	for _, site in sites do
		refreshSite(site)
	end
	park()
end

local function bases()
	local map = Workspace:WaitForChild("Map")
	for _, base in map:WaitForChild("PersonalBases"):GetChildren() do
		local sign = base:FindFirstChild("Sign")
		if sign and sign:IsA("BasePart") then
			local gui = billboard(sign, "Sign" .. base.Name, 26, 7, 520)
			local site: Site = { base = base, title = line(gui, 0, 0.62, Theme.White, true), sub = line(gui, 0.62, 0.38, Theme.Sky), rocket = nil, rocketId = nil }
			table.insert(sites, site)
			for _, name in { "Owner", "OwnerName", "Level" } do
				base:GetAttributeChangedSignal(name):Connect(function()
					refreshSite(site)
				end)
			end
		end
	end
	local function watch(owner: Player)
		owner:GetAttributeChangedSignal("Rocket"):Connect(refreshSites)
		owner:GetAttributeChangedSignal("Flying"):Connect(refreshSites)
		refreshSites()
	end
	player:GetAttributeChangedSignal("World"):Connect(park)
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function()
		task.wait()
		refreshSites()
	end)
	for _, owner in Players:GetPlayers() do
		watch(owner)
	end
end

local function ownBase(): Instance?
	for _, site in sites do
		if ownerOf(site.base) == player then
			return site.base
		end
	end
	return nil
end

---------------------------------------------------------------- hangar: the rocket the player saves for
local GOAL_HEIGHT, GOAL_WIDTH = 13, 15 -- what fits into the hangar
type Goal = { spot: BasePart, title: TextLabel, name: TextLabel, price: TextLabel, model: Model?, id: string? }
local goal: Goal? = nil

local function hangar()
	local data = State.data
	local base = ownBase()
	if not data or not base then
		return
	end
	if not goal then
		local spot = base:FindFirstChild("HangarRocket")
		if not spot or not spot:IsA("BasePart") then
			return
		end
		local plate = Instance.new("Part")
		plate.Name = "HangarSign"
		plate.Size = Vector3.one
		plate.CFrame = spot.CFrame * CFrame.new(0, 15.5, -17)
		plate.Transparency = 1
		plate.Anchored = true
		plate.CanCollide = false
		plate.CanQuery = false
		plate.CanTouch = false
		plate.Parent = visuals()
		local gui = billboard(plate, "HangarSign", 17, 6.6, 130)
		goal = {
			spot = spot,
			title = line(gui, 0, 0.27, Theme.White),
			name = line(gui, 0.27, 0.42, Theme.White, true),
			price = line(gui, 0.7, 0.3, Theme.Gold),
			model = nil,
			id = nil,
		}
	end
	local show = goal :: Goal
	local target: Rockets.Rocket? = nil
	for _, rocket in Rockets.List do
		if not data.rockets[rocket.id] then
			target = rocket
			break
		end
	end
	local rocket = target or Rockets.List[#Rockets.List]
	show.title.Text = Locale.t(if target then "nextRocket" else "allRockets")
	show.name.Text = rocket.name
	show.price.Text = if target then Locale.t(if rocket.currency == "gems" then "priceGems" else "priceCoins", Format.number(rocket.price)) else ""
	if show.id ~= rocket.id then
		show.id = rocket.id
		if show.model then
			show.model:Destroy()
		end
		local info = Models.info(rocket.id)
		local size = if info then info.size else Vector3.new(10, 20, 10)
		show.model = Models.create(rocket.id, show.spot.CFrame, { scale = math.min(GOAL_HEIGHT / size.Y, GOAL_WIDTH / size.X), parent = visuals() })
	end
end

-- The big rocket of the spaceport: what the whole game leads to.
local function dream()
	local map = Workspace:WaitForChild("Map")
	local port = map:FindFirstChild("SharedSpaceport")
	local spot = port and port:FindFirstChild("DreamSign")
	if spot and spot:IsA("BasePart") then
		local rocket = Rockets.List[#Rockets.List]
		local gui = billboard(spot, "DreamSign", 30, 8, 420)
		line(gui, 0, 0.6, Theme.Gold, true).Text = rocket.name
		local sub = line(gui, 0.62, 0.36, Theme.White)
		local function refresh()
			sub.Text = Locale.t("dreamRocket")
		end
		refresh()
		State.changed:connect(function(fields)
			if fields.settings then
				refresh()
			end
		end)
	end
end

-- Panel with the owner's own numbers, on the player's base only.
local statsRows: { { key: string, value: TextLabel, label: TextLabel } } = {}
local statsTitle: TextLabel? = nil
local statsGui: Frame? = nil
local function statsPanel()
	local data = State.data
	if not data then
		return
	end
	if not statsGui then
		local base = ownBase()
		local part = base and base:FindFirstChild("StatsSurface")
		if part and part:IsA("BasePart") then
			local frame = surface(part, "StatsPanel", 36)
			statsGui = frame
			statsTitle =
				Kit.text("", 34, { Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -36, 0, 44), TextColor3 = Theme.Gold, FontFace = Theme.FontHeavy, Parent = frame })
			for i, key in { "launches", "best", "total", "rockets", "multiplier" } do
				local y = 60 + (i - 1) * 42
				statsRows[i] = {
					key = key,
					label = Kit.text("", 24, { Position = UDim2.fromOffset(18, y), Size = UDim2.new(0.6, -18, 0, 36), TextColor3 = Theme.White, Parent = frame }),
					value = Kit.text("", 24, {
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -18, 0, y),
						Size = UDim2.new(0.4, 0, 0, 36),
						TextXAlignment = Enum.TextXAlignment.Right,
						TextColor3 = Theme.Sky,
						Parent = frame,
					}),
				}
			end
		end
	end
	if statsTitle then
		statsTitle.Text = Locale.t("statsTitle")
	end
	local rockets = 0
	for _ in data.rockets do
		rockets += 1
	end
	local values: { [string]: string } = {
		launches = Format.number(data.stats.launches),
		best = Format.distance(data.stats.bestDistance),
		total = Format.distance(data.stats.totalDistance),
		rockets = `{rockets} / 15`,
		multiplier = Format.multiplier(Stats.coinMultiplier(data)),
	}
	for _, row in statsRows do
		row.label.Text = Locale.t("stats_" .. row.key)
		row.value.Text = values[row.key]
	end
end

---------------------------------------------------------------- portal
local PORTAL = 22 -- the ring of the gate is 19 studs wide inside
local function portal()
	local discs: { Part } = {}
	for _, spot in CollectionService:GetTagged("PortalSurface") do
		if spot:IsA("BasePart") then
			for i = 1, 3 do
				local disc = Instance.new("Part")
				disc.Name = "PortalDisc"
				disc.Shape = Enum.PartType.Cylinder
				disc.Size = Vector3.new(0.3, PORTAL - i * 4, PORTAL - i * 4)
				disc.CFrame = spot.CFrame * CFrame.new(0, 0, 0.6 - 0.3 * i) * CFrame.Angles(0, math.rad(90), 0)
				disc.Color = ({ Theme.Violet, Color3.fromHex("FF6FD0"), Theme.Sky })[i]
				disc.Material = Enum.Material.Neon
				disc.Anchored = true
				disc.CanCollide = false
				disc.CanTouch = false
				disc.CanQuery = false
				table.insert(discs, disc)
			end
			local function refresh()
				local open = Workspace:GetAttribute("EventId") == "GalaxyPortal"
				for _, disc in discs do
					disc.Parent = if open then Workspace else nil
				end
				local prompt = spot:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					prompt.Enabled = open
				end
			end
			Workspace:GetAttributeChangedSignal("EventId"):Connect(refresh)
			refresh()
		end
	end
	RunService.PreRender:Connect(function()
		for i, disc in discs do
			if disc.Parent then
				local size = PORTAL - i * 4 + math.sin(os.clock() * 3 + i) * 1.2
				disc.Size = Vector3.new(0.3, size, size)
			end
		end
	end)
end

function Boards.start()
	leaderboards()
	bases()
	portal()
	dream()
	statsPanel()
	hangar()
	State.changed:connect(function(fields)
		statsPanel()
		hangar()
		if fields.settings then
			fillBoards()
			refreshSites()
		end
	end)
end

return Boards
