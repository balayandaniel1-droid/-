--!strict
-- power   m/s² of acceleration as a share of top speed (how fast it gets going)
-- speed   top speed, m/s
-- fuel    seconds of burn
-- control lateral speed in the flight tube, studs/s
-- launch  ignition style, see client/Flight/LaunchFx
-- trail   { inner colour, outer colour, particle style }

export type Rocket = {
	id: string,
	name: string,
	rarity: string,
	price: number,
	currency: "coins" | "gems",
	rebirth: number,
	power: number,
	speed: number,
	fuel: number,
	control: number,
	launch: string,
	trail: { any },
	desc: { en: string, ru: string },
}

local function hex(a: string, b: string, style: string): { any }
	return { Color3.fromHex(a), Color3.fromHex(b), style }
end

local List: { Rocket } = {
	{ id = "StarterRocket", name = "Starter Rocket", rarity = "Common", price = 0, currency = "coins", rebirth = 0, power = 0.55, speed = 45, fuel = 14, control = 34, launch = "Classic", trail = hex("FFD34E", "FF6A3C", "Fire"), desc = { en = "Your first ticket to space.", ru = "Твой первый билет в космос." } },
	{ id = "MiniExplorer", name = "Mini Explorer", rarity = "Common", price = 1200, currency = "coins", rebirth = 0, power = 0.6, speed = 78, fuel = 15, control = 38, launch = "Hop", trail = hex("FFE27A", "FF8A2B", "Fire"), desc = { en = "Small, round and very curious.", ru = "Маленький, круглый и очень любопытный." } },
	{ id = "BlueComet", name = "Blue Comet", rarity = "Uncommon", price = 8500, currency = "coins", rebirth = 0, power = 0.75, speed = 140, fuel = 15, control = 44, launch = "Dart", trail = hex("BFF4FF", "397BFF", "Ice"), desc = { en = "Leaves nothing but a blue streak.", ru = "Оставляет за собой только синий след." } },
	{ id = "ThunderX", name = "Thunder X", rarity = "Uncommon", price = 42000, currency = "coins", rebirth = 0, power = 1.05, speed = 235, fuel = 16, control = 42, launch = "Thunder", trail = hex("FFF6B0", "FFC93A", "Spark"), desc = { en = "Four engines, zero patience.", ru = "Четыре двигателя и ни капли терпения." } },
	{ id = "SpaceRunner", name = "Space Runner", rarity = "Rare", price = 185000, currency = "coins", rebirth = 0, power = 0.7, speed = 385, fuel = 20, control = 50, launch = "Classic", trail = hex("FFFFFF", "FF8A2B", "Fire"), desc = { en = "A shuttle built for long distances.", ru = "Шаттл для дальних перелётов." } },
	{ id = "FalconPro", name = "Falcon Pro", rarity = "Rare", price = 720000, currency = "coins", rebirth = 0, power = 0.85, speed = 640, fuel = 20, control = 50, launch = "Precision", trail = hex("FFE9CC", "FF8A2B", "Fire"), desc = { en = "Seven engines and landing legs.", ru = "Семь двигателей и посадочные опоры." } },
	{ id = "Nebula", name = "Nebula", rarity = "Epic", price = 3000000, currency = "coins", rebirth = 0, power = 0.8, speed = 1080, fuel = 21, control = 54, launch = "Spiral", trail = hex("FFB8F0", "824DFF", "Star"), desc = { en = "Carries a piece of a real nebula.", ru = "Внутри кусочек настоящей туманности." } },
	{ id = "Titan", name = "Titan", rarity = "Epic", price = 12500000, currency = "coins", rebirth = 0, power = 0.6, speed = 1800, fuel = 25, control = 44, launch = "Heavy", trail = hex("FFD34E", "F0413F", "Smoke"), desc = { en = "Heavy. The ground remembers it.", ru = "Тяжёлый. Земля его запоминает." } },
	{ id = "GalaxyRider", name = "Galaxy Rider", rarity = "Epic", price = 40000000, currency = "coins", rebirth = 0, power = 0.95, speed = 3000, fuel = 23, control = 60, launch = "Hover", trail = hex("BFF4FF", "FF6FC1", "Star"), desc = { en = "Rides on a hyper-ring.", ru = "Летит на гиперкольце." } },
	{ id = "SolarFlare", name = "Solar Flare", rarity = "Legendary", price = 160000000, currency = "coins", rebirth = 0, power = 1.1, speed = 5100, fuel = 23, control = 58, launch = "Ignite", trail = hex("FFF1A8", "FF4A1C", "Fire"), desc = { en = "Has a small sun instead of a reactor.", ru = "Вместо реактора у неё маленькое солнце." } },
	{ id = "CosmicBeast", name = "Cosmic Beast", rarity = "Legendary", price = 650, currency = "gems", rebirth = 0, power = 1, speed = 8600, fuel = 24, control = 62, launch = "Roar", trail = hex("C8FF9C", "23C05A", "Smoke"), desc = { en = "It's not a rocket. It just agreed to fly.", ru = "Это не ракета. Он просто согласился лететь." } },
	{ id = "QuantumX", name = "Quantum X", rarity = "Legendary", price = 1900000000, currency = "coins", rebirth = 0, power = 1.2, speed = 14500, fuel = 24, control = 68, launch = "Glitch", trail = hex("FFFFFF", "65DFFF", "Cube"), desc = { en = "In two places at once.", ru = "Находится в двух местах сразу." } },
	{ id = "DarkMatter", name = "Dark Matter", rarity = "Mythic", price = 14000000000, currency = "coins", rebirth = 1, power = 1.1, speed = 25000, fuel = 26, control = 68, launch = "Implode", trail = hex("FF6FD0", "2A1458", "Star"), desc = { en = "Held together by gravity alone.", ru = "Держится только на гравитации." } },
	{ id = "Infinity", name = "Infinity", rarity = "Mythic", price = 70000000000, currency = "coins", rebirth = 2, power = 1.25, speed = 43000, fuel = 28, control = 72, launch = "Loop", trail = hex("FFFFFF", "FFD34E", "Star"), desc = { en = "Its route has no last stop.", ru = "У её маршрута нет конечной." } },
	{ id = "UniverseOne", name = "Universe One", rarity = "Secret", price = 450000000000, currency = "coins", rebirth = 3, power = 1.3, speed = 76000, fuel = 30, control = 78, launch = "BigBang", trail = hex("FFF6D0", "65DFFF", "Star"), desc = { en = "The whole universe, one rocket.", ru = "Вся вселенная в одной ракете." } },
}

local ById: { [string]: Rocket } = {}
local Index: { [string]: number } = {}
for i, rocket in List do
	ById[rocket.id] = rocket
	Index[rocket.id] = i
end

return { List = List, ById = ById, Index = Index }
