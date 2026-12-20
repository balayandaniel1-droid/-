--!strict
-- StarterPlayer/StarterPlayerScripts/TowerPlacement  (LocalScript)
--
-- Клавиша 1 или кнопка внизу экрана → режим установки (полупрозрачный «призрак» башни
-- следует за мышкой) → клик по земле → запрос серверу через RemoteEvent.
-- Клиент только ПРОСИТ поставить башню: деньги и место проверяет сервер (TowerManager).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local TowerConfig = require(ReplicatedStorage:WaitForChild("TowerConfig"))
local towerTemplates = ReplicatedStorage:WaitForChild("Towers")
-- Remotes и PlaceTower создаёт сервер (TowerManager) при старте, поэтому ждём
local placeTowerEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaceTower") :: RemoteEvent

local player = Players.LocalPlayer

local TOWER_NAME = "BasicTower"
local stats = TowerConfig.Towers[TOWER_NAME]
assert(stats, `TowerConfig: нет башни {TOWER_NAME}`)
local BUTTON_TEXT = `[1] {TOWER_NAME}: {stats.Cost}$`

--------------------------------------------------------------------------------
-- Интерфейс создаём из кода: руками в StarterGui ничего делать не нужно
--------------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "TowerUI"
gui.ResetOnSpawn = false -- не пересоздавать интерфейс после смерти персонажа

local button = Instance.new("TextButton")
button.Name = "PlaceButton"
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -20)
button.Size = UDim2.fromOffset(240, 50)
button.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
button.TextColor3 = Color3.new(1, 1, 1)
button.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
button.TextSize = 22
button.Text = BUTTON_TEXT
button.Parent = gui

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.AnchorPoint = Vector2.new(0.5, 1)
statusLabel.Position = UDim2.new(0.5, 0, 1, -80)
statusLabel.Size = UDim2.fromOffset(500, 30)
statusLabel.BackgroundTransparency = 1
statusLabel.FontFace = Font.fromEnum(Enum.Font.BuilderSansBold)
statusLabel.TextSize = 22
statusLabel.TextStrokeTransparency = 0.4
statusLabel.Text = ""
statusLabel.Parent = gui

gui.Parent = player:WaitForChild("PlayerGui")

local statusVersion = 0
local function showStatus(text: string, isGood: boolean)
	statusVersion += 1
	local myVersion = statusVersion
	statusLabel.Text = text
	statusLabel.TextColor3 = if isGood then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 110, 110)
	task.delay(2, function()
		if statusVersion == myVersion then -- не стираем более новое сообщение
			statusLabel.Text = ""
		end
	end)
end

local function getCash(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = if leaderstats then leaderstats:FindFirstChild("Cash") else nil
	return if cash and cash:IsA("IntValue") then cash.Value else 0
end

--------------------------------------------------------------------------------
-- Луч из камеры в мир
--------------------------------------------------------------------------------

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude

-- Точка, куда «смотрит» луч: свой персонаж и враги лучу не мешают
local function raycastGround(ray: Ray): Vector3?
	local ignore: { Instance } = {}
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(ignore, enemies)
	end
	raycastParams.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
	return if result then result.Position else nil
end

-- Насколько pivot выше низа объекта (та же формула, что на сервере)
local function getPivotHeight(object: PVInstance): number
	if object:IsA("BasePart") then
		return object.Size.Y / 2
	elseif object:IsA("Model") then
		local boxCFrame, boxSize = object:GetBoundingBox()
		return object:GetPivot().Position.Y - (boxCFrame.Position.Y - boxSize.Y / 2)
	end
	return 0
end

--------------------------------------------------------------------------------
-- Режим установки
--------------------------------------------------------------------------------

local placing = false
local ghost: PVInstance? = nil
local ghostHeight = 0
local followConnection: RBXScriptConnection? = nil

-- Двигаем призрак под курсор (GetMouseLocation считается вместе с верхней панелью → ViewportPointToRay)
local function updateGhost()
	local camera = workspace.CurrentCamera
	if not ghost or not camera then
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local ground = raycastGround(camera:ViewportPointToRay(mouse.X, mouse.Y))
	if ground then
		ghost:PivotTo(CFrame.new(ground + Vector3.yAxis * ghostHeight))
	end
end

local function stopPlacing()
	placing = false
	if followConnection then
		followConnection:Disconnect()
		followConnection = nil
	end
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
	button.Text = BUTTON_TEXT
end

local function startPlacing()
	local cash = getCash()
	if cash < stats.Cost then
		showStatus(`Нужно {stats.Cost}$, у тебя {cash}$`, false)
		return
	end
	local template = towerTemplates:FindFirstChild(TOWER_NAME)
	if not (template and (template:IsA("BasePart") or template:IsA("Model"))) then
		showStatus(`Нет шаблона ReplicatedStorage.Towers.{TOWER_NAME}`, false)
		return
	end
	local newGhost = (template :: PVInstance):Clone()
	if not newGhost then -- Archivable = false
		showStatus(`Шаблон {TOWER_NAME} нельзя клонировать (Archivable)`, false)
		return
	end

	local parts = newGhost:GetDescendants()
	table.insert(parts, newGhost)
	for _, part in parts do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false -- луч мыши проходит сквозь призрак
			part.CanTouch = false
			part.Transparency = math.max(part.Transparency, 0.5)
		end
	end

	ghost = newGhost
	ghostHeight = getPivotHeight(newGhost)
	updateGhost()
	newGhost.Parent = workspace -- создан на клиенте → виден только этому игроку

	placing = true
	button.Text = "[1] Отмена"
	followConnection = RunService.RenderStepped:Connect(updateGhost)
end

local function togglePlacing()
	if placing then
		stopPlacing()
	else
		startPlacing()
	end
end

-- Клик/тап: input.Position считается БЕЗ верхней панели → ScreenPointToRay
local function placeAt(screenPosition: Vector3)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local ground = raycastGround(camera:ScreenPointToRay(screenPosition.X, screenPosition.Y))
	stopPlacing()
	if ground then
		placeTowerEvent:FireServer(TOWER_NAME, ground)
	else
		showStatus("Кликни по земле", false)
	end
end

--------------------------------------------------------------------------------
-- Ввод и ответы сервера
--------------------------------------------------------------------------------

button.Activated:Connect(togglePlacing)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
	if gameProcessedEvent then
		return -- игрок пишет в чат или нажал на кнопку интерфейса
	end
	if input.KeyCode == Enum.KeyCode.One then
		togglePlacing()
	elseif
		placing
		and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch)
	then
		placeAt(input.Position)
	end
end)

placeTowerEvent.OnClientEvent:Connect(function(ok: boolean, message: string)
	showStatus(message, ok)
end)
