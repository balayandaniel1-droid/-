--!strict
-- Global numbers of the game. Everything a designer tunes lives in Config/*.

return {
	START_COINS = 0,
	START_GEMS = 10,
	START_ROCKET = "StarterRocket",

	-- Flight simulation (FlightModel)
	FLIGHT_STEP = 1 / 30,
	FLIGHT_MAX_TIME = 95,
	COUNTDOWN = 3.6, -- seconds between the request and lift-off
	LAUNCH_COOLDOWN = 1.5,
	PAD_DISTANCE = 60, -- how far from the pad the player may stand

	-- Flight rewards
	COINS_PER_METER = 0.22,
	COIN_VALUE = 0.3, -- one coin = this share of the rocket's top speed
	RING_BONUS = 0.03, -- each ring adds this much to the coin multiplier
	RING_BONUS_MAX = 0.6,
	PERFECT_WINDOW = 0.22, -- seconds around zero for a perfect launch
	GOOD_WINDOW = 0.5,
	GROUP_LAUNCH_BONUS = 0.2, -- bonus for two or more players in one group launch

	AUTOSAVE_INTERVAL = 90,
	WALK_SPEED = 24,
	MAX_PET_SLOTS = 5,
	BASE_PET_SLOTS = 2,
	MAX_PETS = 60,
	INTERACT_DISTANCE = 26,
}
