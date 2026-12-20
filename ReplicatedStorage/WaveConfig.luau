--!strict
-- ReplicatedStorage/WaveConfig  (ModuleScript)
--
-- Конфиг волн. Сервер получает волну через WaveConfig.GetWave(номер).
-- Волны после последней из таблицы Waves генерируются автоматически (см. Scaling).

export type Wave = {
	Enemy: string, -- имя шаблона врага в ReplicatedStorage
	Count: number, -- сколько врагов в волне
	SpawnDelay: number, -- секунд между спавнами
	Health: number,
	Speed: number, -- studs в секунду
	Damage: number, -- урон по базе, если враг дошёл до конца пути
	Reward: number, -- награда за убийство (начислять будем в Шаге 2)
}

local WaveConfig = {}

WaveConfig.StartDelay = 5 -- секунд до первой волны
WaveConfig.Intermission = 5 -- секунд между волнами

-- Бонус КАЖДОМУ игроку за пройденную волну: 50, 60, 70... (+10 за каждую следующую)
WaveConfig.WaveBonus = 50
WaveConfig.WaveBonusPerWave = 10

function WaveConfig.GetWaveBonus(waveNumber: number): number
	return WaveConfig.WaveBonus + WaveConfig.WaveBonusPerWave * (math.max(math.floor(waveNumber), 1) - 1)
end

local waves: { Wave } = {
	{ Enemy = "BasicEnemy", Count = 5, SpawnDelay = 1.5, Health = 10, Speed = 8, Damage = 5, Reward = 5 },
	{ Enemy = "BasicEnemy", Count = 8, SpawnDelay = 1.2, Health = 15, Speed = 8, Damage = 5, Reward = 6 },
	{ Enemy = "BasicEnemy", Count = 10, SpawnDelay = 1.0, Health = 25, Speed = 9, Damage = 8, Reward = 8 },
	{ Enemy = "BasicEnemy", Count = 12, SpawnDelay = 0.9, Health = 40, Speed = 9, Damage = 10, Reward = 10 },
	{ Enemy = "BasicEnemy", Count = 15, SpawnDelay = 0.8, Health = 60, Speed = 10, Damage = 15, Reward = 12 },
}
WaveConfig.Waves = waves

-- Рост волн после последней из таблицы. extra = номер волны минус #Waves.
-- Лимиты нужны, чтобы бесконечный режим не положил сервер (40 врагов разом — потолок).
WaveConfig.Scaling = {
	CountPerWave = 2, -- +2 врага за волну...
	MaxCount = 40, -- ...но не больше 40
	SpawnDelayMultiplier = 0.95, -- спавн чаще на 5% за волну...
	MinSpawnDelay = 0.3, -- ...но не чаще раза в 0.3 с
	HealthMultiplier = 1.2, -- HP ×1.2 за волну (растёт быстрее награды — так и задумано)
	SpeedPerWave = 0.25,
	MaxSpeed = 16, -- быстрее башни просто не будут успевать
	DamageMultiplier = 1.1,
	RewardMultiplier = 1.1,
}

-- Возвращает КОПИЮ волны: менять её можно, конфиг от этого не испортится.
function WaveConfig.GetWave(waveNumber: number): Wave
	local wave = table.clone(waves[math.clamp(math.floor(waveNumber), 1, #waves)])

	local extra = math.floor(waveNumber) - #waves
	if extra > 0 then
		local s = WaveConfig.Scaling
		wave.Count = math.min(wave.Count + s.CountPerWave * extra, s.MaxCount)
		wave.SpawnDelay = math.max(wave.SpawnDelay * s.SpawnDelayMultiplier ^ extra, s.MinSpawnDelay)
		wave.Health = math.round(wave.Health * s.HealthMultiplier ^ extra)
		wave.Speed = math.min(wave.Speed + s.SpeedPerWave * extra, s.MaxSpeed)
		wave.Damage = math.round(wave.Damage * s.DamageMultiplier ^ extra) -- целое: BaseHealth это IntValue
		wave.Reward = math.round(wave.Reward * s.RewardMultiplier ^ extra)
	end

	return wave
end

-- Проверка при загрузке: опечатка в конфиге (например "Helth") даст понятную ошибку
-- сразу на старте, а не падение посреди третьей волны.
assert(#waves > 0, "WaveConfig: таблица Waves пустая")
for index, wave in waves do
	assert(typeof(wave.Enemy) == "string", `WaveConfig: волна {index} — Enemy должен быть строкой`)
	for _, field in { "Count", "SpawnDelay", "Health", "Speed", "Damage", "Reward" } do
		local value = (wave :: any)[field]
		assert(typeof(value) == "number" and value >= 0, `WaveConfig: волна {index} — {field} должен быть числом >= 0`)
	end
end

return WaveConfig
