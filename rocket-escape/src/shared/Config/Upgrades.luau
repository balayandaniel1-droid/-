--!strict
-- Price of level n+1 = base * growth^n. perLevel is the share added to the stat by one level.

export type Upgrade = {
	id: string,
	icon: string,
	base: number,
	growth: number,
	max: number,
	perLevel: number,
	name: { en: string, ru: string },
	desc: { en: string, ru: string },
}

local List: { Upgrade } = {
	{
		id = "power",
		icon = "IconBolt",
		base = 120,
		growth = 1.8,
		max = 30,
		perLevel = 0.08,
		name = { en = "Engine Power", ru = "Мощность двигателя" },
		desc = { en = "Reaches top speed sooner", ru = "Быстрее набирает скорость" },
	},
	{
		id = "fuel",
		icon = "IconFuel",
		base = 160,
		growth = 1.84,
		max = 30,
		perLevel = 0.035,
		name = { en = "Fuel Capacity", ru = "Топливный бак" },
		desc = { en = "Longer flight", ru = "Дольше полёт" },
	},
	{
		id = "speed",
		icon = "SpaceRing",
		base = 200,
		growth = 1.86,
		max = 30,
		perLevel = 0.05,
		name = { en = "Rocket Speed", ru = "Скорость ракеты" },
		desc = { en = "Higher top speed", ru = "Выше максимальная скорость" },
	},
	{
		id = "control",
		icon = "IconWrench",
		base = 80,
		growth = 1.8,
		max = 20,
		perLevel = 0.05,
		name = { en = "Flight Control", ru = "Управление" },
		desc = { en = "Steers faster, collects wider", ru = "Быстрее манёвры, шире сбор" },
	},
	{
		id = "coins",
		icon = "Coin",
		base = 240,
		growth = 1.88,
		max = 30,
		perLevel = 0.06,
		name = { en = "Coin Multiplier", ru = "Множитель монет" },
		desc = { en = "More coins from everything", ru = "Больше монет за всё" },
	},
	{
		id = "launch",
		icon = "Booster",
		base = 110,
		growth = 1.85,
		max = 20,
		perLevel = 0.03,
		name = { en = "Launch Efficiency", ru = "Сила старта" },
		desc = { en = "Lifts off faster, burns less", ru = "Быстрый старт, меньше расход" },
	},
}

local ById: { [string]: Upgrade } = {}
for _, upgrade in List do
	ById[upgrade.id] = upgrade
end

local Upgrades = { List = List, ById = ById }

function Upgrades.price(id: string, level: number): number
	local upgrade = ById[id]
	return math.floor(upgrade.base * upgrade.growth ^ level + 0.5)
end

return Upgrades
