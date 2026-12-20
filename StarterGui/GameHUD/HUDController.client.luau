--!strict
-- StarterGui/GameHUD/HUDController  (LocalScript — лежит прямо внутри ScreenGui GameHUD)
--
-- Обновляет WaveLabel, BaseHpLabel и CashLabel, показывает GameOverFrame после проигрыша
-- и по RestartButton просит сервер начать заново. HUD ничего не решает сам: только
-- показывает то, что сервер уже реплицировал:
--   • атрибуты Workspace "Wave", "GameState", "MaxBaseHealth" (ставит WaveManager);
--   • Workspace.BaseHealth (IntValue) — HP базы;
--   • Player.leaderstats.Cash (IntValue) — создаёт Economy.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local gui = script.Parent
local player = Players.LocalPlayer

-- Элементы ищем по имени в любом месте GameHUD: имя верхнего Frame не важно
local function findGui(name: string, className: string): Instance
	local found = gui:FindFirstChild(name, true)
	if found and found:IsA(className) then
		return found
	end
	error(`[HUD] В GameHUD нет {className} с именем {name}: проверь имена в StarterGui.GameHUD`)
end

local waveLabel = findGui("WaveLabel", "TextLabel") :: TextLabel
local baseHpLabel = findGui("BaseHpLabel", "TextLabel") :: TextLabel
local cashLabel = findGui("CashLabel", "TextLabel") :: TextLabel
local gameOverFrame = findGui("GameOverFrame", "GuiObject") :: GuiObject
local restartButton = findGui("RestartButton", "GuiButton") :: GuiButton
-- TextLabel внутри GameOverFrame (имя любое). Если его нет — просто не пишем текст
local gameOverText = gameOverFrame:FindFirstChildWhichIsA("TextLabel", true) :: TextLabel?

-- Эти объекты создаёт или хранит сервер, поэтому ждём
local restartEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RestartGame") :: RemoteEvent
local baseHealth = workspace:WaitForChild("BaseHealth") :: IntValue

local function getWave(): number
	local wave = workspace:GetAttribute("Wave")
	return if typeof(wave) == "number" then wave else 0
end

local function updateWave()
	local wave = getWave()
	if workspace:GetAttribute("GameState") == "Intermission" then
		waveLabel.Text = `Волна {wave} пройдена`
	elseif wave == 0 then
		waveLabel.Text = "Подготовка к волне 1"
	else
		waveLabel.Text = `Волна {wave}`
	end
end

local function updateBaseHp()
	local maxHealth = workspace:GetAttribute("MaxBaseHealth")
	if typeof(maxHealth) == "number" then
		baseHpLabel.Text = `База: {baseHealth.Value}/{maxHealth}`
	else
		baseHpLabel.Text = `База: {baseHealth.Value}`
	end
end

local function updateGameOver()
	local isOver = workspace:GetAttribute("GameState") == "GameOver"
	gameOverFrame.Visible = isOver
	if isOver and gameOverText then
		gameOverText.Text = `База разрушена на волне {getWave()}`
	end
end

local restartRequested = false

restartButton.Activated:Connect(function()
	if restartRequested or workspace:GetAttribute("GameState") ~= "GameOver" then
		return -- защита от двойного клика: запрос уже ушёл
	end
	restartRequested = true
	restartEvent:FireServer()
	task.delay(3, function()
		restartRequested = false -- если сервер почему-то не ответил, через 3 с можно нажать снова
	end)
end)

workspace:GetAttributeChangedSignal("Wave"):Connect(updateWave)
workspace:GetAttributeChangedSignal("GameState"):Connect(function()
	restartRequested = false
	updateWave()
	updateGameOver()
end)
workspace:GetAttributeChangedSignal("MaxBaseHealth"):Connect(updateBaseHp)
baseHealth.Changed:Connect(updateBaseHp)

updateWave()
updateBaseHp()
updateGameOver()

-- leaderstats создаёт сервер (Economy) чуть позже входа игрока: ждём в отдельном потоке,
-- чтобы волна и HP базы уже показывались
cashLabel.Text = "Деньги: …"
task.spawn(function()
	local cash = player:WaitForChild("leaderstats"):WaitForChild("Cash") :: IntValue
	local function updateCash()
		cashLabel.Text = `Деньги: {cash.Value}$`
	end
	cash.Changed:Connect(updateCash)
	updateCash()
end)
