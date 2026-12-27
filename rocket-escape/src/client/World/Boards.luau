--!strict
-- Screens and signs of the map: leaderboards, base signs, stats panel, rockets on the pads, portal.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Format = require(ReplicatedStorage.Shared.Format)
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

local function surface(part: BasePart, name: string): Frame
	local gui = Kit.new("SurfaceGui", {
		Name = name,
		Adornee = part,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 32,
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
				local frame = surface(part, "Board" .. board.id)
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

---------------------------------------------------------------- bases
type Site = { base: Instance, title: TextLabel, sub: TextLabel, rocket: Model?, rocketId: string? }
local sites: { Site } = {}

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
			site.rocket = Models.create(rocket, pad.CFrame, { parent = Workspace:FindFirstChild("Visuals") or Workspace })
		end
	end
end

local function refreshSites()
	for _, site in sites do
		refreshSite(site)
	end
end

local function bases()
	local map = Workspace:WaitForChild("Map")
	for _, base in map:WaitForChild("PersonalBases"):GetChildren() do
		local sign = base:FindFirstChild("Sign")
		if sign and sign:IsA("BasePart") then
			local gui = Kit.new("BillboardGui", {
				Name = "Sign" .. base.Name,
				Adornee = sign,
				Size = UDim2.new(26, 0, 7, 0),
				MaxDistance = 520,
				LightInfluence = 0,
				ResetOnSpawn = false,
				Parent = player:WaitForChild("PlayerGui"),
			})
			local title = Kit.text(
				"",
				10,
				{ Size = UDim2.fromScale(1, 0.62), TextScaled = true, TextXAlignment = CENTER, FontFace = Theme.FontHeavy, TextColor3 = Theme.White, outline = 2, Parent = gui }
			)
			local sub = Kit.text("", 10, {
				Position = UDim2.fromScale(0, 0.62),
				Size = UDim2.fromScale(1, 0.38),
				TextScaled = true,
				TextXAlignment = CENTER,
				TextColor3 = Theme.Sky,
				outline = 1.5,
				Parent = gui,
			})
			local site: Site = { base = base, title = title, sub = sub, rocket = nil, rocketId = nil }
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
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function()
		task.wait()
		refreshSites()
	end)
	for _, owner in Players:GetPlayers() do
		watch(owner)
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
		for _, site in sites do
			if ownerOf(site.base) == player then
				local part = site.base:FindFirstChild("StatsSurface")
				if part and part:IsA("BasePart") then
					local frame = surface(part, "StatsPanel")
					statsGui = frame
					statsTitle = Kit.text(
						"",
						34,
						{ Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -36, 0, 44), TextColor3 = Theme.Gold, FontFace = Theme.FontHeavy, Parent = frame }
					)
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
		end
	end
	if statsTitle then
		statsTitle.Text = Locale.t("statsTitle")
	end
	local rockets = 0
	for _ in data.rockets do
		rockets += 1
	end
	local Stats = require(ReplicatedStorage.Shared.Stats)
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
local function portal()
	local discs: { Part } = {}
	for _, spot in CollectionService:GetTagged("PortalSurface") do
		if spot:IsA("BasePart") then
			for i = 1, 3 do
				local disc = Instance.new("Part")
				disc.Name = "PortalDisc"
				disc.Shape = Enum.PartType.Cylinder
				disc.Size = Vector3.new(0.3, 21 - i * 5, 21 - i * 5)
				disc.CFrame = spot.CFrame * CFrame.new(0, -0.6, -0.25 * i) * CFrame.Angles(0, math.rad(90), 0)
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
				local size = 21 - i * 5 + math.sin(os.clock() * 3 + i) * 1.2
				disc.Size = Vector3.new(0.3, size, size)
			end
		end
	end)
end

function Boards.start()
	leaderboards()
	bases()
	portal()
	statsPanel()
	State.changed:connect(function(fields)
		statsPanel()
		if fields.settings then
			fillBoards()
			refreshSites()
		end
	end)
end

return Boards
