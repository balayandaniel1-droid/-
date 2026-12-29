--!strict
-- A new profile. New fields get their default in old saves (DataService).
local GameConfig = require(script.Parent.Config.GameConfig)

return function()
	return {
		version = 1,
		coins = GameConfig.START_COINS,
		car = "Breeze",
		cars = { Breeze = { engine = 0, grip = 0, cabin = 0, paint = "2FA7A0" } } :: { [string]: any },
		story = 1, -- number of the task
		progress = 0, -- of that task
		series = 0, -- happy passengers in a row
		stats = { rides = 0, parcels = 0, escapes = 0, jumps = 0, best = 0, earned = 0 },
		settings = { sounds = 0.8, music = 0.5, lang = "auto", quality = "auto" },
	}
end
