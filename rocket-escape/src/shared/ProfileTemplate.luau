--!strict
-- Shape of a saved profile. Add new fields here: old saves are filled in on load (DataService).
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)

return function(): { [string]: any }
	return {
		version = 3,
		coins = GameConfig.START_COINS,
		gems = GameConfig.START_GEMS,
		rp = 0,
		rockets = { [GameConfig.START_ROCKET] = true },
		rocket = GameConfig.START_ROCKET,
		fleet = { [GameConfig.START_ROCKET] = true }, -- every rocket ever bought, a rebirth does not change it
		upgrades = {},
		tech = {},
		eggs = {}, -- ["Moon3"] = how many wait in the nest
		pets = {}, -- [uid] = pet id
		enchants = {}, -- [uid] = enchantment of this pet, see Config/Enchants
		nextPet = 1,
		yard = {}, -- uids of the pets that earn, see Income
		guardians = {}, -- [world id] = true: the gift for this world has been given
		boost = 0, -- server time until which the pets earn more
		seen = 0, -- server time of the last save: what the pets earn away from the game is counted from here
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
			gifts = 0,
			rarePets = 0,
			legendaryPets = 0,
			petsSold = 0,
			contracts = 0,
			enchants = 0,
			strongEnchants = 0, -- Radiance and better
			raceWins = 0,
			meteors = 0,
		},
		intro = false, -- the opening scene has been shown
		quests = { story = 1, day = 0, daily = {}, chest = false, contracts = {}, nextContract = 0, achievements = {} },
		daily = { day = 0, streak = 0 },
		gifts = { day = 0, time = 0, since = 0, taken = {} }, -- see Config/Gifts; ["3"] = true: taken
		base = { level = 1, extra = 0, slots = {}, owned = {}, visitors = true },
		settings = { music = 0.6, sounds = 0.8, effects = true, shake = true, bright = 0.5, quality = "auto", lang = "auto" },
	}
end
