--!strict
-- ServerScriptService/WaveManager  (Script)
--
-- Волны → спавн → движение по Workspace.Waypoints → урон по Workspace.BaseHealth.
-- Все враги двигаются в ОДНОМ цикле RunService.Heartbeat: ни потоков, ни твинов,
-- ни подключений на каждого врага, поэтому утекать нечему.
-- Смерть врага = убрать его из таблицы activeEnemies + Destroy().
--
-- Договорённость для будущих скриптов (башни, способности):
--   • HP врага лежит в атрибутах "Health" и "MaxHealth";
--   • нанести урон: enemy:SetAttribute("Health", enemy:GetAttribute("Health") - damage);
--   • уничтожает врагов ТОЛЬКО этот скрипт (смерть, финиш, Game Over).
--
-- Состояние игры для HUD и других скриптов — атрибуты Workspace (реплицируются сами):
--   • "Wave" — номер текущей волны (0 = подготовка к первой);
--   • "GameState" — "Preparing" | "Wave" | "Intermission" | "GameOver";
--   • "MaxBaseHealth" — HP базы на старте (HP сейчас — Workspace.BaseHealth.Value).
-- Рестарт: клиент шлёт ReplicatedStorage.Remotes.RestartGame, сервер принимает только
-- в "GameOver". TowerManager по переходу в "Preparing" убирает все башни.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local WaveConfig = require(ReplicatedStorage:WaitForChild("WaveConfig"))
local Economy = require(ServerScriptService:WaitForChild("Economy"))

local LOG = "[WaveManager]"
local MIN_PATH_LENGTH = 40 -- путь короче (studs) → предупреждение: враги проскочат башни

type GameState = "Preparing" | "Wave" | "Intermission" | "GameOver"

local function setState(state: GameState)
	workspace:SetAttribute("GameState", state)
end

-- RemoteEvent для кнопки рестарта создаём первым делом: HUD ждёт его через WaitForChild
local function getRemotesFolder(): Instance
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage
	return folder
end

local function getRestartEvent(): RemoteEvent
	local remotes = getRemotesFolder()
	local existing = remotes:FindFirstChild("RestartGame")
	if existing then
		if existing:IsA("RemoteEvent") then
			return existing
		end
		error(`{LOG} ReplicatedStorage.Remotes.RestartGame должен быть RemoteEvent, а это {existing.ClassName}`)
	end
	local created = Instance.new("RemoteEvent")
	created.Name = "RestartGame"
	created.Parent = remotes
	return created
end
local restartEvent = getRestartEvent()

--------------------------------------------------------------------------------
-- Объекты сцены: если чего-то нет, падаем сразу и с понятным текстом
--------------------------------------------------------------------------------

local function getRequired(parent: Instance, name: string, className: string?): Instance
	local child = parent:WaitForChild(name, 5)
	if child and child:IsA(className or "Instance") then
		return child
	end
	local ofType = if className then ` типа {className}` else ""
	error(`{LOG} В {parent:GetFullName()} нет {name}{ofType}, проверь Explorer`)
end

local waypointsFolder = getRequired(workspace, "Waypoints") -- Folder или Model, неважно
local enemiesFolder = getRequired(workspace, "Enemies")
local baseHealth = getRequired(workspace, "BaseHealth", "IntValue") :: IntValue

if baseHealth.Value <= 0 then
	error(`{LOG} Workspace.BaseHealth.Value = {baseHealth.Value}, нужно больше 0 (поставь 100)`)
end

local START_BASE_HEALTH = baseHealth.Value -- к этому значению HP базы вернёт рестарт
workspace:SetAttribute("MaxBaseHealth", START_BASE_HEALTH)
workspace:SetAttribute("Wave", 0)
setState("Preparing")

-- Шаблон врага: Part или Model. PivotTo умеет двигать и то и другое,
-- поэтому замена Part на Model не потребует правок кода.
local function getTemplate(name: string): PVInstance?
	local template = ReplicatedStorage:FindFirstChild(name)
	if template and (template:IsA("BasePart") or template:IsA("Model")) then
		return template :: PVInstance
	end
	return nil
