--!strict
-- Bonus kinds: coins (coin multiplier), fuel (burn time), speed (top speed), research (RP), magnet (pickup radius).
-- Capsules are bought with coins earned in the game only; their chances are shown in the UI.

export type Pet = { id: string, name: string, rarity: string, bonus: { [string]: number } }
export type Capsule = {
	id: string,
	model: string,
	name: { en: string, ru: string },
	price: number,
	world: string,
	pets: { { any } },
}

local List: { Pet } = {
	{ id = "BabyAlien", name = "Baby Alien", rarity = "Common", bonus = { coins = 0.08 } },
	{ id = "MoonBunny", name = "Moon Bunny", rarity = "Common", bonus = { fuel = 0.03 } },
	{ id = "SpaceCat", name = "Space Cat", rarity = "Uncommon", bonus = { coins = 0.14 } },
	{ id = "CometPup", name = "Comet Pup", rarity = "Uncommon", bonus = { speed = 0.05 } },
	{ id = "MiniAstronaut", name = "Mini Astronaut", rarity = "Rare", bonus = { coins = 0.15, research = 0.15 } },
	{ id = "AsteroidTurtle", name = "Asteroid Turtle", rarity = "Rare", bonus = { fuel = 0.08 } },
	{ id = "StarRobot", name = "Star Robot", rarity = "Epic", bonus = { magnet = 0.35, coins = 0.2 } },
	{ id = "GalaxyFox", name = "Galaxy Fox", rarity = "Epic", bonus = { coins = 0.4 } },
	{ id = "CrystalAxolotl", name = "Crystal Axolotl", rarity = "Legendary", bonus = { coins = 0.45, research = 0.4 } },
	{ id = "SolarPhoenix", name = "Solar Phoenix", rarity = "Legendary", bonus = { speed = 0.15, fuel = 0.1 } },
	{ id = "CosmicDragon", name = "Cosmic Dragon", rarity = "Mythic", bonus = { coins = 1, speed = 0.1 } },
	{ id = "NebulaMonster", name = "Nebula Monster", rarity = "Secret", bonus = { coins = 2, fuel = 0.12, magnet = 0.3 } },
}

-- { pet, weight in % }
local Capsules: { Capsule } = {
	{
		id = "Orbit",
		model = "CapsuleOrbit",
		name = { en = "Orbit Capsule", ru = "Орбитальная капсула" },
		price = 1500,
		world = "Earth",
		pets = { { "BabyAlien", 38 }, { "MoonBunny", 34 }, { "SpaceCat", 14 }, { "CometPup", 9 }, { "MiniAstronaut", 4 }, { "StarRobot", 1 } },
	},
	{
		id = "Crystal",
		model = "CapsuleCrystal",
		name = { en = "Crystal Capsule", ru = "Кристальная капсула" },
		price = 2500000,
		world = "Crystal",
		pets = { { "CometPup", 40 }, { "AsteroidTurtle", 30 }, { "MiniAstronaut", 15 }, { "GalaxyFox", 9 }, { "StarRobot", 4.5 }, { "CrystalAxolotl", 1.5 } },
	},
	{
		id = "Golden",
		model = "CapsuleGolden",
		name = { en = "Golden Capsule", ru = "Золотая капсула" },
		price = 2000000000,
		world = "Golden",
		pets = { { "GalaxyFox", 45 }, { "StarRobot", 30 }, { "CrystalAxolotl", 12 }, { "SolarPhoenix", 9.4 }, { "CosmicDragon", 3 }, { "NebulaMonster", 0.6 } },
	},
}

local ById: { [string]: Pet } = {}
for _, pet in List do
	ById[pet.id] = pet
end
local CapsuleById: { [string]: Capsule } = {}
for _, capsule in Capsules do
	CapsuleById[capsule.id] = capsule
end

return { List = List, ById = ById, Capsules = Capsules, CapsuleById = CapsuleById, RELEASE_GEMS = 1 }
