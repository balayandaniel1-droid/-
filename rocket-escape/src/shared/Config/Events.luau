--!strict
return {
	FIRST_DELAY = 150,
	PAUSE = 300, -- quiet time between events
	List = {
		{
			id = "MeteorShower",
			icon = "Meteor",
			time = 75,
			color = Color3.fromHex("FF8A2B"),
			name = { en = "Meteor Shower", ru = "Метеоритный дождь" },
			desc = { en = "Collect meteors at the spaceport!", ru = "Собирай метеориты на космодроме!" },
		},
		{
			id = "DoubleCoins",
			icon = "Coin",
			time = 180,
			color = Color3.fromHex("FFC53D"),
			name = { en = "Double Coins", ru = "Двойные монеты" },
			desc = { en = "All flights pay twice as much!", ru = "Все полёты приносят вдвое больше!" },
		},
		{
			id = "SpaceRace",
			icon = "IconTrophy",
			time = 180,
			color = Color3.fromHex("397BFF"),
			name = { en = "Space Race", ru = "Космическая гонка" },
			desc = { en = "Who flies furthest for their rocket?", ru = "Кто выжмет из своей ракеты больше всех?" },
		},
		{
			id = "GalaxyPortal",
			icon = "PortalGate",
			time = 100,
			color = Color3.fromHex("9B5BFF"),
			name = { en = "Galaxy Portal", ru = "Галактический портал" },
			desc = { en = "A portal is open at the spaceport!", ru = "На космодроме открылся портал!" },
		},
	},
	METEORS = 40,
	METEOR_FLIGHT_SHARE = 0.05, -- one meteor is worth this share of an average flight
	METEOR_RP = 1,
	RACE_GEMS = { 25, 15, 10 },
	RACE_JOIN_GEMS = 3,
	PORTAL_ORBS = 30,
	PORTAL_ORB_RP = 1,
	PORTAL_ORB_SHARE = 0.06,
}
