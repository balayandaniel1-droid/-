--!strict
-- ServerScriptService/TowerManager  (Script)
--
-- 1) Установка: клиент шлёт ReplicatedStorage.Remotes.PlaceTower (имя башни, точка клика).
--    Сервер сам проверяет всё (деньги, землю, дорогу, соседей), списывает Cash и ставит
--    клон ReplicatedStorage.Towers.<имя> в Workspace.Towers. Клиенту не верим ни в чём.
--    Стреляют ТОЛЬКО башни, поставленные так. Башня, поставленная руками в Studio, — декорация.
-- 2) Стрельба: один Heartbeat на все башни. Цель по TowerStats.Targeting:
--    "First" — живой враг в радиусе, который дальше всех прошёл по пути (ближе всех к базе),
--    "Nearest" — ближайший к башне. Урон: атрибут "Health" + "LastHitBy" = UserId владельца.
--    Врага удаляет и награду выдаёт уже WaveManager (договорённость из Шага 1).
-- 3) Диагностика: после каждой волны в Output отчёт по каждой башне (выстрелы, урон,
--    добивания), а если башня молчала — насколько близко к ней вообще подходили враги.
--    «Добил» = последний выстрел по врагу: именно за него WaveManager платит награду.
--    Если две башни бьют одну цель, добивает одна, но урон в отчёте видно у обеих.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local TowerConfig = require(ReplicatedStorage:WaitForChild("TowerConfig"))
local Economy = require(ServerScriptService:WaitForChild("Economy"))

local LOG = "[TowerManager]"
local TRACER_LIFETIME = 0.15 -- сколько секунд виден луч выстрела
local REPORT_AFTER_EMPTY = 3 -- врагов нет 3 с → волна кончилась → отчёт по башням (держи < WaveConfig.Intermission)

--------------------------------------------------------------------------------
-- Объекты сцены
--------------------------------------------------------------------------------

local function getRequired(parent: Instance, name: string, className: string?): Instance
	local child = parent:WaitForChild(name, 5)
	if child and child:IsA(className or "Instance") then
		return child
	end
	local ofType = if className then ` типа {className}` else ""
	error(`{LOG} В {parent:GetFullName()} нет {name}{ofType}, проверь Explorer`)
end

