--!strict
-- Every world has five levels of height, every level its own egg.
-- A flight brings the egg of the highest level it reached. Eggs are never sold.
local Worlds = require(script.Parent.Worlds)
local Pets = require(script.Parent.Pets)

export type Egg = {
	id: string, -- "Moon3"
	index: number, -- 1 .. 150 from the ground up
	world: string,
	level: number, -- 1 .. 5
	from: number, -- height in metres where the level begins
	model: string,
	name: { en: string, ru: string },
}

local LEVELS = 5
local NAMES: { [string]: { { string } } } = {
	Earth = {
		{ "Meadow Egg", "Луговое яйцо" },
		{ "Cloud Egg", "Облачное яйцо" },
		{ "Flower Egg", "Цветочное яйцо" },
		{ "Rainbow Egg", "Радужное яйцо" },
		{ "Orbit Egg", "Орбитальное яйцо" },
	},
	Moon = {
		{ "Crater Egg", "Кратерное яйцо" },
		{ "Cheese Egg", "Сырное яйцо" },
		{ "Night Egg", "Ночное яйцо" },
		{ "Astronaut Egg", "Яйцо космонавта" },
		{ "Eclipse Egg", "Яйцо затмения" },
	},
	Mars = {
		{ "Dune Egg", "Песчаное яйцо" },
		{ "Alien Egg", "Яйцо пришельца" },
		{ "Boulder Egg", "Каменное яйцо" },
		{ "Lava Egg", "Лавовое яйцо" },
		{ "Fire Egg", "Огненное яйцо" },
	},
	Crystal = {
		{ "Amethyst Egg", "Аметистовое яйцо" },
		{ "Mushroom Egg", "Грибное яйцо" },
		{ "Geode Egg", "Яйцо-жеода" },
		{ "Neon Egg", "Неоновое яйцо" },
		{ "Diamond Egg", "Алмазное яйцо" },
	},
	Ice = {
		{ "Snowman Egg", "Яйцо-снеговик" },
		{ "Frost Egg", "Морозное яйцо" },
		{ "Sweater Egg", "Яйцо в свитере" },
		{ "Icicle Egg", "Ледяное яйцо" },
		{ "Aurora Egg", "Яйцо сияния" },
	},
	Golden = {
		{ "Honey Egg", "Медовое яйцо" },
		{ "Treasure Egg", "Яйцо сокровищ" },
		{ "Pharaoh Egg", "Яйцо фараона" },
		{ "Sun Egg", "Солнечное яйцо" },
		{ "Royal Egg", "Королевское яйцо" },
	},
	Toxic = {
		{ "Slime Egg", "Слизистое яйцо" },
		{ "Spore Egg", "Яйцо со спорами" },
		{ "Mould Egg", "Плесневое яйцо" },
		{ "Acid Egg", "Кислотное яйцо" },
		{ "Mutant Egg", "Яйцо мутанта" },
	},
	Candy = {
		{ "Caramel Egg", "Карамельное яйцо" },
		{ "Marshmallow Egg", "Зефирное яйцо" },
		{ "Sprinkle Egg", "Яйцо с посыпкой" },
		{ "Lollipop Egg", "Леденцовое яйцо" },
		{ "Cake Egg", "Тортовое яйцо" },
	},
	Coral = {
		{ "Bubble Egg", "Пузырчатое яйцо" },
		{ "Shell Egg", "Ракушечное яйцо" },
		{ "Wave Egg", "Яйцо волны" },
		{ "Pearl Egg", "Жемчужное яйцо" },
		{ "Abyss Egg", "Яйцо бездны" },
	},
	Volcano = {
		{ "Ash Egg", "Пепельное яйцо" },
		{ "Basalt Egg", "Базальтовое яйцо" },
		{ "Ember Egg", "Угольное яйцо" },
		{ "Magma Egg", "Магматическое яйцо" },
		{ "Eruption Egg", "Яйцо извержения" },
	},
	Jungle = {
		{ "Leaf Egg", "Лиственное яйцо" },
		{ "Totem Egg", "Тотемное яйцо" },
		{ "Vine Egg", "Яйцо в лианах" },
		{ "Orchid Egg", "Яйцо орхидеи" },
		{ "Temple Egg", "Храмовое яйцо" },
	},
	Mecha = {
		{ "Rust Egg", "Ржавое яйцо" },
		{ "Rivet Egg", "Яйцо с заклёпками" },
		{ "Steel Egg", "Стальное яйцо" },
		{ "Circuit Egg", "Яйцо-микросхема" },
		{ "Reactor Egg", "Яйцо-реактор" },
	},
	Storm = {
		{ "Rain Egg", "Дождевое яйцо" },
		{ "Thunder Egg", "Громовое яйцо" },
		{ "Hail Egg", "Яйцо с градом" },
		{ "Lightning Egg", "Яйцо молнии" },
		{ "Hurricane Egg", "Ураганное яйцо" },
	},
	Shadow = {
		{ "Dusk Egg", "Сумеречное яйцо" },
		{ "Ghost Egg", "Призрачное яйцо" },
		{ "Bone Egg", "Костяное яйцо" },
		{ "Curse Egg", "Проклятое яйцо" },
		{ "Lich Egg", "Яйцо лича" },
	},
	Cloud = {
		{ "Fluffy Egg", "Пушистое яйцо" },
		{ "Breeze Egg", "Яйцо бриза" },
		{ "Dawn Egg", "Рассветное яйцо" },
		{ "Halo Egg", "Яйцо с нимбом" },
		{ "Heaven Egg", "Небесное яйцо" },
	},
	Ruby = {
		{ "Garnet Egg", "Гранатовое яйцо" },
		{ "Copper Egg", "Медное яйцо" },
		{ "Jewel Egg", "Яйцо ювелира" },
		{ "Scarlet Egg", "Алое яйцо" },
		{ "Ruby Egg", "Рубиновое яйцо" },
	},
	Neon = {
		{ "Pixel Egg", "Пиксельное яйцо" },
		{ "Laser Egg", "Лазерное яйцо" },
		{ "Glitch Egg", "Яйцо-глитч" },
		{ "Hologram Egg", "Голографическое яйцо" },
		{ "Cyber Egg", "Киберяйцо" },
	},
	Dragon = {
		{ "Scale Egg", "Чешуйчатое яйцо" },
		{ "Claw Egg", "Когтистое яйцо" },
		{ "Nest Egg", "Яйцо из гнезда" },
		{ "Wyvern Egg", "Яйцо виверны" },
		{ "Dragon Egg", "Драконье яйцо" },
	},
	Time = {
		{ "Bronze Egg", "Бронзовое яйцо" },
		{ "Sand Egg", "Яйцо с песком времени" },
		{ "Gear Egg", "Яйцо с шестернями" },
		{ "Clock Egg", "Часовое яйцо" },
		{ "Eternity Egg", "Яйцо вечности" },
	},
	Void = {
		{ "Star Egg", "Звёздное яйцо" },
		{ "Rift Egg", "Яйцо разлома" },
		{ "Gravity Egg", "Яйцо гравитации" },
		{ "Nebula Egg", "Яйцо туманности" },
		{ "Universe Egg", "Яйцо вселенной" },
	},
	Sakura = {
		{ "Petal Egg", "Яйцо-лепесток" },
		{ "Kimono Egg", "Яйцо в кимоно" },
		{ "Origami Egg", "Яйцо-оригами" },
		{ "Koi Egg", "Яйцо карпа" },
		{ "Oni Egg", "Яйцо они" },
	},
	Pirate = {
		{ "Barrel Egg", "Бочковое яйцо" },
		{ "Doubloon Egg", "Яйцо-дублон" },
		{ "Anchor Egg", "Якорное яйцо" },
		{ "Cannon Egg", "Пушечное яйцо" },
		{ "Captain Egg", "Капитанское яйцо" },
	},
	Spore = {
		{ "Cap Egg", "Яйцо-шляпка" },
		{ "Moss Egg", "Моховое яйцо" },
		{ "Glowcap Egg", "Светящееся яйцо" },
		{ "Truffle Egg", "Трюфельное яйцо" },
		{ "Toadstool Egg", "Яйцо-мухомор" },
	},
	Toy = {
		{ "Brick Egg", "Кубиковое яйцо" },
		{ "Plush Egg", "Плюшевое яйцо" },
		{ "Wind-up Egg", "Заводное яйцо" },
		{ "Puppet Egg", "Яйцо-марионетка" },
		{ "Jack Egg", "Яйцо с сюрпризом" },
	},
	Phantom = {
		{ "Fog Egg", "Туманное яйцо" },
		{ "Seaweed Egg", "Яйцо в тине" },
		{ "Whisper Egg", "Шепчущее яйцо" },
		{ "Lantern Egg", "Яйцо-фонарь" },
		{ "Haunted Egg", "Проклятое яйцо" },
	},
	Olympus = {
		{ "Marble Egg", "Мраморное яйцо" },
		{ "Olive Egg", "Оливковое яйцо" },
		{ "Laurel Egg", "Лавровое яйцо" },
		{ "Bolt Egg", "Яйцо-молния" },
		{ "Ambrosia Egg", "Яйцо амброзии" },
	},
	Circus = {
		{ "Popcorn Egg", "Яйцо с попкорном" },
		{ "Balloon Egg", "Яйцо-шарик" },
		{ "Juggler Egg", "Яйцо жонглёра" },
		{ "Firework Egg", "Яйцо-салют" },
		{ "Jester Egg", "Яйцо шута" },
	},
	Aurora = {
		{ "Snowdrop Egg", "Яйцо-подснежник" },
		{ "Glacier Egg", "Ледниковое яйцо" },
		{ "Ribbon Egg", "Яйцо с лентами" },
		{ "Polar Egg", "Полярное яйцо" },
		{ "Northern Egg", "Северное яйцо" },
	},
	Quasar = {
		{ "Plasma Egg", "Плазменное яйцо" },
		{ "Photon Egg", "Фотонное яйцо" },
		{ "Flare Egg", "Яйцо-вспышка" },
		{ "Pulsar Egg", "Яйцо-пульсар" },
		{ "Supernova Egg", "Яйцо сверхновой" },
	},
	Origin = {
		{ "Dawn Egg", "Рассветное яйцо" },
		{ "Halo Egg", "Яйцо с нимбом" },
		{ "Destiny Egg", "Яйцо судьбы" },
		{ "Starseed Egg", "Яйцо-звёздочка" },
		{ "First Egg", "Самое первое яйцо" },
	},
}

