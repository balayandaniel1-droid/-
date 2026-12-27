--!strict
-- Shape of a saved profile. Add new fields here: old saves are filled in on load (DataService).
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)

return function(): { [string]: any }
	return {
		version = 2,
		coins = GameConfig.START_COINS,
		gems = GameConfig.START_GEMS,
		rp = 0,
		rockets = { [GameConfig.START_ROCKET] = true },
		rocket = GameConfig.START_ROCKET,
		upgrades = {},
		tech = {},
		eggs = {}, -- ["Moon3"] = how many wait in the nest
		pets = {}, -- [uid] = pet id
		enchants = {}, -- [uid] = enchantment of this pet, see Config/Enchants
		nextPet = 1,
		stands = {}, -- ["3"] = { pet = uid, saved = coins, since = time }, see Income
		found = {}, -- [pet id] = true: the collection
		companion = "", -- uid of the pet that walks with the player
		worlds = { Earth = true },
		relics = {}, -- ["Moon_2"] = true
		trials = {}, -- [world id] = true after the first win
		rebirths = 0,
		stats = {
			launches = 0,
			bestDistance = 0, -- metres of the highest flight
			totalDistance = 0,
			coinsEarned = 0,
			eggs = 0,
			boosts = 0,
			upgradesBought = 0,
			petsHatched = 0,
			rarePets = 0,
			legendaryPets = 0,
			petsSold = 0,
			collects = 0,
			enchants = 0,
			strongEnchants = 0, -- Radiance and better
			raceWins = 0,
			meteors = 0,
		},
		quests = { story = 1, day = 0, daily = {}, achievements = {} },
		daily = { day = 0, streak = 0 },
		base = { level = 1, slots = {}, owned = {}, visitors = true },
		settings = { music = 0.6, sounds = 0.8, effects = true, shake = true, quality = "auto", lang = "auto" },
	}
end
