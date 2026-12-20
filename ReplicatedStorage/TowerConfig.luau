--!strict
-- ReplicatedStorage/TowerConfig  (ModuleScript)
--
-- Характеристики башен. Читают и сервер (урон, цена), и клиент (цена на кнопке).
-- Ключ в Towers = имя шаблона башни в ReplicatedStorage.Towers.

export type TowerStats = {
	Cost: number, -- цена установки
	Damage: number, -- урон за выстрел
	Range: number, -- радиус атаки, studs
	FireRate: number, -- выстрелов в секунду
}

local TowerConfig = {}

-- Правила установки (проверяет сервер)
TowerConfig.PathClearance = 5 -- минимум studs от линии пути (Waypoints) до башни
TowerConfig.MinSpacing = 4 -- минимум studs между башнями

local towers: { [string]: TowerStats } = {
	BasicTower = { Cost = 100, Damage = 5, Range = 18, FireRate = 1.5 },
}
TowerConfig.Towers = towers

-- Проверка при загрузке: опечатка в конфиге = понятная ошибка сразу на старте
for name, stats in towers do
	for _, field in { "Cost", "Damage", "Range", "FireRate" } do
		local value = (stats :: any)[field]
		assert(typeof(value) == "number" and value > 0, `TowerConfig: {name}.{field} должен быть числом > 0`)
	end
end

return TowerConfig
