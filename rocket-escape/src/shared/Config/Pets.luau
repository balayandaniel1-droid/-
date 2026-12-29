--!strict
-- Every world has six creatures, from Common to Mythic. They come out of the eggs of their world (Eggs.luau),
-- live in the yard of the base and earn coins. income = coins per second without upgrades.
-- A guardian is a gift for a new world: the strongest creature of that world, it always earns GUARDIAN times
-- as much as the best other pet of the player (Stats.petIncome).

local Worlds = require(script.Parent.Worlds)

export type Pet = {
	id: string,
	model: string,
	world: string,
	rarity: string,
	rank: number,
	income: number,
	guardian: boolean?,
	like: string, -- the creature it moves like, see client/World/PetFollow
	name: { en: string, ru: string },
}

-- How much a pet of this rarity earns, and how many times more the pets of the next worlds earn.
local RARITY = { { "Common", 2 }, { "Uncommon", 4 }, { "Rare", 7 }, { "Epic", 15 }, { "Legendary", 36 }, { "Mythic", 90 } }
local WORLD: { [string]: number } = { Earth = 1, Moon = 5, Mars = 25, Crystal = 125, Ice = 650, Golden = 3500 }
for i = 7, #Worlds.List do
	WORLD[Worlds.List[i].id] = 3500 * 5 ^ (i - 6)
end

local List: { Pet } = {}
local ById: { [string]: Pet } = {}
local ByWorld: { [string]: { Pet } } = {}

