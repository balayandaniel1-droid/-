--!strict
return {
	AUTOSAVE_INTERVAL = 90,
	KMH = 1.1, -- what the speedometer shows for one stud per second
	START_COINS = 150,
	ENTER_DISTANCE = 16, -- from a player to the own car
	STOP_RADIUS = 20, -- circle where a passenger gets in or out
	STOP_SPEED = 8,
	SEND_RATE = 1 / 12, -- the car of a driver goes to the server this often
	-- upgrades: every level adds this share
	UPGRADES = {
		engine = { max = 8, price = 260, growth = 1.62, top = 0.035, pull = 0.06 },
		grip = { max = 8, price = 220, growth = 1.6, grip = 0.09, turn = 0.02 },
		cabin = { max = 8, price = 240, growth = 1.62, pay = 0.1 }, -- passengers pay more
	} :: { [string]: { [string]: number } },
	PAINT_PRICE = 120,
	PAINTS = { "2FA7A0", "E4572E", "F2B632", "5B3FA0", "F4F1EA", "262D3A", "4C8BD9", "D65C9A", "6FAE4E", "B7563F" },
	-- work
	TAXI = { base = 45, per100 = 24, quick = 0.6, series = 0.08, seriesMax = 10 },
	COURIER = { base = 130, per100 = 42, quick = 0.5 },
	-- the alarm of the patrol
	ALARM = {
		max = 100,
		LEVELS = { 1, 40, 75 }, -- from here on 1, 2, 3 patrol cars
		crash = 14, -- a car of the traffic
		light = 30, -- softer than this is no reason for the patrol
		patrol = 22,
		camera = 18,
		cameraSpeed = 88,
		sight = 130,
		calm = 9, -- a second without being seen
		caught = 2.6, -- seconds next to a patrol without moving
		catchRadius = 17,
		catchSpeed = 11,
		reward = 90, -- for an escape, times the highest number of patrol cars
		perSecond = 3,
		longest = 90,
		shortest = 8,
		fine = 0.06,
		fineMax = 400,
	},
	DRIFT_COINS = 0.35, -- for a point of drift
	-- coins a client may get for drifts and jumps in a minute
	STYLE_PER_MINUTE = 180,
}