-- Папку берём готовую или создаём сами: руками их делать не обязательно
local function getOrCreateFolder(parent: Instance, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

-- RemoteEvent создаём первым делом: клиент ждёт его через WaitForChild
local remotes = getOrCreateFolder(ReplicatedStorage, "Remotes")
local function getPlaceTowerEvent(): RemoteEvent
	local existing = remotes:FindFirstChild("PlaceTower")
	if existing then
		if existing:IsA("RemoteEvent") then
			return existing
		end
		error(`{LOG} ReplicatedStorage.Remotes.PlaceTower должен быть RemoteEvent, а это {existing.ClassName}`)
	end
	local created = Instance.new("RemoteEvent")
	created.Name = "PlaceTower"
	created.Parent = remotes
	return created
end
local placeTowerEvent = getPlaceTowerEvent()

local enemiesFolder = getRequired(workspace, "Enemies")
local waypointsFolder = getRequired(workspace, "Waypoints")
local towerTemplates = getRequired(ReplicatedStorage, "Towers")
local towersFolder = getOrCreateFolder(workspace, "Towers")
local effectsFolder = getOrCreateFolder(workspace, "Effects") -- сюда летят лучи выстрелов

-- Шаблон башни: Part или Model в ReplicatedStorage.Towers
local function getTemplate(name: string): PVInstance?
	local template = towerTemplates:FindFirstChild(name)
	if template and (template:IsA("BasePart") or template:IsA("Model")) then
		return template :: PVInstance
	end
	return nil
end

local towerNames: { string } = {}
for name in TowerConfig.Towers do
	if not getTemplate(name) then
		error(`{LOG} Нет ReplicatedStorage.Towers.{name} (нужен Part или Model с таким именем)`)
	end
	table.insert(towerNames, name)
end

-- Башни, поставленные руками в Studio, сервер не знает: они не стреляют. Предупреждаем сразу.
for _, child in towersFolder:GetChildren() do
	warn(`{LOG} {child:GetFullName()} поставлен руками в Studio и стрелять НЕ будет. Удали его и ставь башни клавишей 1`)
end
for _, name in towerNames do
	local decoration = workspace:FindFirstChild(name)
	if decoration then
		warn(`{LOG} {decoration:GetFullName()} стоит на карте как декорация и стрелять НЕ будет. Ставь башни клавишей 1`)
	end
end

--------------------------------------------------------------------------------
-- Геометрия: путь врагов, земля под кликом
--------------------------------------------------------------------------------

-- Точки пути в том же порядке, что в WaveManager (по числу в имени)
type OrderedPoint = { order: number, position: Vector3 }
local pathPoints: { Vector3 } = {}
do
	local ordered: { OrderedPoint } = {}
	for _, child in waypointsFolder:GetChildren() do
		local order = tonumber(child.Name)
		if order and child:IsA("BasePart") then
			table.insert(ordered, { order = order, position = child.Position })
		end
	end
	table.sort(ordered, function(a: OrderedPoint, b: OrderedPoint)
		return a.order < b.order
	end)
	for _, point in ordered do
		table.insert(pathPoints, point.position)
	end
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Проекция точки на путь (по горизонтали). Возвращает:
--   1) расстояние от точки до линии пути;
--   2) сколько studs пути пройдено до этой точки от старта (чем больше, тем ближе к базе).
local function projectOnPath(position: Vector3): (number, number)
	local p = flat(position)
	local bestDistance, bestProgress, walked = math.huge, 0, 0
	for i = 1, #pathPoints - 1 do
		local a = flat(pathPoints[i])
		local ab = flat(pathPoints[i + 1]) - a
		local length = ab.Magnitude
		local t = if length > 0 then math.clamp((p - a):Dot(ab) / (length * length), 0, 1) else 0
		local distance = (p - (a + ab * t)).Magnitude
		if distance < bestDistance then
			bestDistance = distance
			bestProgress = walked + length * t
		end
		walked += length
	end
	return bestDistance, bestProgress
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

-- Земля прямо под точкой клика. Высоте от клиента не верим: ищем поверхность лучом сверху.
local function findGround(position: Vector3): Vector3?
	local ignore: { Instance } = { enemiesFolder, towersFolder, effectsFolder, waypointsFolder }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	groundParams.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(position + Vector3.new(0, 10, 0), Vector3.new(0, -30, 0), groundParams)
	return if result then result.Position else nil
end

-- Насколько pivot выше низа объекта: чтобы башня стояла на земле, а не тонула в ней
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
-- Башни
--------------------------------------------------------------------------------

type TowerData = {
	stats: TowerConfig.TowerStats,
	owner: Player,
	id: number, -- номер башни: «BasicTower #2» и в отчёте, и в Explorer
	label: string,
	origin: Vector3, -- откуда стреляет (центр башни; башни не двигаются)
	cooldown: number, -- секунд до следующего выстрела
	shots: number, -- статистика за волну (для отчёта)
	damage: number, -- урон по врагам (без «перебора» сверх их HP)
	kills: number, -- добивания
	closest: number, -- ближе всего подходил живой враг, studs
}

local towers: { [PVInstance]: TowerData } = {}
local nextTowerId = 0

local function removeTower(tower: PVInstance)
	towers[tower] = nil
	tower:Destroy()
end

local function isNearOtherTower(position: Vector3): boolean
	for tower in towers do
		if (flat(tower:GetPivot().Position) - flat(position)).Magnitude < TowerConfig.MinSpacing then
			return true
		end
	end
	return false
end

local function reply(player: Player, ok: boolean, message: string)
	placeTowerEvent:FireClient(player, ok, message)
end

