--!strict
-- stat: a counter from the player's profile (profile.stats) or a special getter in QuestService.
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

local function q(id, icon, stat, goal, reward, nameEn, nameRu, descEn, descRu): Quest
	return { id = id, icon = icon, stat = stat, goal = goal, reward = reward, name = { en = nameEn, ru = nameRu }, desc = { en = descEn, ru = descRu } }
end

return {
	Story = {
		q("s1", "StarterRocket", "launches", 1, { coins = 100 }, "Lift-off!", "Поехали!", "Make your first launch", "Сделай первый запуск"),
		q(
			"s2",
			"IconWrench",
			"upgradesBought",
			1,
			{ coins = 150 },
			"First Upgrade",
			"Первое улучшение",
			"Buy any upgrade",
			"Купи любое улучшение"
		),
		q(
			"s3",
			"SpaceRing",
			"bestDistance",
			500,
			{ coins = 250 },
			"Above the Clouds",
			"Выше облаков",
			"Fly 500 m in one flight",
			"Пролети 500 м за один полёт"
		),
		q(
			"s4",
			"Coin",
			"coinsCollected",
			100,
			{ coins = 300, gems = 5 },
			"Coin Hunter",
			"Охотник за монетами",
			"Pick up 100 coins in flight",
			"Собери 100 монет в полёте"
		),
		q(
			"s5",
			"MiniExplorer",
			"rocketsOwned",
			2,
			{ coins = 500, gems = 5 },
			"New Wheels",
			"Новый транспорт",
			"Buy your second rocket",
			"Купи вторую ракету"
		),
		q("s6", "IconPaw", "petsHatched", 1, { gems = 10 }, "Not Alone", "Больше не один", "Open a pet capsule", "Открой капсулу с питомцем"),
		q("s7", "PlanetMoon", "worldsOpen", 2, { gems = 15, rp = 10 }, "One Small Step", "Один маленький шаг", "Open the Moon", "Открой Луну"),
		q(
			"s8",
			"Artifact",
			"relics",
			5,
			{ gems = 20, rp = 20 },
			"Archaeologist",
			"Археолог",
			"Find 5 hidden relics on planets",
			"Найди 5 космических артефактов"
		),
		q("s9", "IconRebirth", "rebirths", 1, { gems = 50, rp = 50 }, "Born Again", "Второе рождение", "Make a rebirth", "Сделай Rebirth"),
		q(
			"s10",
			"UniverseOne",
			"worldsOpen",
			6,
			{ gems = 150, rp = 150 },
			"Explorer",
			"Исследователь",
			"Open all six worlds",
			"Открой все шесть миров"
		),
	} :: { Quest },
	-- Counted from the moment the quest was given.
	Daily = {
		q("d1", "StarterRocket", "launches", 10, { gems = 8 }, "Busy Day", "Рабочий день", "Make 10 launches", "Сделай 10 запусков"),
		q("d2", "SpaceRing", "rings", 25, { gems = 8 }, "Through the Hoop", "В самое кольцо", "Fly through 25 rings", "Пролети через 25 колец"),
		q(
			"d3",
			"Coin",
			"coinsCollected",
			250,
			{ gems = 8 },
			"Pocket Change",
			"Мелочь в карман",
			"Pick up 250 coins in flight",
			"Собери 250 монет в полёте"
		),
		q("d4", "FuelOrb", "orbs", 20, { rp = 15 }, "Refuel", "Дозаправка", "Collect 20 fuel orbs", "Собери 20 топливных сфер"),
		q("d5", "Booster", "boosters", 12, { rp = 15 }, "Need for Speed", "Полный вперёд", "Use 12 boosters", "Пролети 12 ускорителей"),
		q(
			"d6",
			"GiftCloud",
			"clouds",
			8,
			{ gems = 10 },
			"Head in the Clouds",
			"Голова в облаках",
			"Catch 8 gift clouds",
			"Поймай 8 призовых облаков"
		),
		q(
			"d7",
			"IconStar",
			"perfects",
			3,
			{ gems = 10 },
			"Right on Time",
			"Точно вовремя",
			"Make 3 perfect launches",
			"Сделай 3 идеальных старта"
		),
	} :: { Quest },
	DAILY_COUNT = 3,
	Achievements = {
		q("a1", "StarterRocket", "launches", 100, { gems = 30 }, "Veteran", "Ветеран", "100 launches", "100 запусков"),
		q("a2", "FalconPro", "launches", 1000, { gems = 150 }, "Space Legend", "Легенда космоса", "1000 launches", "1000 запусков"),
		q("a3", "SpaceRing", "bestDistance", 100000, { gems = 40 }, "100 km Club", "Клуб 100 км", "Fly 100 km in one flight", "Пролети 100 км за полёт"),
		q("a4", "SolarFlare", "bestDistance", 5000000, { gems = 150 }, "Beyond", "За гранью", "Fly 5000 km in one flight", "Пролети 5000 км за полёт"),
		q("a5", "IconPaw", "petsHatched", 25, { gems = 40 }, "Zoo Keeper", "Хозяин зоопарка", "Open 25 capsules", "Открой 25 капсул"),
		q("a6", "GalaxyFox", "rarePets", 1, { gems = 25 }, "Lucky One", "Счастливчик", "Get a rare pet or better", "Получи редкого питомца"),
		q(
			"a7",
			"Artifact",
			"relics",
			30,
			{ gems = 120, rp = 150 },
			"Every Stone",
			"Под каждым камнем",
			"Find all 30 relics",
			"Найди все 30 артефактов"
		),
		q("a8", "Titan", "rocketsOwned", 10, { gems = 80 }, "Collector", "Коллекционер", "Own 10 rockets", "Собери 10 ракет"),
		q("a9", "IconTrophy", "raceWins", 3, { gems = 50 }, "Racer", "Гонщик", "Win 3 space races", "Выиграй 3 космические гонки"),
		q("a10", "Meteor", "meteors", 50, { gems = 40 }, "Meteor Rain", "Под метеоритами", "Collect 50 meteors", "Собери 50 метеоритов"),
	} :: { Quest },
}
