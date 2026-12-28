--!strict
-- stat: a counter from the player's profile (profile.stats) or a special getter in QuestProgress.
-- reward: coins, gems, rp; minutes = coins that the pets earn in this time; eggs = of the best level the player has reached;
--         boost = seconds of double income (server RewardService)
-- Story quests open one after another: profile.quests.story is the number of the current one, so the order may only grow at the end.
-- Five daily quests and the chest for all of them; three contracts at a time, without an end; all achievements are visible.

local Worlds = require(script.Parent.Worlds)

export type Reward = { [string]: number }
export type Quest = {
	id: string,
	icon: string,
	stat: string,
	goal: number,
	reward: Reward,
	name: { en: string, ru: string },
	desc: { en: string, ru: string },
}

local function q(id: string, icon: string, stat: string, goal: number, reward: Reward, name: { string }, desc: { string }): Quest
	return { id = id, icon = icon, stat = stat, goal = goal, reward = reward, name = { en = name[1], ru = name[2] }, desc = { en = desc[1], ru = desc[2] } }
end

local Story: { Quest } = {
	q("s1", "StarterRocket", "launches", 1, { coins = 60 }, { "Lift-off!", "Поехали!" }, { "Make your first launch", "Сделай первый запуск" }),
	q("s2", "EggEarth1", "petsHatched", 1, { coins = 80 }, { "Who Is In There?", "Кто там внутри?" }, { "Open an egg", "Открой яйцо" }),
	q(
		"s3",
		"StoneGolem",
		"yard",
		1,
		{ coins = 120, eggs = 1 },
		{ "New Resident", "Новый жилец" },
		{ "Let a pet live in your yard", "Посели питомца во дворе" }
	),
	q(
		"s4",
		"Wrench",
		"upgradesBought",
		1,
		{ coins = 200 },
		{ "First Upgrade", "Первое улучшение" },
		{ "Buy any upgrade", "Купи любое улучшение" }
	),
	q("s5", "EggEarth3", "bestDistance", 750, { coins = 400, eggs = 1 }, { "Above the Clouds", "Выше облаков" }, { "Fly 750 m high", "Поднимись на 750 м" }),
	q(
		"s6",
		"MiniExplorer",
		"rocketsOwned",
		2,
		{ gems = 15, minutes = 5 },
		{ "New Wheels", "Новый транспорт" },
		{ "Buy your second rocket", "Купи вторую ракету" }
	),
	q(
		"s7",
		"Paw",
		"yard",
		5,
		{ gems = 15, rp = 15, eggs = 2 },
		{ "Full House", "Полный двор" },
		{ "Let 5 pets live in your yard", "Посели во дворе 5 питомцев" }
	),
	q(
		"magic",
		"Magic",
		"enchants",
		1,
		{ gems = 25 },
		{ "Touch of Magic", "Немного магии" },
		{ "Enchant a pet at the altar", "Зачаруй питомца на алтаре" }
	),
	q("s8", "PlanetMoon", "worldsOpen", 2, { gems = 25, minutes = 8 }, { "The First Spark", "Первая искра" }, { "Fly to the Moon", "Долети до Луны" }),
	q(
		"s9",
		"Artifact",
		"relics",
		1,
		{ gems = 25, rp = 25 },
		{ "Archaeologist", "Археолог" },
		{ "Travel to a planet and find a relic", "Слетай на планету и найди артефакт" }
	),
	q(
		"s10",
		"PlanetCrystal",
		"worldsOpen",
		4,
		{ gems = 40, minutes = 10, eggs = 2 },
		{ "It Glows", "Всё светится" },
		{ "Fly to the Crystal Planet", "Долети до Кристальной планеты" }
	),
	q("s11", "Rebirth", "rebirths", 1, { gems = 80, rp = 50 }, { "Born Again", "Второе рождение" }, { "Make a rebirth", "Сделай перерождение" }),
	q(
		"s12",
		"UniverseOne",
		"worldsOpen",
		6,
		{ gems = 100, minutes = 15, eggs = 3 },
		{ "Explorer", "Исследователь" },
		{ "Fly to the Golden Planet", "Долети до Золотой планеты" }
	),
}

