--!strict
-- ReplicatedStorage/TowerConfig  (ModuleScript)
--
-- Характеристики башен. Читают и сервер (урон, цена), и клиент (цена на кнопке).
-- Ключ в Towers = имя шаблона башни в ReplicatedStorage.Towers.

export type Targeting = "First" | "Nearest"

export type TowerStats = {
	Cost: number, -- цена установки
	Damage: number, -- урон за выстрел
	Range: number, -- радиус атаки, studs
	FireRate: number, -- выстрелов в секунду
	Targeting: Targeting, -- "First": кто дальше всех прошёл (ближе к базе), "Nearest": ближайший к башне
}

local TowerConfig = {}

-- Правила установки (проверяет сервер)
TowerConfig.PathClearance = 5 -- минимум studs от линии пути (Waypoints) до башни
TowerConfig.MaxPathDistanceRatio = 0.75 -- максимум до пути = Range × 0.75, иначе башня почти не достаёт
TowerConfig.MinSpacing = 4 -- минимум studs между башнями

-- Баланс: 6 урона × 2 выстрела/с = 12 урона в секунду. Под волны из WaveConfig
-- башен, купленных на заработанные деньги, хватает до 10-й волны.
local towers: { [string]: TowerStats } = {
	BasicTower = { Cost = 100, Damage = 6, Range = 18, FireRate = 2, Targeting = "First" },
}
TowerConfig.Towers = towers

-- Проверка при загрузке: опечатка в конфиге = понятная ошибка сразу на старте
for name, stats in towers do
	for _, field in { "Cost", "Damage", "Range", "FireRate" } do
		local value = (stats :: any)[field]
		assert(typeof(value) == "number" and value > 0, `TowerConfig: {name}.{field} должен быть числом > 0`)
	end
	assert(
		stats.Targeting == "First" or stats.Targeting == "Nearest",
		`TowerConfig: {name}.Targeting должен быть "First" или "Nearest"`
	)
end

return TowerConfig
