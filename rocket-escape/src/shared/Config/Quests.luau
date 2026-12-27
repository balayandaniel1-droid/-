--!strict
-- stat: a counter from the player's profile (profile.stats) or a special getter in QuestProgress.
-- Story quests open one after another, dailies are picked at random, achievements are all visible.

export type Quest = {
	id: string,
	icon: string,
	stat: string,
	goal: number,
	reward: { [string]: number },
	name: { en: string, ru: string },
	desc: { en: string, ru: string },
}

local function q(id: string, icon: string, stat: string, goal: number, reward: { [string]: number }, name: { string }, desc: { string }): Quest
	return { id = id, icon = icon, stat = stat, goal = goal, reward = reward, name = { en = name[1], ru = name[2] }, desc = { en = desc[1], ru = desc[2] } }
end

return {
	Story = {
		q("s1", "StarterRocket", "launches", 1, { coins = 20 }, { "Lift-off!", "Поехали!" }, { "Make your first launch", "Сделай первый запуск" }),
		q("s2", "EggEarth1", "petsHatched", 1, { coins = 30 }, { "Who Is In There?", "Кто там внутри?" }, { "Open an egg", "Открой яйцо" }),
		q(
			"s3",
			"StoneGolem",
			"stands",
			1,
			{ coins = 40 },
			{ "New Resident", "Новый жилец" },
			{ "Put a pet on your base", "Поставь питомца на базу" }
		),
		q(
			"s4",
			"Wrench",
			"upgradesBought",
			1,
			{ coins = 60 },
			{ "First Upgrade", "Первое улучшение" },
			{ "Buy any upgrade", "Купи любое улучшение" }
		),
		q("s5", "EggEarth3", "bestDistance", 750, { coins = 150 }, { "Above the Clouds", "Выше облаков" }, { "Fly 750 m high", "Поднимись на 750 м" }),
		q(
			"s6",
			"MiniExplorer",
			"rocketsOwned",
			2,
			{ gems = 10 },
			{ "New Wheels", "Новый транспорт" },
			{ "Buy your second rocket", "Купи вторую ракету" }
		),
		q(
			"s7",
			"Paw",
			"stands",
			5,
			{ gems = 10, rp = 10 },
			{ "Full House", "Полный двор" },
			{ "Put 5 pets on your base", "Поставь на базу 5 питомцев" }
		),
		q(
			"s13",
			"Magic",
			"enchants",
			1,
			{ gems = 10 },
			{ "Touch of Magic", "Немного магии" },
			{ "Enchant a pet at the altar", "Зачаруй питомца на алтаре" }
		),
		q(
			"s8",
			"PlanetMoon",
			"worldsOpen",
			2,
			{ gems = 15, rp = 10 },
			{ "One Small Step", "Один маленький шаг" },
			{ "Fly to the Moon", "Долети до Луны" }
		),
		q(
			"s9",
			"Artifact",
			"relics",
			5,
			{ gems = 20, rp = 20 },
			{ "Archaeologist", "Археолог" },
			{ "Find 5 hidden relics on planets", "Найди 5 космических артефактов" }
		),
		q(
			"s10",
			"PlanetCrystal",
			"worldsOpen",
			4,
			{ gems = 30, rp = 30 },
			{ "It Glows", "Всё светится" },
			{ "Fly to the Crystal Planet", "Долети до Кристальной планеты" }
		),
		q("s11", "Rebirth", "rebirths", 1, { gems = 50, rp = 50 }, { "Born Again", "Второе рождение" }, { "Make a rebirth", "Сделай Rebirth" }),
		q(
			"s12",
			"UniverseOne",
			"worldsOpen",
			6,
			{ gems = 150, rp = 150 },
			{ "Explorer", "Исследователь" },
			{ "Discover all six worlds", "Открой все шесть миров" }
		),
	} :: { Quest },
	-- Counted from the moment the quest was given.
	Daily = {
		q("d1", "StarterRocket", "launches", 10, { gems = 8 }, { "Busy Day", "Рабочий день" }, { "Make 10 launches", "Сделай 10 запусков" }),
		q("d2", "EggEarth2", "petsHatched", 8, { gems = 8 }, { "Mother Hen", "Хранитель яиц" }, { "Open 8 eggs", "Открой 8 яиц" }),
		q(
			"d3",
			"Star",
			"rarePets",
			2,
			{ gems = 10 },
			{ "Rare Guests", "Редкие гости" },
			{ "Hatch 2 rare pets or better", "Получи 2 редких питомцев или лучше" }
		),
		q(
			"d4",
			"Booster",
			"boosts",
			4,
			{ rp = 15 },
			{ "Need for Speed", "Полный вперёд" },
			{ "Get 4 boosts in flight", "Получи 4 ускорения в полёте" }
		),
		q("d5", "Bag", "petsSold", 5, { gems = 8 }, { "Pet Shop", "Зоомагазин" }, { "Sell 5 pets", "Продай 5 питомцев" }),
		q("d6", "Wrench", "upgradesBought", 5, { rp = 15 }, { "Mechanic", "Механик" }, { "Buy 5 upgrades", "Купи 5 улучшений" }),
		q(
			"d7",
			"Coin",
			"collects",
			10,
			{ gems = 8 },
			{ "Pay Day", "День зарплаты" },
			{ "Collect coins from pets 10 times", "Собери монеты у питомцев 10 раз" }
		),
	} :: { Quest },
	DAILY_COUNT = 3,
	Achievements = {
		q("a1", "StarterRocket", "launches", 100, { gems = 30 }, { "Veteran", "Ветеран" }, { "100 launches", "100 запусков" }),
		q("a2", "FalconPro", "launches", 1000, { gems = 150 }, { "Space Legend", "Легенда космоса" }, { "1000 launches", "1000 запусков" }),
		q("a3", "Medal", "bestDistance", 100000, { gems = 40 }, { "100 km Club", "Клуб 100 км" }, { "Fly 100 km high", "Поднимись на 100 км" }),
		q("a4", "SolarFlare", "bestDistance", 5000000, { gems = 150 }, { "Beyond", "За гранью" }, { "Fly 5000 km high", "Поднимись на 5000 км" }),
		q("a5", "EggMoon2", "petsHatched", 100, { gems = 60 }, { "Egg Lover", "Яичница отменяется" }, { "Open 100 eggs", "Открой 100 яиц" }),
		q(
			"a6",
			"SkyGriffin",
			"legendaryPets",
			1,
			{ gems = 40 },
			{ "Lucky One", "Счастливчик" },
			{ "Hatch a legendary pet", "Получи легендарного питомца" }
		),
		q(
			"a7",
			"Artifact",
			"relics",
			30,
			{ gems = 120, rp = 150 },
			{ "Every Stone", "Под каждым камнем" },
			{ "Find all 30 relics", "Найди все 30 артефактов" }
		),
		q("a8", "Titan", "rocketsOwned", 10, { gems = 80 }, { "Collector", "Коллекционер" }, { "Own 10 rockets", "Собери 10 ракет" }),
		q("a9", "Trophy", "raceWins", 3, { gems = 50 }, { "Racer", "Гонщик" }, { "Win 3 space races", "Выиграй 3 космические гонки" }),
		q("a10", "Meteor", "meteors", 50, { gems = 40 }, { "Meteor Rain", "Под метеоритами" }, { "Collect 50 meteors", "Собери 50 метеоритов" }),
		q(
			"a11",
			"Paw",
			"found",
			12,
			{ gems = 50 },
			{ "Monster Tamer", "Повелитель чудовищ" },
			{ "Find 12 kinds of pets", "Найди 12 видов питомцев" }
		),
		q(
			"a12",
			"EmeraldDragon",
			"found",
			36,
			{ gems = 300 },
			{ "Noah", "Все на борту" },
			{ "Find all 36 kinds of pets", "Найди все 36 видов питомцев" }
		),
		q("a13", "Magic", "enchants", 25, { gems = 60 }, { "Archmage", "Архимаг" }, { "Enchant pets 25 times", "Зачаруй питомцев 25 раз" }),
		q(
			"a14",
			"Sun",
			"strongEnchants",
			1,
			{ gems = 30 },
			{ "Chosen by Light", "Избранник света" },
			{ "Get Radiance, Rainbow or Cosmos", "Получи Сияние, Радугу или Космос" }
		),
	} :: { Quest },
}