-- What Bolt asks for between the worlds. The key is the number of the world after which it comes.
local SIDE: { [number]: Quest } = {
	[7] = q("x1", "EggGolden3", "petsHatched", 60, { minutes = 10, eggs = 3 }, { "Sixty Shells", "Гора скорлупы" }, { "Open 60 eggs", "Открой 60 яиц" }),
	[8] = q(
		"x2",
		"Paw",
		"yard",
		12,
		{ gems = 60, minutes = 10 },
		{ "It Is Getting Tight", "Во дворе тесно" },
		{ "Let 12 pets live in your yard", "Посели во дворе 12 питомцев" }
	),
	[9] = q(
		"x3",
		"Rocket",
		"rocketsOwned",
		15,
		{ gems = 60, boost = 300 },
		{ "Small Fleet", "Маленький флот" },
		{ "Collect 15 rockets", "Собери 15 ракет" }
	),
	[10] = q(
		"x4",
		"TitanMech",
		"found",
		30,
		{ gems = 80, eggs = 3 },
		{ "Big Family", "Большая семья" },
		{ "Find 30 kinds of pets", "Найди 30 видов питомцев" }
	),
	[12] = q(
		"x5",
		"Magic",
		"enchants",
		12,
		{ gems = 120 },
		{ "Senior Wizard", "Старший волшебник" },
		{ "Enchant pets 12 times", "Зачаруй питомцев 12 раз" }
	),
	[13] = q(
		"x6",
		"Rebirth",
		"rebirths",
		3,
		{ gems = 120, minutes = 20 },
		{ "Nine Lives", "Девять жизней" },
		{ "Make 3 rebirths", "Сделай 3 перерождения" }
	),
	[15] = q(
		"x7",
		"Contract",
		"contracts",
		10,
		{ gems = 100, eggs = 3 },
		{ "Always On Time", "Слово держу" },
		{ "Finish 10 contracts", "Выполни 10 заказов" }
	),
	[16] = q("x8", "Rocket", "rocketsOwned", 28, { gems = 120, boost = 600 }, { "Large Fleet", "Большой флот" }, { "Collect 28 rockets", "Собери 28 ракет" }),
	[18] = q(
		"x9",
		"SkullKing",
		"found",
		60,
		{ gems = 150, eggs = 4 },
		{ "The Whole Zoo", "Целый зверинец" },
		{ "Find 60 kinds of pets", "Найди 60 видов питомцев" }
	),
	[20] = q(
		"x10",
		"Star",
		"legendaryPets",
		8,
		{ gems = 150, minutes = 25 },
		{ "Only the Best", "Только лучшие" },
		{ "Hatch 8 legendary pets", "Получи 8 легендарных питомцев" }
	),
	[22] = q(
		"x11",
		"Rebirth",
		"rebirths",
		6,
		{ gems = 200, minutes = 25 },
		{ "Again and Again", "Снова и снова" },
		{ "Make 6 rebirths", "Сделай 6 перерождений" }
	),
	[24] = q("x12", "Rocket", "rocketsOwned", 45, { gems = 200, boost = 900 }, { "Admiral", "Адмирал" }, { "Collect 45 rockets", "Собери 45 ракет" }),
	[26] = q(
		"x13",
		"Genesis",
		"found",
		90,
		{ gems = 250, eggs = 5 },
		{ "Who Counts Them?", "Кто их считает?" },
		{ "Find 90 kinds of pets", "Найди 90 видов питомцев" }
	),
}

-- One spark after another: every new world is a chapter.
local sparks = #Worlds.List - 1
for i = 7, #Worlds.List do
	local world = Worlds.List[i]
	table.insert(
		Story,
		q(
			"w" .. world.id,
			world.planet,
			"worldsOpen",
			i,
			{ gems = 30 + 10 * (i - 6), minutes = 12, eggs = 2 },
			{ `Spark {i - 1} of {sparks}`, `Искра {i - 1} из {sparks}` },
			{ `Open the world: {world.name.en}`, `Открой мир: {world.name.ru}` }
		)
	)
	if SIDE[i] then
		table.insert(Story, SIDE[i])
	end