-- Параметры от клиента типизированы как unknown: читер может прислать что угодно
local function onPlaceTower(player: Player, towerName: unknown, position: unknown)
	if typeof(towerName) ~= "string" or typeof(position) ~= "Vector3" then
		return
	end
	if not (position.Magnitude < 100000) then -- отсекает NaN и бесконечность
		return
	end
	if workspace:GetAttribute("GameState") == "GameOver" then -- атрибут ставит WaveManager
		reply(player, false, "Игра окончена: начни заново")
		return
	end

	local stats = TowerConfig.Towers[towerName]
	local template = getTemplate(towerName)
	if not stats or not template then
		reply(player, false, `Нет башни {towerName}`)
		return
	end
	if Economy.GetCash(player) < stats.Cost then
		reply(player, false, `Нужно {stats.Cost}$, у тебя {Economy.GetCash(player)}$`)
		return
	end

	local ground = findGround(position)
	if not ground then
		reply(player, false, "Здесь нельзя строить")
		return
	end
	local pathDistance = projectOnPath(ground)
	local maxPathDistance = stats.Range * TowerConfig.MaxPathDistanceRatio
	if pathDistance < TowerConfig.PathClearance then
		reply(player, false, "Слишком близко к дороге")
		return
	elseif pathDistance > maxPathDistance then
		reply(player, false, `Слишком далеко от дороги: {math.round(pathDistance)} studs, можно до {math.floor(maxPathDistance)}`)
		return
	elseif isNearOtherTower(ground) then
		reply(player, false, "Слишком близко к другой башне")
		return
	end

	local tower = template:Clone() :: PVInstance
	if not tower then -- Clone() вернёт nil, если у шаблона Archivable = false
		reply(player, false, `У шаблона {towerName} выключен Archivable`)
		return
	end
	if not Economy.TrySpend(player, stats.Cost) then
		tower:Destroy()
		reply(player, false, `Нужно {stats.Cost}$`)
		return
	end

	local parts = tower:GetDescendants()
	table.insert(parts, tower)
	for _, part in parts do
		if part:IsA("BasePart") then
			part.Anchored = true -- иначе незаякоренная башня упадёт или уедет
		end
	end
	tower:PivotTo(CFrame.new(ground + Vector3.yAxis * getPivotHeight(tower)))
	nextTowerId += 1
	local label = `{towerName} #{nextTowerId}`
	tower.Name = label -- в Explorer видно, какая башня какая
	tower:SetAttribute("TowerType", towerName)
	tower:SetAttribute("Owner", player.UserId)

	-- Регистрируем ДО того, как башня появится в мире: её не примут за «поставленную руками»
	towers[tower] = {
		stats = stats,
		owner = player,
		id = nextTowerId,
		label = label,
		origin = tower:GetPivot().Position,
		cooldown = 0,
		shots = 0,
		damage = 0,
		kills = 0,
		closest = math.huge,
	}
	tower.Parent = towersFolder

	print(`{LOG} {player.Name} поставил {label}: до дороги {math.round(pathDistance)} studs, радиус {stats.Range}`)
	reply(player, true, `{towerName} поставлена: -{stats.Cost}$`)
end

placeTowerEvent.OnServerEvent:Connect(onPlaceTower)

-- Игрок вышел: его башни убираем, чтобы не стреляли «ни за кого»
Players.PlayerRemoving:Connect(function(player: Player)
	for tower, data in towers do
		if data.owner == player then
			removeTower(tower)
		end
	end
end)

--------------------------------------------------------------------------------
-- Стрельба: один Heartbeat на все башни
--------------------------------------------------------------------------------

-- Выбор цели среди живых врагов в радиусе. Заодно запоминаем, насколько близко
-- вообще подходили враги (для отчёта, если башня не выстрелила).
local function findTarget(data: TowerData, enemies: { Instance }): PVInstance?
	local best: PVInstance? = nil
	local bestScore = -math.huge
	for _, enemy in enemies do
		if enemy:IsA("PVInstance") then
			local health = enemy:GetAttribute("Health")
			if typeof(health) == "number" and health > 0 then -- уже убитых не добиваем
				local position = enemy:GetPivot().Position
				local distance = (position - data.origin).Magnitude
				data.closest = math.min(data.closest, distance)
				if distance <= data.stats.Range then
					local score: number
					if data.stats.Targeting == "Nearest" then
						score = -distance
					else
						local _, progress = projectOnPath(position)
						score = progress
					end
					if score > bestScore then
						best = enemy
						bestScore = score
					end
				end
			end
		end
	end
	return best
