--!strict
-- Every world has six creatures, from Common to Mythic. They come out of the eggs of their world (Eggs.luau),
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
	{ "StoneGolem", "Stone Golem", "Каменный голем" },
	{ "Thornback", "Thornback", "Шипохвост" },
	{ "Treant", "Ancient Guardian", "Древний страж" },
	{ "Stormhorn", "Stormhorn", "Грозорог" },
	{ "SkyGriffin", "Sky Griffin", "Небесный грифон" },
	{ "EmeraldDragon", "Emerald Dragon", "Изумрудный дракон" },
})
world("Moon", {
	{ "MoonBeetle", "Moon Beetle", "Лунный жук-рогач" },
	{ "LunarKnight", "Lunar Knight", "Лунный рыцарь" },
	{ "MoonFang", "Moon Fang", "Лунный клык" },
	{ "EclipseReaper", "Eclipse Reaper", "Жнец затмения" },
	{ "MoonColossus", "Moon Colossus", "Лунный колосс" },
	{ "StarLeviathan", "Star Leviathan", "Звёздный левиафан" },
})
world("Mars", {
	{ "MagmaScorpion", "Magma Scorpion", "Магмовый скорпион" },
	{ "WarMech", "War Mech", "Боевой робот" },
	{ "LavaGolem", "Lava Golem", "Лавовый голем" },
	{ "Cerberus", "Cerberus", "Цербер" },
	{ "Ifrit", "Ifrit", "Ифрит" },
	{ "SolarPhoenix", "Solar Phoenix", "Солнечный феникс" },
})
world("Crystal", {
	{ "CrystalMantis", "Crystal Mantis", "Кристальный богомол" },
	{ "PrismSpirit", "Prism Spirit", "Дух призмы" },
	{ "CrystalRhino", "Crystal Rhino", "Кристальный носорог" },
	{ "AmethystKnight", "Amethyst Knight", "Аметистовый рыцарь" },
	{ "CrystalHydra", "Crystal Hydra", "Кристальная гидра" },
	{ "CrystalDragon", "Crystal Dragon", "Кристальный дракон" },
})
world("Ice", {
	{ "IceFang", "Ice Fang", "Ледяной саблезуб" },
	{ "IceGolem", "Ice Golem", "Ледяной голем" },
	{ "YetiChief", "Yeti Chief", "Вождь йети" },
	{ "WarMammoth", "War Mammoth", "Боевой мамонт" },
	{ "FrostKing", "Frost King", "Ледяной король" },
	{ "FrostDragon", "Frost Dragon", "Ледяной дракон" },
})
world("Golden", {
	{ "GoldCobra", "Golden Cobra", "Золотая кобра" },
	{ "AnubisGuard", "Anubis Guard", "Страж Анубис" },
	{ "SunLion", "Sun Lion", "Солнечный лев" },
	{ "GoldMinotaur", "Golden Minotaur", "Золотой минотавр" },
	{ "PharaohTitan", "Pharaoh Titan", "Титан-фараон" },
	{ "GalaxyDragon", "Galaxy Dragon", "Дракон галактики" },
})

return {
	List = List,
	ById = ById,
	ByWorld = ByWorld,
	SELL_SECONDS = 45, -- a pet is sold for what it earns in this time
	FOUND_BONUS = 0.02, -- every kind of pet in the collection adds this share to the income of all pets
}