end
table.insert(
	Story,
	q(
		"light",
		"Star",
		"firstStar",
		1,
		{ gems = 2000, minutes = 60, eggs = 10 },
		{ "Light the First Star", "Зажги Первую Звезду" },
		{ "Fly above the last level", "Поднимись выше последнего уровня" }
	)
)

---------------------------------------------------------------- contracts
-- sizes: the goals of a small, a middle and a big contract; extra: what comes with the coins and the gems
export type Template = { id: string, icon: string, stat: string, sizes: { number }, extra: string, name: { string }, desc: { string } }
local Templates: { Template } = {
	{
		id = "launches",
		icon = "Rocket",
		stat = "launches",
		sizes = { 3, 6, 12 },
		extra = "boost",
		name = { "Express Delivery", "Срочная доставка" },
		desc = { "Launch rockets", "Запусти ракету" },
	},
	{
		id = "eggs",
		icon = "Egg",
		stat = "petsHatched",
		sizes = { 3, 7, 14 },
		extra = "eggs",
		name = { "Hatchery", "Инкубатор" },
		desc = { "Open eggs", "Открой яйца" },
	},
	{
		id = "rare",
		icon = "Star",
		stat = "rarePets",
		sizes = { 1, 2, 4 },
		extra = "eggs",
		name = { "Wanted: Someone Rare", "Ищем кого-то редкого" },
		desc = { "Hatch rare pets or better", "Получи редких питомцев или лучше" },
	},
	{
		id = "boosts",
		icon = "Booster",
		stat = "boosts",
		sizes = { 2, 4, 7 },
		extra = "boost",
		name = { "Turbo Test", "Проверка турбо" },
		desc = { "Get boosts in flight", "Поймай ускорения в полёте" },
	},
	{
		id = "upgrades",
		icon = "Wrench",
		stat = "upgradesBought",
		sizes = { 3, 7, 14 },
		extra = "rp",
		name = { "Workshop", "Мастерская" },
		desc = { "Buy upgrades", "Купи улучшения" },
	},
	{
		id = "sold",
		icon = "Bag",
		stat = "petsSold",
		sizes = { 2, 5, 10 },
		extra = "rp",
		name = { "Pet Shop", "Зоомагазин" },
		desc = { "Sell pets", "Продай питомцев" },
	},
	{
		id = "magic",
		icon = "Magic",
		stat = "enchants",
		sizes = { 1, 2, 4 },
		extra = "gems",
		name = { "Spell Order", "Заказ на чары" },
		desc = { "Enchant pets", "Зачаруй питомцев" },
	},
}
local TemplateById: { [string]: Template } = {}
for _, template in Templates do
	TemplateById[template.id] = template
end
local PAY = { { minutes = 2, gems = 5 }, { minutes = 4, gems = 10 }, { minutes = 8, gems = 20 } }
local EXTRA: { [string]: { number } } = { boost = { 60, 120, 240 }, eggs = { 1, 2, 3 }, rp = { 10, 20, 40 }, gems = { 20, 40, 80 } }

-- entry: what the profile keeps, { id = "12", kind = "launches", size = 2, from = 340 }
export type Contract = { id: string, kind: string, size: number, from: number }

local function contract(entry: Contract): Quest?
	local template, size = TemplateById[entry.kind], entry.size
	local pay = PAY[size]
	if not template or not pay then
		return nil
	end
	local reward: Reward = { minutes = pay.minutes, gems = pay.gems }
	reward[template.extra] = EXTRA[template.extra][size]
	local goal = template.sizes[size]
	return q(entry.id, template.icon, template.stat, goal, reward, template.name, { `{template.desc[1]}: {goal}`, `{template.desc[2]}: {goal}` })
end

