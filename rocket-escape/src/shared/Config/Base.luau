--!strict
-- Personal base: a level opens more places for pets in the yard (stands) and for decorations (slots).
export type Decor = { id: string, model: string, scale: number, price: number, currency: "coins" | "gems", level: number, name: { en: string, ru: string } }

return {
	Levels = {
		{ price = 0, stands = 4, slots = 2 },
		{ price = 800, stands = 6, slots = 4 },
		{ price = 30000, stands = 8, slots = 5 },
		{ price = 2500000, stands = 10, slots = 6 },
		{ price = 250000000, stands = 11, slots = 8 },
	},
	Decor = {
		{ id = "planter", model = "Planter", scale = 1, price = 400, currency = "coins", level = 1, name = { en = "Mushroom Bed", ru = "Грибная клумба" } },
		{ id = "lamp", model = "Lamp", scale = 1, price = 600, currency = "coins", level = 1, name = { en = "Street Lamp", ru = "Фонарь" } },
		{ id = "mushroom", model = "MushroomSmall", scale = 1.6, price = 2500, currency = "coins", level = 1, name = { en = "Big Mushroom", ru = "Большой гриб" } },
		{ id = "dish", model = "Dish", scale = 0.9, price = 9000, currency = "coins", level = 2, name = { en = "Radar", ru = "Радар" } },
		{ id = "rover", model = "Rover", scale = 1, price = 150000, currency = "coins", level = 2, name = { en = "Rover", ru = "Луноход" } },
		{ id = "crystal", model = "CrystalCluster", scale = 0.7, price = 25, currency = "gems", level = 2, name = { en = "Crystals", ru = "Кристаллы" } },
		{ id = "globe", model = "HoloGlobe", scale = 0.6, price = 60, currency = "gems", level = 3, name = { en = "Hologlobe", ru = "Гологлобус" } },
		{ id = "astrolabe", model = "Astrolabe", scale = 0.45, price = 120, currency = "gems", level = 3, name = { en = "Astrolabe", ru = "Астролябия" } },
		{ id = "tree", model = "GoldTree", scale = 0.9, price = 200, currency = "gems", level = 4, name = { en = "Golden Tree", ru = "Золотое дерево" } },
		{ id = "obelisk", model = "Obelisk", scale = 0.4, price = 2000000000, currency = "coins", level = 4, name = { en = "Obelisk", ru = "Обелиск" } },
	} :: { Decor },
}
