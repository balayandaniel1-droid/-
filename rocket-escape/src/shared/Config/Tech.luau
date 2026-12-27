--!strict
-- Research tree, paid with Research Points and kept after Rebirth. needs = previous node.

export type Node = {
	id: string,
	icon: string,
	needs: string?,
	cost: number,
	column: number,
	row: number,
	effect: { [string]: number },
	name: { en: string, ru: string },
	desc: { en: string, ru: string },
}

local List: { Node } = {
	{ id = "magnet1", icon = "IconMagnet", needs = nil, cost = 10, column = 1, row = 1, effect = { magnet = 0.25 }, name = { en = "Magnet", ru = "Магнит" }, desc = { en = "+25% pickup radius", ru = "+25% к радиусу сбора" } },
	{ id = "magnet2", icon = "IconMagnet", needs = "magnet1", cost = 60, column = 2, row = 1, effect = { magnet = 0.4 }, name = { en = "Strong Magnet", ru = "Мощный магнит" }, desc = { en = "+40% pickup radius", ru = "+40% к радиусу сбора" } },
	{ id = "shield1", icon = "HoloGlobe", needs = "magnet1", cost = 45, column = 2, row = 2, effect = { shield = 1 }, name = { en = "Shield", ru = "Щит" }, desc = { en = "Ignores one hit per flight", ru = "Гасит один удар за полёт" } },
	{ id = "shield2", icon = "HoloGlobe", needs = "shield1", cost = 220, column = 3, row = 2, effect = { shield = 2 }, name = { en = "Double Shield", ru = "Двойной щит" }, desc = { en = "Ignores two more hits", ru = "Гасит ещё два удара" } },
	{ id = "orbs", icon = "FuelOrb", needs = nil, cost = 25, column = 1, row = 3, effect = { orb = 0.35 }, name = { en = "Rich Fuel", ru = "Плотное топливо" }, desc = { en = "Fuel orbs give 35% more", ru = "Сферы дают на 35% больше топлива" } },
	{ id = "boost", icon = "Booster", needs = "orbs", cost = 90, column = 2, row = 3, effect = { boost = 0.5 }, name = { en = "Long Boost", ru = "Долгое ускорение" }, desc = { en = "Boosters last 50% longer", ru = "Ускорители действуют на 50% дольше" } },
	{ id = "gems", icon = "Gem", needs = "boost", cost = 260, column = 3, row = 3, effect = { gems = 0.5 }, name = { en = "Gem Scanner", ru = "Сканер кристаллов" }, desc = { en = "+50% gems in flight", ru = "+50% гемов в полёте" } },
	{ id = "slot", icon = "IconPaw", needs = "magnet2", cost = 180, column = 3, row = 1, effect = { petSlot = 1 }, name = { en = "Pet Cabin", ru = "Каюта питомца" }, desc = { en = "+1 pet slot", ru = "+1 место для питомца" } },
	{ id = "coins", icon = "Coin", needs = "slot", cost = 500, column = 4, row = 1, effect = { coins = 0.5 }, name = { en = "Space Trade", ru = "Космическая торговля" }, desc = { en = "+50% coins", ru = "+50% монет" } },
	{ id = "warp", icon = "PortalGate", needs = "gems", cost = 700, column = 4, row = 3, effect = { speed = 0.25 }, name = { en = "Warp Core", ru = "Варп-ядро" }, desc = { en = "+25% top speed", ru = "+25% к максимальной скорости" } },
}

local ById: { [string]: Node } = {}
for _, node in List do
	ById[node.id] = node
end

return { List = List, ById = ById }
