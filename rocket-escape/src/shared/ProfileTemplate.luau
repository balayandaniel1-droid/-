--!strict
-- Shape of a saved profile. Add new fields here: old saves are filled in on load.
local Config = script.Parent.Config
local GameConfig = require(Config.GameConfig)

return function(): { [string]: any }
	return {
		version = 1,
		coins = GameConfig.START_COINS,
		gems = GameConfig.START_GEMS,
		rp = 0,
		rockets = { [GameConfig.START_ROCKET] = true },
		rocket = GameConfig.START_ROCKET,
		upgrades = {},
		tech = {},
		pets = {}, -- [uid] = pet id
		equipped = {}, -- list of uids
		nextPet = 1,
		worlds = { Earth = true },
		relics = {}, -- ["Moon_2"] = true
		trials = {}, -- [world id] = true after the first win
		rebirths = 0,
		stats = {
			launches = 0,
			bestDistance = 0,
			totalDistance = 0,
			coinsEarned = 0,
			coinsCollected = 0,
			rings = 0,
			orbs = 0,
			boosters = 0,
			clouds = 0,
			perfects = 0,
			upgradesBought = 0,
			petsHatched = 0,
			rarePets = 0,
			raceWins = 0,
			meteors = 0,
			flightCoins = 60, -- running average of coins per flight, scales side rewards
		},
		quests = { story = 1, day = 0, daily = {}, achievements = {} },
		daily = { day = 0, streak = 0 },
		base = { level = 1, slots = {}, owned = {}, visitors = true },
		settings = { music = 0.6, sounds = 0.8, effects = true, shake = true, quality = "auto", lang = "auto" },
	}
end