-- Chances in % by level: Common, Uncommon, Rare, Epic, Legendary, Mythic. Shown to the player as they are.
local CHANCES = {
	{ 60, 28, 10, 1.8, 0.19, 0.01 },
	{ 45, 33, 16, 5, 0.9, 0.1 },
	{ 30, 34, 23, 10, 2.6, 0.4 },
	{ 18, 30, 29, 16, 6, 1 },
	{ 8, 24, 32, 23, 10, 3 },
}
-- How much luck helps every rarity: the weight grows by luck x share.
local LUCK = { 0, 0.2, 0.7, 1.2, 1.8, 2.5 }

local List: { Egg } = {}
local ById: { [string]: Egg } = {}
for _, world in Worlds.List do
	for level, from in world.levels do
		local name = NAMES[world.id][level]
		local egg: Egg = {
			id = world.id .. level,
			index = #List + 1,
			world = world.id,
			level = level,
			from = from,
			model = "Egg" .. world.id .. level,
			name = { en = name[1], ru = name[2] },
		}
		table.insert(List, egg)
		ById[egg.id] = egg
	end
end

local Eggs = { List = List, ById = ById, LEVELS = LEVELS }

-- The egg of the highest level a flight of this height reaches.
function Eggs.at(height: number): Egg
	local best = List[1]
	for _, egg in List do
		if height >= egg.from then
			best = egg
		end
	end
	return best
end

-- Where the level ends: the next one begins there.
function Eggs.top(egg: Egg): number
	local above = List[egg.index + 1]
	return if above then above.from else Worlds.TOP
end

-- The six pets of an egg with their chances in %; luck 0.5 = +50 %.
function Eggs.chances(egg: Egg, luck: number): { { pet: Pets.Pet, chance: number } }
	local list, total = {}, 0
	for rank, pet in Pets.ByWorld[egg.world] do
		local weight = CHANCES[egg.level][rank] * (1 + luck * LUCK[rank])
		total += weight
		table.insert(list, { pet = pet, chance = weight })
	end
	for _, entry in list do
		entry.chance *= 100 / total
	end
	return list
end

return Eggs