return {
	Story = Story,
	-- Counted from the moment the quest was given.
	Daily = {
		q(
			"d1",
			"StarterRocket",
			"launches",
			10,
			{ minutes = 10, gems = 10 },
			{ "Busy Day", "Рабочий день" },
			{ "Make 10 launches", "Сделай 10 запусков" }
		),
		q("d2", "EggEarth2", "petsHatched", 8, { gems = 10, eggs = 2 }, { "Mother Hen", "Хранитель яиц" }, { "Open 8 eggs", "Открой 8 яиц" }),
		q(
			"d3",
			"Star",
			"rarePets",
			2,
			{ gems = 20 },
			{ "Rare Guests", "Редкие гости" },
			{ "Hatch 2 rare pets or better", "Получи 2 редких питомцев или лучше" }
		),
		q(
			"d4",
			"Booster",
			"boosts",
			4,
			{ rp = 20, boost = 300 },
			{ "Need for Speed", "Полный вперёд" },
			{ "Get 4 boosts in flight", "Получи 4 ускорения в полёте" }
		),
		q("d5", "Bag", "petsSold", 5, { minutes = 8, gems = 10 }, { "Pet Shop", "Зоомагазин" }, { "Sell 5 pets", "Продай 5 питомцев" }),
		q("d6", "Wrench", "upgradesBought", 5, { minutes = 8, rp = 20 }, { "Mechanic", "Механик" }, { "Buy 5 upgrades", "Купи 5 улучшений" }),
		q("d7", "Gift", "gifts", 3, { gems = 15, eggs = 1 }, { "Birthday Mood", "День подарков" }, { "Open 3 gifts", "Открой 3 подарка" }),
		q(
			"d8",
			"Magic",
			"enchants",
			2,
			{ gems = 40 },
			{ "Morning Magic", "Утро волшебника" },
			{ "Enchant pets 2 times", "Зачаруй питомцев 2 раза" }
		),
		q(
			"d9",
			"Contract",
			"contracts",
			3,
			{ minutes = 12, gems = 10 },
			{ "Three Signatures", "Три подписи" },
			{ "Finish 3 contracts", "Выполни 3 заказа" }
		),
	} :: { Quest },
	DAILY_COUNT = 5,
	-- Its goal is to take all the other rewards of the day.
	Chest = q(
		"chest",
		"Trophy",
		"dailyDone",
		5,
		{ minutes = 30, gems = 50, eggs = 3 },
		{ "Perfect Day", "Идеальный день" },
		{ "Finish all quests of the day", "Выполни все задания дня" }
	),
	Templates = Templates,
	contract = contract,
	CONTRACTS = 3, -- at the same time
	Achievements = {
		q("a1", "StarterRocket", "launches", 100, { gems = 50 }, { "Veteran", "Ветеран" }, { "100 launches", "100 запусков" }),
		q("a2", "FalconPro", "launches", 1000, { gems = 300 }, { "Space Legend", "Легенда космоса" }, { "1000 launches", "1000 запусков" }),
		q("a3", "Medal", "bestDistance", 100000, { gems = 50 }, { "100 km Club", "Клуб 100 км" }, { "Fly 100 km high", "Поднимись на 100 км" }),
		q("a4", "SolarFlare", "bestDistance", 5000000, { gems = 150 }, { "Beyond", "За гранью" }, { "Fly 5000 km high", "Поднимись на 5000 км" }),
		q("a5", "EggMoon2", "petsHatched", 100, { gems = 80, eggs = 3 }, { "Egg Lover", "Яичница отменяется" }, { "Open 100 eggs", "Открой 100 яиц" }),
		q("a19", "EggOrigin5", "petsHatched", 1000, { gems = 500, eggs = 10 }, { "Egg Mountain", "Яичная гора" }, { "Open 1000 eggs", "Открой 1000 яиц" }),
		q(
			"a6",
			"SkyGriffin",
			"legendaryPets",
			1,
			{ gems = 50 },
			{ "Lucky One", "Счастливчик" },
			{ "Hatch a legendary pet", "Получи легендарного питомца" }
		),
		q(
			"a20",
			"Kraken",
			"legendaryPets",
			25,
			{ gems = 300 },
			{ "Luck Is a Habit", "Везение как привычка" },
			{ "Hatch 25 legendary pets", "Получи 25 легендарных питомцев" }
		),
		q(
			"a7",
			"Artifact",
			"relics",
			30,
			{ gems = 150, rp = 150 },
			{ "Every Stone", "Под каждым камнем" },
			{ "Find 30 relics", "Найди 30 артефактов" }
		),
		q(
			"a15",
			"Artifact",
			"relics",
			150,
			{ gems = 800, rp = 1000 },
			{ "Museum", "Музей вселенной" },
			{ "Find all 150 relics", "Найди все 150 артефактов" }
		),
		q("a8", "Titan", "rocketsOwned", 10, { gems = 80 }, { "Collector", "Коллекционер" }, { "Collect 10 rockets", "Собери 10 ракет" }),
		q("a17", "VoidEye", "rocketsOwned", 30, { gems = 400 }, { "Whole Fleet", "Целый флот" }, { "Collect 30 rockets", "Собери 30 ракет" }),
		q(
			"a21",
			"Creator",
			"rocketsOwned",
			60,
			{ gems = 1500 },
			{ "Every Rocket There Is", "Все до одной" },
			{ "Collect all 60 rockets", "Собери все 60 ракет" }
		),
		q("a9", "Trophy", "raceWins", 3, { gems = 60 }, { "Racer", "Гонщик" }, { "Win 3 space races", "Выиграй 3 космические гонки" }),
		q("a10", "Meteor", "meteors", 50, { gems = 50 }, { "Meteor Rain", "Под метеоритами" }, { "Collect 50 meteors", "Собери 50 метеоритов" }),
		q(
			"a11",
			"Paw",
			"found",
			12,
			{ gems = 60 },
			{ "Monster Tamer", "Повелитель чудовищ" },
			{ "Find 12 kinds of pets", "Найди 12 видов питомцев" }
		),
		q("a12", "EmeraldDragon", "found", 36, { gems = 300 }, { "Noah", "Все на борту" }, { "Find 36 kinds of pets", "Найди 36 видов питомцев" }),
		q(
			"a16",
			"VoidGod",
			"found",
			180,
			{ gems = 3000 },
			{ "Everybody Is Here", "Все в сборе" },
			{ "Find all 180 kinds of pets", "Найди все 180 видов питомцев" }
		),
		q("a13", "Magic", "enchants", 25, { gems = 100 }, { "Archmage", "Архимаг" }, { "Enchant pets 25 times", "Зачаруй питомцев 25 раз" }),
		q(
			"a14",
			"Sun",
			"strongEnchants",
			1,
			{ gems = 40 },
			{ "Chosen by Light", "Избранник света" },
			{ "Get Radiance, Rainbow or Cosmos", "Получи Сияние, Радугу или Космос" }
		),
		q("a18", "Gift", "gifts", 50, { gems = 150 }, { "Every Day a Holiday", "Каждый день праздник" }, { "Open 50 gifts", "Открой 50 подарков" }),
		q(
			"a22",
			"Contract",
			"contracts",
			20,
			{ gems = 100, minutes = 20 },
			{ "Reliable Pilot", "Надёжный пилот" },
			{ "Finish 20 contracts", "Выполни 20 заказов" }
		),
		q(
			"a23",
			"Contract",
			"contracts",
			100,
			{ gems = 400, minutes = 60 },
			{ "Best in the Galaxy", "Лучший в галактике" },
			{ "Finish 100 contracts", "Выполни 100 заказов" }
		),
		q("a24", "PlanetVoid", "worldsOpen", 20, { gems = 500 }, { "Edge of the Map", "Край карты" }, { "Open 20 worlds", "Открой 20 миров" }),
		q(
			"a25",
			"PlanetOrigin",
			"worldsOpen",
			30,
			{ gems = 1000 },
			{ "The Whole Universe", "Вся вселенная" },
			{ "Open all 30 worlds", "Открой все 30 миров" }
		),
	} :: { Quest },
}