end

for index, wave in WaveConfig.Waves do
	if not getTemplate(wave.Enemy) then
		error(`{LOG} Волна {index}: нет ReplicatedStorage.{wave.Enemy} (нужен Part или Model)`)
	end
end

--------------------------------------------------------------------------------
-- Путь: считаем один раз при старте
--------------------------------------------------------------------------------
-- Точки сортируем по ЧИСЛУ в имени: порядок GetChildren() не гарантирован.
-- Враг идёт по НИЖНЕЙ грани блоков-точек, так что ставь их прямо на дорогу.

local pathPoints: { Vector3 } = {}
local segmentStart: { number } = {} -- сколько studs от старта до начала отрезка i
local segmentEnd: { number } = {} -- сколько studs от старта до конца отрезка i
local segmentRotation: { CFrame } = {} -- куда смотрит враг на отрезке i
local pathLength = 0

type Waypoint = { order: number, part: BasePart }

do
	local waypoints: { Waypoint } = {}
	for _, child in waypointsFolder:GetChildren() do
		local order = tonumber(child.Name)
		if order and child:IsA("BasePart") then
			table.insert(waypoints, { order = order, part = child })
		else
			warn(`{LOG} Пропускаю {child:GetFullName()}: нужен Part с числом в имени`)
		end
	end
	table.sort(waypoints, function(a: Waypoint, b: Waypoint)
		return a.order < b.order
	end)

	local pathNames: { string } = {} -- имена точек, чтобы в предупреждении было видно, какой отрезок короткий
	for _, waypoint in waypoints do
		local part = waypoint.part
		local point = part.Position - Vector3.new(0, part.Size.Y / 2, 0)
		local last: Vector3? = pathPoints[#pathPoints]
		-- две точки в одном месте дали бы отрезок нулевой длины и деление на 0
		if not last or (point - last).Magnitude > 0.01 then
			table.insert(pathPoints, point)
			table.insert(pathNames, part.Name)
		end
	end

	if #pathPoints < 2 then
		error(`{LOG} В Workspace.Waypoints нужно минимум 2 Part с именами 1, 2, 3...`)
	end

	for i = 1, #pathPoints - 1 do
		local offset = pathPoints[i + 1] - pathPoints[i]
		local flat = Vector3.new(offset.X, 0, offset.Z) -- без наклона на подъёмах
		segmentStart[i] = pathLength
		pathLength += offset.Magnitude
		segmentEnd[i] = pathLength
		segmentRotation[i] = if flat.Magnitude > 0.01
			then CFrame.lookAt(Vector3.zero, flat)
			else segmentRotation[i - 1] or CFrame.identity
	end

	print(`{LOG} Путь готов: точек {#pathPoints}, длина {math.round(pathLength)} studs`)

	-- Короткий путь = враги проскакивают мимо башен за доли секунды. Показываем каждый отрезок.
	if pathLength < MIN_PATH_LENGTH then
		local segments: { string } = {}
		for i = 1, #pathPoints - 1 do
			table.insert(segments, `{pathNames[i]}→{pathNames[i + 1]}: {string.format("%.1f", segmentEnd[i] - segmentStart[i])}`)
		end
		local speed = WaveConfig.GetWave(1).Speed
		warn(
			`{LOG} Путь всего {math.round(pathLength)} studs: враг со скоростью {speed} пробегает его за `
				.. `{string.format("%.1f", pathLength / speed)} с, башни почти не успевают стрелять. `
				.. `Отрезки (studs): {table.concat(segments, ", ")}. `
				.. `Расставь Workspace.Waypoints по поворотам дороги: между соседними точками обычно 20–60 studs`
		)
	end
end

--------------------------------------------------------------------------------
-- Враги
--------------------------------------------------------------------------------

type EnemyData = {
	distance: number, -- сколько studs пройдено (пригодится башням для цели «первый»)
	segment: number, -- номер текущего отрезка пути
	speed: number,
	damage: number,
	reward: number,
	heightOffset: number, -- высота pivot над нижней гранью врага
}

local activeEnemies: { [PVInstance]: EnemyData } = {}
local aliveCount = 0
local currentWave = 0
local gameOver = false
local waveStats = { spawned = 0, killed = 0, leaked = 0 } -- итог текущей волны для лога

-- Чтобы враг стоял на дороге, а не тонул в ней наполовину.
local function getHeightOffset(enemy: PVInstance): number
	if enemy:IsA("BasePart") then
		return enemy.Size.Y / 2
	elseif enemy:IsA("Model") then
		local boxCFrame, boxSize = enemy:GetBoundingBox()
		return enemy:GetPivot().Position.Y - (boxCFrame.Position.Y - boxSize.Y / 2)
	end
	return 0
end

-- Двигаем через CFrame, физика не нужна: якорим все части, выключаем коллизии и касания.
-- (Для анимированной модели с Humanoid якорить надо будет только PrimaryPart.)
local function prepareParts(enemy: PVInstance)
	local instances = enemy:GetDescendants()
	table.insert(instances, enemy)
	for _, instance in instances do
		if instance:IsA("BasePart") then
			instance.Anchored = true
			instance.CanCollide = false
			instance.CanTouch = false
		end
	end
end

local function removeEnemy(enemy: PVInstance)
	if activeEnemies[enemy] then
		activeEnemies[enemy] = nil
		aliveCount -= 1
	end
	enemy:Destroy()
end

local function onEnemyKilled(enemy: PVInstance, data: EnemyData)
	waveStats.killed += 1
	-- Награду получает владелец башни, сделавшей последний выстрел (атрибут ставит TowerManager)
	local killerId = enemy:GetAttribute("LastHitBy")
	local killer = if typeof(killerId) == "number" then Players:GetPlayerByUserId(killerId) else nil
	if killer then
		Economy.AddCash(killer, data.reward)
		print(`{LOG} {enemy.Name} убит, {killer.Name} получает +{data.reward}$`)
	else
		print(`{LOG} {enemy.Name} убит, но игрок не найден: награда не выдана`)
	end
	removeEnemy(enemy)
end

local function onEnemyFinished(enemy: PVInstance, data: EnemyData)
	waveStats.leaked += 1
	local newHealth = math.max(0, baseHealth.Value - data.damage)
	print(`{LOG} {enemy.Name} дошёл до базы: -{data.damage}, у базы {newHealth} HP`)
	removeEnemy(enemy)
	baseHealth.Value = newHealth -- на 0 сработает endGame через baseHealth.Changed
end

local function endGame()
	if gameOver then
		return
	end
	gameOver = true
	for enemy in activeEnemies do
		removeEnemy(enemy) -- удалять ключи прямо во время обхода в Luau безопасно
	end
	setState("GameOver")
	warn(`{LOG} GAME OVER на волне {currentWave}`)
end

local function spawnEnemy(wave: WaveConfig.Wave)
	local template = getTemplate(wave.Enemy)
	if not template then
		warn(`{LOG} Шаблон {wave.Enemy} пропал из ReplicatedStorage, пропускаю спавн`)
		return
	end
	local enemy = template:Clone() :: PVInstance
	if not enemy then -- Clone() возвращает nil, если у шаблона Archivable = false
		warn(`{LOG} У ReplicatedStorage.{wave.Enemy} выключен Archivable, клонировать нельзя`)
		return
	end

	prepareParts(enemy)
	enemy:SetAttribute("MaxHealth", wave.Health)
	enemy:SetAttribute("Health", wave.Health)

	local data: EnemyData = {
		distance = 0,
		segment = 1,
		speed = wave.Speed,
		damage = wave.Damage,
		reward = wave.Reward,
		heightOffset = getHeightOffset(enemy),
	}
	enemy:PivotTo(CFrame.new(pathPoints[1] + Vector3.yAxis * data.heightOffset) * segmentRotation[1])
	enemy.Parent = enemiesFolder -- в мир кладём последним, уже полностью настроенного
	activeEnemies[enemy] = data
	aliveCount += 1
	waveStats.spawned += 1
end

--------------------------------------------------------------------------------
-- Движение: один Heartbeat на всех врагов
--------------------------------------------------------------------------------

local function updateEnemies(deltaTime: number)
	for enemy, data in activeEnemies do
		-- Врага удалили или перенесли не через этот скрипт: просто забываем его
		if enemy.Parent ~= enemiesFolder then
			warn(`{LOG} {enemy.Name} удалён в обход WaveManager, награда и урон не засчитаны`)
			removeEnemy(enemy)
			continue
		end

		local health = enemy:GetAttribute("Health")
		if typeof(health) == "number" and health <= 0 then
			onEnemyKilled(enemy, data)
			continue
		end

		data.distance += data.speed * deltaTime
		if data.distance >= pathLength then
			onEnemyFinished(enemy, data)
			continue
		end

		-- distance < pathLength, поэтому цикл не выйдет за последний отрезок
		while data.distance > segmentEnd[data.segment] do
			data.segment += 1
		end

		local i = data.segment
		local alpha = (data.distance - segmentStart[i]) / (segmentEnd[i] - segmentStart[i])
		local position = pathPoints[i]:Lerp(pathPoints[i + 1], alpha) + Vector3.yAxis * data.heightOffset
		enemy:PivotTo(CFrame.new(position) * segmentRotation[i])
	end
end

RunService.Heartbeat:Connect(updateEnemies)

--------------------------------------------------------------------------------
-- Волны
--------------------------------------------------------------------------------

-- Ловит и урон от врагов, и ручную правку BaseHealth в Properties во время теста
baseHealth.Changed:Connect(function(value: number)
	if value <= 0 then
		endGame()
	end
end)

local function runWaves()
	task.wait(WaveConfig.StartDelay)

	while not gameOver do
		currentWave += 1
		waveStats.spawned, waveStats.killed, waveStats.leaked = 0, 0, 0
		workspace:SetAttribute("Wave", currentWave)
		setState("Wave")
		local wave = WaveConfig.GetWave(currentWave)
		print(`{LOG} Волна {currentWave}: {wave.Count} × {wave.Enemy}, HP {wave.Health}, скорость {wave.Speed}`)

		for _ = 1, wave.Count do
			if gameOver then
				break
			end
			spawnEnemy(wave)
			task.wait(wave.SpawnDelay)
		end

		-- Волна закончена, когда все её враги убиты или дошли до базы
		while aliveCount > 0 and not gameOver do
			task.wait(0.2)
		end

		if not gameOver then
			local bonus = WaveConfig.GetWaveBonus(currentWave)
			Economy.AddCashToAll(bonus)
			print(
				`{LOG} Волна {currentWave} завершена: убито {waveStats.killed} из {waveStats.spawned}, `
					.. `дошло до базы {waveStats.leaked}, у базы {baseHealth.Value} HP, бонус +{bonus}$ каждому`
			)
			setState("Intermission")
			task.wait(WaveConfig.Intermission)
		end
	end
end

--------------------------------------------------------------------------------
-- Запуск и рестарт
--------------------------------------------------------------------------------

local wavesThread: thread? = nil

local function restartGame(player: Player)
	if workspace:GetAttribute("GameState") ~= "GameOver" then
		return -- рестарт только после GAME OVER; повторные клики сюда тоже не пройдут
	end
	-- Старый цикл волн мог ещё ждать в task.wait: глушим его, иначе после рестарта
	-- пошли бы два цикла волн одновременно
	if wavesThread and coroutine.status(wavesThread) ~= "dead" then
		task.cancel(wavesThread)
	end
	for enemy in activeEnemies do
		removeEnemy(enemy)
	end
	currentWave = 0
	gameOver = false
	baseHealth.Value = START_BASE_HEALTH
	Economy.ResetAll()
	workspace:SetAttribute("Wave", 0)
	setState("Preparing") -- по этому сигналу TowerManager убирает все башни
	print(`{LOG} {player.Name} начал игру заново`)
	wavesThread = task.spawn(runWaves)
end

restartEvent.OnServerEvent:Connect(restartGame)

wavesThread = task.spawn(runWaves)