-- names: the six pets of a world, { id, English, Russian, the creature it moves like }
local function world(id: string, names: { { string } })
	ByWorld[id] = {}
	for rank, entry in names do
		local pet: Pet = {
			id = entry[1],
			model = entry[1],
			world = id,
			rarity = RARITY[rank][1] :: string,
			rank = rank,
			income = RARITY[rank][2] :: number * WORLD[id],
			name = { en = entry[2], ru = entry[3] },
			like = entry[4] or entry[1],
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
world("Toxic", {
	{ "AcidBeetle", "Acid Beetle", "Кислотный жук", "MoonBeetle" },
	{ "VenomCobra", "Venom Cobra", "Ядовитая кобра", "GoldCobra" },
	{ "SludgeGolem", "Sludge Golem", "Слизневый голем", "LavaGolem" },
	{ "PlagueReaper", "Plague Reaper", "Чумной жнец", "EclipseReaper" },
	{ "MutantHydra", "Mutant Hydra", "Гидра-мутант", "CrystalHydra" },
	{ "SlimeOverlord", "Slime Overlord", "Повелитель слизи" },
})
world("Candy", {
	{ "CaramelRhino", "Caramel Rhino", "Карамельный носорог", "CrystalRhino" },
	{ "GingerGolem", "Ginger Golem", "Пряничный голем", "StoneGolem" },
	{ "SugarFang", "Sugar Fang", "Сахарный клык", "MoonFang" },
	{ "CreamGriffin", "Cream Griffin", "Сливочный грифон", "SkyGriffin" },
	{ "JellyDragon", "Jelly Dragon", "Желейный дракон", "FrostDragon" },
	{ "GummyGiant", "Gummy Giant", "Мармеладный великан" },
})
world("Coral", {
	{ "ReefMantis", "Reef Mantis", "Рифовый богомол", "CrystalMantis" },
	{ "TideKnight", "Tide Knight", "Рыцарь прилива", "LunarKnight" },
	{ "PearlHorn", "Pearl Horn", "Жемчужный рог", "Stormhorn" },
	{ "AbyssDjinn", "Abyss Djinn", "Джинн бездны", "Ifrit" },
	{ "SeaSerpent", "Sea Serpent", "Морской змей", "StarLeviathan" },
	{ "Kraken", "Kraken", "Кракен" },
})
world("Volcano", {
	{ "AshScorpion", "Ash Scorpion", "Пепельный скорпион", "MagmaScorpion" },
	{ "BasaltRhino", "Basalt Rhino", "Базальтовый носорог", "CrystalRhino" },
	{ "CinderMinotaur", "Cinder Minotaur", "Огненный минотавр", "GoldMinotaur" },
	{ "HellHound", "Hell Hound", "Адская гончая", "Cerberus" },
	{ "ObsidianDragon", "Obsidian Dragon", "Обсидиановый дракон", "CrystalDragon" },
	{ "MagmaDemon", "Magma Demon", "Демон магмы" },
})
world("Jungle", {
	{ "VineBeast", "Vine Beast", "Зверь из лиан", "Thornback" },
	{ "JadeCobra", "Jade Cobra", "Нефритовая кобра", "GoldCobra" },
	{ "MossGuardian", "Moss Guardian", "Моховой хранитель", "Treant" },
	{ "TempleLion", "Temple Lion", "Храмовый лев", "SunLion" },
	{ "EmeraldPhoenix", "Emerald Phoenix", "Изумрудный феникс", "SolarPhoenix" },
	{ "FeatherSerpent", "Feather Serpent", "Пернатый змей" },
})
world("Mecha", {
	{ "ScrapMech", "Scrap Mech", "Мех из лома", "WarMech" },
	{ "SteelMantis", "Steel Mantis", "Стальной богомол", "CrystalMantis" },
	{ "PistonGolem", "Piston Golem", "Поршневой голем", "IceGolem" },
	{ "CyberMammoth", "Cyber Mammoth", "Кибермамонт", "WarMammoth" },
	{ "TurboDragon", "Turbo Dragon", "Турбодракон", "EmeraldDragon" },
	{ "TitanMech", "Titan Mech", "Мех-титан" },
})
world("Storm", {
	{ "SparkFang", "Spark Fang", "Искристый клык", "IceFang" },
	{ "ThunderHorn", "Thunder Horn", "Громовой рог", "Stormhorn" },
	{ "CloudYeti", "Cloud Yeti", "Облачный йети", "YetiChief" },
	{ "TempestGriffin", "Tempest Griffin", "Грифон бури", "SkyGriffin" },
	{ "LightningDragon", "Lightning Dragon", "Дракон молний", "GalaxyDragon" },
	{ "StormTitan", "Storm Titan", "Титан шторма" },
})
world("Shadow", {
	{ "BoneScorpion", "Bone Scorpion", "Костяной скорпион", "MagmaScorpion" },
	{ "CursedKnight", "Cursed Knight", "Проклятый рыцарь", "AmethystKnight" },
	{ "NightReaper", "Night Reaper", "Ночной жнец", "EclipseReaper" },
	{ "GraveHydra", "Grave Hydra", "Могильная гидра", "CrystalHydra" },
	{ "DreadColossus", "Dread Colossus", "Колосс ужаса", "MoonColossus" },
	{ "SkullKing", "Skull King", "Король черепов" },
})
world("Cloud", {
	{ "DawnBeetle", "Dawn Beetle", "Рассветный жук", "MoonBeetle" },
	{ "SkyGuard", "Sky Guard", "Страж неба", "AnubisGuard" },
	{ "HeavenLion", "Heaven Lion", "Небесный лев", "SunLion" },
	{ "MistSpirit", "Mist Spirit", "Дух тумана", "PrismSpirit" },
	{ "SunriseDragon", "Sunrise Dragon", "Дракон рассвета", "FrostDragon" },
	{ "Seraph", "Seraph", "Серафим" },
})
world("Ruby", {
	{ "GarnetRhino", "Garnet Rhino", "Гранатовый носорог", "CrystalRhino" },
	{ "BloodMantis", "Blood Mantis", "Алый богомол", "CrystalMantis" },
	{ "RubyKnight", "Ruby Knight", "Рубиновый рыцарь", "AmethystKnight" },
	{ "ScarletReaper", "Scarlet Reaper", "Багровый жнец", "EclipseReaper" },
	{ "CrimsonHydra", "Crimson Hydra", "Багряная гидра", "CrystalHydra" },
	{ "RubySphinx", "Ruby Sphinx", "Рубиновый сфинкс" },
})
world("Neon", {
	{ "GlitchFang", "Glitch Fang", "Глитч-клык", "MoonFang" },
	{ "LaserMech", "Laser Mech", "Лазерный мех", "WarMech" },
	{ "PixelGolem", "Pixel Golem", "Пиксельный голем", "StoneGolem" },
	{ "NeonCerberus", "Neon Cerberus", "Неоновый цербер", "Cerberus" },
	{ "CyberPhoenix", "Cyber Phoenix", "Киберфеникс", "SolarPhoenix" },
	{ "NeonSamurai", "Neon Samurai", "Неоновый самурай" },
})
world("Dragon", {
	{ "ScaleBeast", "Scale Beast", "Чешуйчатый зверь", "Thornback" },
	{ "JadeRhino", "Jade Rhino", "Нефритовый носорог", "CrystalRhino" },
	{ "FlameGuard", "Flame Guard", "Страж пламени", "AnubisGuard" },
	{ "WyrmLeviathan", "Wyrm Leviathan", "Змей-левиафан", "StarLeviathan" },
	{ "BronzeDragon", "Bronze Dragon", "Бронзовый дракон", "EmeraldDragon" },
	{ "DragonEmperor", "Dragon Emperor", "Император драконов" },
})
world("Time", {
	{ "GearMantis", "Gear Mantis", "Механический богомол", "CrystalMantis" },
	{ "HourGolem", "Hour Golem", "Голем часов", "IceGolem" },
	{ "ClockMinotaur", "Clock Minotaur", "Часовой минотавр", "GoldMinotaur" },
	{ "EraMammoth", "Era Mammoth", "Мамонт эпох", "WarMammoth" },
	{ "EternalPhoenix", "Eternal Phoenix", "Вечный феникс", "SolarPhoenix" },
	{ "ChronoTitan", "Chrono Titan", "Хронотитан" },
})
world("Void", {
	{ "NullFang", "Null Fang", "Клык пустоты", "IceFang" },
	{ "VoidKnight", "Void Knight", "Рыцарь пустоты", "LunarKnight" },
	{ "StarlessGolem", "Starless Golem", "Беззвёздный голем", "LavaGolem" },
	{ "DarkIfrit", "Dark Ifrit", "Тёмный ифрит", "Ifrit" },
	{ "NebulaDragon", "Nebula Dragon", "Дракон туманности", "GalaxyDragon" },
	{ "VoidGod", "Void God", "Бог пустоты" },
})
world("Sakura", {
	{ "PetalMantis", "Petal Mantis", "Богомол-лепесток", "CrystalMantis" },
	{ "BlossomTreant", "Blossom Treant", "Цветущий страж", "Treant" },
	{ "RoninKnight", "Ronin", "Ронин", "AmethystKnight" },
	{ "KoiSerpent", "Koi Serpent", "Змей-карп", "GoldCobra" },
	{ "PetalDragon", "Petal Dragon", "Дракон лепестков", "EmeraldDragon" },
	{ "BlossomOni", "Blossom Oni", "Они цветущих садов" },
})
world("Pirate", {
	{ "BarnacleBeast", "Barnacle Beast", "Ракушечник", "Thornback" },
	{ "CannonGolem", "Cannon Golem", "Пушечный голем", "StoneGolem" },
	{ "ReefKraken", "Reef Kraken", "Рифовый кракен", "PrismSpirit" },
	{ "TidalHydra", "Tidal Hydra", "Гидра прилива", "CrystalHydra" },
	{ "StormWyvern", "Storm Wyvern", "Штормовая виверна", "GalaxyDragon" },
	{ "CaptainBones", "Captain Bones", "Капитан Кость" },
})
world("Spore", {
	{ "CapBeetle", "Cap Beetle", "Жук-грибник", "MoonBeetle" },
	{ "MyceliumGolem", "Mycelium Golem", "Голем-грибница", "IceGolem" },
	{ "SporeReaper", "Spore Reaper", "Жнец спор", "EclipseReaper" },
	{ "FungalHydra", "Fungal Hydra", "Грибная гидра", "CrystalHydra" },
	{ "GlowcapDragon", "Glowcap Dragon", "Дракон-светлячок", "FrostDragon" },
	{ "SporeKing", "Spore King", "Король грибов" },
})
world("Toy", {
	{ "WindupRhino", "Wind-up Rhino", "Заводной носорог", "CrystalRhino" },
	{ "ToyBear", "Toy Bear", "Игрушечный медведь", "StoneGolem" },
	{ "PlushYeti", "Plush Yeti", "Плюшевый йети", "YetiChief" },
	{ "RoboLion", "Robo Lion", "Робольв", "SunLion" },
	{ "PuppetDragon", "Puppet Dragon", "Дракон-марионетка", "CrystalDragon" },
	{ "NutcrackerTitan", "Nutcracker", "Щелкунчик" },
})
world("Phantom", {
	{ "GhostFang", "Ghost Fang", "Призрачный клык", "MoonFang" },
	{ "SpectreKnight", "Spectre Knight", "Рыцарь-призрак", "LunarKnight" },
	{ "SoulColossus", "Soul Colossus", "Колосс душ", "MoonColossus" },
	{ "WraithCerberus", "Wraith Cerberus", "Цербер-призрак", "Cerberus" },
	{ "PhantomLeviathan", "Phantom Leviathan", "Призрачный левиафан", "StarLeviathan" },
	{ "LanternWraith", "Lantern Wraith", "Хранитель фонаря" },
})
world("Olympus", {
	{ "MarbleLion", "Marble Lion", "Мраморный лев", "SunLion" },
	{ "HopliteGuard", "Hoplite", "Гоплит", "AnubisGuard" },
	{ "Pegahorn", "Pegahorn", "Пегарог", "Stormhorn" },
	{ "TitanMinotaur", "Titan Minotaur", "Минотавр-титан", "GoldMinotaur" },
	{ "SunGriffin", "Sun Griffin", "Солнечный грифон", "SkyGriffin" },
	{ "GorgonQueen", "Gorgon Queen", "Королева горгон" },
})
world("Circus", {
	{ "RingScorpion", "Ring Scorpion", "Скорпион арены", "MagmaScorpion" },
	{ "StiltGolem", "Strongman Golem", "Голем-силач", "LavaGolem" },
	{ "CannonMammoth", "Cannon Mammoth", "Мамонт-канонир", "WarMammoth" },
	{ "TricksterSpirit", "Trickster", "Дух-проказник", "PrismSpirit" },
	{ "CarnivalPhoenix", "Carnival Phoenix", "Феникс карнавала", "SolarPhoenix" },
	{ "MadJester", "Mad Jester", "Безумный шут" },
})
world("Aurora", {
	{ "PolarFang", "Polar Fang", "Полярный клык", "IceFang" },
	{ "GlacierRhino", "Glacier Rhino", "Ледниковый носорог", "CrystalRhino" },
	{ "BorealYeti", "Boreal Yeti", "Северный йети", "YetiChief" },
	{ "LumenGriffin", "Lumen Griffin", "Грифон сияния", "SkyGriffin" },
	{ "BorealDragon", "Boreal Dragon", "Северный дракон", "FrostDragon" },
	{ "AuroraElk", "Aurora Stag", "Олень сияния" },
})
world("Quasar", {
	{ "PulsarMantis", "Pulsar Mantis", "Богомол-пульсар", "CrystalMantis" },
	{ "FlareMech", "Flare Mech", "Мех-вспышка", "WarMech" },
	{ "NovaGolem", "Nova Golem", "Голем новой звезды", "LavaGolem" },
	{ "PlasmaIfrit", "Plasma Ifrit", "Плазменный ифрит", "Ifrit" },
	{ "SupernovaDragon", "Supernova Dragon", "Дракон сверхновой", "GalaxyDragon" },
	{ "StarEater", "Star Eater", "Пожиратель звёзд" },
})
world("Origin", {
	{ "DawnLion", "Dawn Lion", "Лев рассвета", "SunLion" },
	{ "StarSphinx", "Star Sphinx", "Звёздный сфинкс", "SunLion" },
	{ "LightKnight", "Knight of Light", "Рыцарь света", "AmethystKnight" },
	{ "AstralSerpent", "Astral Serpent", "Астральный змей", "GoldCobra" },
	{ "CreationDragon", "Creation Dragon", "Дракон творения", "EmeraldDragon" },
	{ "Genesis", "Genesis", "Создатель" },
})

-- The guardian looks like the strongest creature of its world.
local Guardian: { [string]: Pet } = {}
local function guardian(world: string, en: string, ru: string)
	local top = ByWorld[world][6]
	local pet: Pet = {
		id = world .. "Guardian",
		model = top.model,
		world = world,
		rarity = "Guardian",
		rank = 7,
		income = ByWorld[world][1].income,
		guardian = true,
		like = top.like,
		name = { en = en, ru = ru },
	}
	Guardian[world] = pet
	ById[pet.id] = pet
end
guardian("Moon", "Guardian of the Moon", "Страж Луны")
guardian("Mars", "Guardian of Mars", "Страж Марса")
guardian("Crystal", "Crystal Guardian", "Кристальный страж")
guardian("Ice", "Ice Guardian", "Ледяной страж")
guardian("Golden", "Golden Guardian", "Золотой страж")
guardian("Toxic", "Toxic Guardian", "Токсичный страж")
guardian("Candy", "Sweet Guardian", "Сладкий страж")
guardian("Coral", "Guardian of the Depths", "Страж бездны")
guardian("Volcano", "Volcano Guardian", "Страж вулкана")
guardian("Jungle", "Temple Guardian", "Страж храма")
guardian("Mecha", "Steel Guardian", "Стальной страж")
guardian("Storm", "Storm Guardian", "Страж шторма")
guardian("Shadow", "Shadow Guardian", "Страж теней")
guardian("Cloud", "Sky Guardian", "Страж небес")
guardian("Ruby", "Ruby Guardian", "Рубиновый страж")
guardian("Neon", "Neon Guardian", "Неоновый страж")
guardian("Dragon", "Dragon Guardian", "Страж драконов")
guardian("Time", "Guardian of Time", "Страж времени")
guardian("Void", "Void Guardian", "Страж пустоты")
guardian("Sakura", "Blossom Guardian", "Страж сакуры")
guardian("Pirate", "Bay Guardian", "Страж бухты")
guardian("Spore", "Forest Guardian", "Страж грибного леса")
guardian("Toy", "Toy Guardian", "Страж игрушек")
guardian("Phantom", "Harbour Guardian", "Страж гавани")
guardian("Olympus", "Guardian of Olympus", "Страж Олимпа")
guardian("Circus", "Carnival Guardian", "Страж карнавала")
guardian("Aurora", "Aurora Guardian", "Страж сияния")
guardian("Quasar", "Quasar Guardian", "Страж квазара")
guardian("Origin", "Guardian of the First Star", "Страж Первой Звезды")

return {
	List = List, -- without the guardians
	ById = ById,
	ByWorld = ByWorld,
	Guardian = Guardian, -- by world
	GUARDIAN = 2.5, -- +150 % of the best other pet
	SELL_SECONDS = 45, -- a pet is sold for what it earns in this time
	FOUND_BONUS = 0.02, -- every kind of pet in the collection adds this share to the income of all pets
}
