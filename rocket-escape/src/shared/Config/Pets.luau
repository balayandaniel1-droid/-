--!strict
-- Every world has six pets, from Common to Mythic. They come out of the eggs of their world (Eggs.luau),
-- stand on the base and earn coins. income = coins per second without upgrades.

export type Pet = { id: string, world: string, rarity: string, rank: number, income: number, name: { en: string, ru: string } }

-- How much a pet of this rarity earns, and how many times more the pets of the next worlds earn.
local RARITY = { { "Common", 2 }, { "Uncommon", 4 }, { "Rare", 7 }, { "Epic", 15 }, { "Legendary", 36 }, { "Mythic", 90 } }
local WORLD: { [string]: number } = { Earth = 1, Moon = 5, Mars = 25, Crystal = 125, Ice = 650, Golden = 3500 }

local List: { Pet } = {}
local ById: { [string]: Pet } = {}
local ByWorld: { [string]: { Pet } } = {}

-- names: the six pets of a world, { id, English, Russian }
local function world(id: string, names: { { string } })
	ByWorld[id] = {}
	for rank, entry in names do
		local pet: Pet = {
			id = entry[1],
			world = id,
			rarity = RARITY[rank][1] :: string,
			rank = rank,
			income = RARITY[rank][2] :: number * WORLD[id],
			name = { en = entry[2], ru = entry[3] },
		}
		table.insert(List, pet)
		table.insert(ByWorld[id], pet)
		ById[pet.id] = pet
	end
end

world("Earth", {
	{ "Chick", "Chick", "Цыплёнок" },
	{ "Piglet", "Piglet", "Поросёнок" },
	{ "SpaceCat", "Space Cat", "Космокот" },
	{ "Panda", "Panda", "Панда" },
	{ "CometPup", "Comet Pup", "Щенок-комета" },
	{ "Unicorn", "Unicorn", "Единорог" },
})
world("Moon", {
	{ "MoonMouse", "Moon Mouse", "Лунная мышь" },
	{ "MoonBunny", "Moon Bunny", "Лунный кролик" },
	{ "MiniAstronaut", "Mini Astronaut", "Мини-космонавт" },
	{ "MoonOwl", "Moon Owl", "Лунная сова" },
	{ "LunarWolf", "Lunar Wolf", "Лунный волк" },
	{ "MoonWhale", "Moon Whale", "Лунный кит" },
})
world("Mars", {
	{ "MarsCrab", "Mars Crab", "Марсианский краб" },
	{ "BabyAlien", "Baby Alien", "Малыш-пришелец" },
	{ "AsteroidTurtle", "Asteroid Turtle", "Черепаха-астероид" },
	{ "StarRobot", "Star Robot", "Звёздный робот" },
	{ "LavaLizard", "Lava Lizard", "Лавовая ящерица" },
	{ "SolarPhoenix", "Solar Phoenix", "Солнечный феникс" },
})
world("Crystal", {
	{ "CrystalSnail", "Crystal Snail", "Кристальная улитка" },
	{ "CrystalHedgehog", "Crystal Hedgehog", "Кристальный ёж" },
	{ "CrystalBat", "Crystal Bat", "Кристальный нетопырь" },
	{ "CrystalAxolotl", "Crystal Axolotl", "Кристальный аксолотль" },
	{ "GalaxyFox", "Galaxy Fox", "Галактическая лиса" },
	{ "CrystalStag", "Crystal Stag", "Кристальный олень" },
})
world("Ice", {
	{ "Penguin", "Penguin", "Пингвин" },
	{ "Seal", "Seal", "Тюлень" },
	{ "PolarBear", "Polar Bear", "Белый медведь" },
	{ "Yeti", "Yeti", "Йети" },
	{ "Mammoth", "Mammoth", "Мамонт" },
	{ "CosmicDragon", "Cosmic Dragon", "Космический дракон" },
})
world("Golden", {
	{ "GoldenBee", "Golden Bee", "Золотая пчела" },
	{ "GoldenFrog", "Golden Frog", "Золотая жаба" },
	{ "LuckyCat", "Lucky Cat", "Кот удачи" },
	{ "GoldenLion", "Golden Lion", "Золотой лев" },
	{ "Sphinx", "Sphinx", "Сфинкс" },
	{ "NebulaMonster", "Nebula Monster", "Монстр туманности" },
})

return {
	List = List,
	ById = ById,
	ByWorld = ByWorld,
	SELL_SECONDS = 45, -- a pet is sold for what it earns in this time
	FOUND_BONUS = 0.02, -- every kind of pet in the collection adds this share to the income of all pets
}