end

local function drawTracer(from: Vector3, to: Vector3)
	local distance = (to - from).Magnitude
	if distance < 0.1 then
		return -- CFrame.lookAt из точки в саму себя дал бы NaN
	end
	local tracer = Instance.new("Part")
	tracer.Name = "Tracer"
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.CastShadow = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromRGB(255, 220, 80)
	tracer.Size = Vector3.new(0.25, 0.25, distance)
	tracer.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to)
	tracer.Parent = effectsFolder
	Debris:AddItem(tracer, TRACER_LIFETIME)
end

local function shoot(data: TowerData, enemy: PVInstance)
	local health = enemy:GetAttribute("Health")
	if typeof(health) ~= "number" then
		return
	end
	local newHealth = health - data.stats.Damage
	enemy:SetAttribute("LastHitBy", data.owner.UserId) -- WaveManager даст награду этому игроку
	enemy:SetAttribute("Health", newHealth)
	data.shots += 1
	data.damage += math.min(health, data.stats.Damage)
	if newHealth <= 0 then
		data.kills += 1 -- добивание: этот выстрел убил врага
	end
	drawTracer(data.origin, enemy:GetPivot().Position)
end

local function reportTowers()
	local list: { TowerData } = {}
	for _, data in towers do
		table.insert(list, data)
	end
	if #list == 0 then
		warn(`{LOG} Волна прошла, а стрелять некому: ставь башни клавишей 1 (поставленные руками не стреляют)`)
		return
	end
	table.sort(list, function(a: TowerData, b: TowerData)
		return a.id < b.id
	end)
	for _, data in list do
		local who = `{data.label} ({data.owner.Name})`
		if data.shots > 0 then
			print(`{LOG} Итог волны: {who} — выстрелов {data.shots}, урон {data.damage}, добил {data.kills}`)
		elseif data.closest < math.huge then
			warn(`{LOG} {who} за волну не выстрелила: враги подходили на {math.round(data.closest)} studs, а радиус {data.stats.Range}`)
		end
		data.shots, data.damage, data.kills, data.closest = 0, 0, 0, math.huge
	end
end

local emptyTime = 0
local sawEnemies = false

RunService.Heartbeat:Connect(function(deltaTime: number)
	local enemies = enemiesFolder:GetChildren() -- один список на все башни за кадр

	-- Враги были, а теперь их нет уже REPORT_AFTER_EMPTY секунд → волна кончилась
	if #enemies > 0 then
		sawEnemies = true
		emptyTime = 0
	elseif sawEnemies then
		emptyTime += deltaTime
		if emptyTime >= REPORT_AFTER_EMPTY then
			sawEnemies = false
			reportTowers()
		end
	end

	for tower, data in towers do
		if tower.Parent ~= towersFolder then -- башню удалили в обход скрипта
			removeTower(tower)
			continue
		end
		data.cooldown -= deltaTime
		if data.cooldown <= 0 then
			local target = findTarget(data, enemies)
			if target then
				shoot(data, target)
				data.cooldown += 1 / data.stats.FireRate -- «+=», а не «=»: средний темп ровно FireRate
			else
				data.cooldown = 0 -- целей нет: башня ждёт заряженной, «долг» выстрелов не копится
			end
		end
	end
end)

-- Рестарт: WaveManager переводит игру в "Preparing" → убираем все башни, нумерация снова с #1.
-- Счётчик отчёта тоже сбрасываем, иначе после быстрого рестарта пришло бы ложное «стрелять некому».
workspace:GetAttributeChangedSignal("GameState"):Connect(function()
	if workspace:GetAttribute("GameState") ~= "Preparing" then
		return
	end
	for tower in towers do
		removeTower(tower)
	end
	nextTowerId = 0
	sawEnemies = false
	emptyTime = 0
end)

print(`{LOG} Готов. Башни: {table.concat(towerNames, ", ")}`)
