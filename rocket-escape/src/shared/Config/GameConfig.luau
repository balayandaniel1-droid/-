--!strict
-- Global numbers of the game. Everything a designer tunes lives in Config/*.

return {
	START_COINS = 0,
	START_GEMS = 10,
	START_ROCKET = "StarterRocket",

	-- Flight: the server draws the height, the client shows it (FlightModel)
	COUNTDOWN = 2.4, -- seconds between the button and lift-off
	LAUNCH_COOLDOWN = 1,
	HEIGHT_SPREAD = 0.08, -- flights differ by up to this share
	BOOSTS = { 0.35, 0.15 }, -- chance of a boost, chance that a second one follows
	BOOST_HEIGHT = 0.25, -- every boost adds this share of the height
	SKIP_AFTER = 3, -- seconds of watching before the flight may be skipped
	GROUP_LAUNCH_BONUS = 0.2, -- higher together: two or more players in one group launch
	LEVEL_GEMS = 5, -- for every level reached for the first time
	LEVEL_MINUTES = 1, -- and so much income of the pets

	-- Pets
	MAX_PETS = 60, -- in the bag and in the yard together, guardians are not counted
	PLACES = 24, -- places in the yard of a base
	AWAY_HOURS = 2, -- the pets earn for this long while the owner is away
	BOOST_INCOME = 2, -- factor of the income boost that some gifts give

	AUTOSAVE_INTERVAL = 90,
	WALK_SPEED = 24,
	INTERACT_DISTANCE = 26,
}
