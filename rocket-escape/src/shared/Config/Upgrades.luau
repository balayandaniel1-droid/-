--!strict
-- Price of level n+1 = base * growth^n. perLevel is the share added to the stat by one level.
-- power, fuel and speed: the rocket flies higher; the others: better pets, more coins, more eggs.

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
		icon = "Bolt",
		base = 25,
		growth = 1.8,
		max = 30,
		perLevel = 0.06,
		name = { en = "Engine Power", ru = "Мощность двигателя" },
		desc = { en = "The rocket flies higher", ru = "Ракета летит выше" },
	},
	{
		id = "fuel",
		icon = "Fuel",
		base = 35,
		growth = 1.8,
		max = 30,
		perLevel = 0.05,
		name = { en = "Fuel Tank", ru = "Топливный бак" },
		desc = { en = "Fuel lasts longer, the flight is higher", ru = "Топлива хватает выше" },
	},
	{
		id = "speed",
		icon = "Gauge",
		base = 50,
		growth = 1.8,
		max = 30,
		perLevel = 0.05,
		name = { en = "Rocket Speed", ru = "Скорость ракеты" },
		desc = { en = "Faster means higher", ru = "Быстрее — значит выше" },
	},
	{
		id = "luck",
		icon = "Clover",
		base = 80,
		growth = 2.2,
		max = 20,
		perLevel = 0.05,
		name = { en = "Luck", ru = "Удача" },
		desc = { en = "Rare pets hatch more often", ru = "Редкие питомцы чаще" },
	},
	{
		id = "income",
		icon = "Coin",
		base = 70,
		growth = 2,
		max = 30,
		perLevel = 0.1,
		name = { en = "Pet Income", ru = "Доход питомцев" },
		desc = { en = "All pets earn more coins", ru = "Все питомцы приносят больше" },
	},
	{
		id = "twin",
		icon = "Egg",
		base = 120,
		growth = 2.3,
		max = 20,
		perLevel = 0.02,
		name = { en = "Second Egg", ru = "Второе яйцо" },
		desc = { en = "Chance to bring two eggs", ru = "Шанс привезти два яйца" },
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
