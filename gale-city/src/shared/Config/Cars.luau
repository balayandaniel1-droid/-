--!strict
-- Cars. Speeds in studs per second, the speedometer shows speed * GameConfig.KMH.
-- track, front, rear, radius: places of the wheels (blender/cars.py), axes of the model: -Z is the front.
export type Car = {
	id: string,
	name: { [string]: string },
	about: { [string]: string },
	price: number,
	top: number, -- highest speed
	pull: number, -- acceleration
	grip: number, -- how fast sliding sideways ends
	turn: number, -- degrees per second at medium speed
	weight: number, -- how hard it pushes others
	track: number,
	front: number,
	rear: number,
	radius: number,
	wheel: string,
	half: number, -- half of the length
	wide: number, -- half of the width
}

local List: { Car } = {
	{
		id = "Breeze",
		name = { en = "Breeze", ru = "Бриз" },
		about = { en = "Small, light, turns on a coin", ru = "Маленький, лёгкий, вертится как волчок" },
		price = 0,
		top = 92,
		pull = 34,
		grip = 5.2,
		turn = 128,
		weight = 1,
		track = 3.05,
		front = -4.35,
		rear = 4.1,
		radius = 1.45,
		wheel = "Wheel",
		half = 6.8,
		wide = 3.5,
	},
	{
		id = "Whirl",
		name = { en = "Whirl", ru = "Вихрь" },
		about = { en = "Heavy rally wagon, hard to stop", ru = "Тяжёлый раллийный внедорожник, его не остановить" },
		price = 4500,
		top = 104,
		pull = 40,
		grip = 5.8,
		turn = 112,
		weight = 1.8,
		track = 3.45,
		front = -4.9,
		rear = 4.7,
		radius = 1.45,
		wheel = "Wheel",
		half = 7.6,
		wide = 3.7,
	},
	{
		id = "Gust",
		name = { en = "Gust", ru = "Порыв" },
		about = { en = "The fastest in town, loves to drift", ru = "Самый быстрый в городе, обожает дрифт" },
		price = 14000,
		top = 132,
		pull = 56,
		grip = 4.6,
		turn = 122,
		weight = 1.2,
		track = 3.35,
		front = -5.0,
		rear = 4.6,
		radius = 1.45,
		wheel = "WheelSport",
		half = 8,
		wide = 3.8,
	},
}

local ById: { [string]: Car } = {}
for _, car in List do
	ById[car.id] = car
end

-- The patrol and the traffic drive the same way.
local Patrol: Car = table.clone(List[1])
Patrol.id, Patrol.top, Patrol.pull, Patrol.grip, Patrol.turn, Patrol.weight = "Patrol", 96, 42, 6, 128, 1.2
Patrol.track, Patrol.front, Patrol.rear, Patrol.half, Patrol.wide = 3.05, -4.6, 4.4, 7.4, 3.4

return { List = List, ById = ById, Patrol = Patrol }
