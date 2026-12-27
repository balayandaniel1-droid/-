--!strict
-- Generates the flight course from a seed, chunk by chunk. Same seed, same course on both sides,
-- so the client only sends "I touched item 1234" and the server knows what and where it is.

export type Item = { id: number, kind: string, s: number, x: number, y: number, r: number }

local FlightCourse = {
	CHUNK = 240, -- studs
	RADIUS = 26, -- the tube the rocket flies in
	FIRST = 170, -- no items before this point
}

local PER_CHUNK = 64
-- Extra size on top of the pickup radius
local SIZE = { coin = 1.5, ring = 5, orb = 2, booster = 5, cloud = 4, gem = 2, artifact = 2.5, rock = 0 }
local ROCK_RADIUS = 6

local FEATURES = { { "ring", 34 }, { "orb", 26 }, { "booster", 15 }, { "cloud", 13 }, { "gem", 5 }, { "artifact", 2 }, { "none", 5 } }

local function pick(rng: Random): string
	local roll = rng:NextNumber() * 100
	for _, entry in FEATURES do
		roll -= entry[2] :: number
		if roll <= 0 then
			return entry[1] :: string
		end
	end
	return "ring"
end

local function point(rng: Random, limit: number): (number, number)
	local angle = rng:NextNumber() * math.pi * 2
	local d = math.sqrt(rng:NextNumber()) * limit
	return math.cos(angle) * d, math.sin(angle) * d
end

-- options: { hazard: number, tutorial: boolean }
function FlightCourse.chunk(seed: number, index: number, options: any): { Item }
	local items: { Item } = {}
	local rng = Random.new((seed * 131 + index * 7919) % 2147483647)
	local base = index * FlightCourse.CHUNK
	local function add(kind: string, s: number, x: number, y: number, r: number)
		if s >= FlightCourse.FIRST and #items < PER_CHUNK then
			table.insert(items, { id = index * PER_CHUNK + #items, kind = kind, s = s, x = x, y = y, r = r })
		end
	end

	-- Main feature near the end of the chunk, a coin trail leads to it.
	local fx, fy = point(rng, FlightCourse.RADIUS * 0.75)
	local fs = base + 190 + rng:NextNumber() * 30
	local feature = pick(rng)
	if options.tutorial then
		feature = ({ "ring", "orb", "booster", "ring", "cloud" })[index % 5 + 1]
		fx *= 0.45
		fy *= 0.45
	end
	if feature ~= "none" then
		add(feature, fs, fx, fy, SIZE[feature])
	end

	local sx, sy = point(rng, FlightCourse.RADIUS * (if options.tutorial then 0.4 else 0.9))
	local bend = (rng:NextNumber() - 0.5) * 14
	for i = 0, 6 do
		local t = i / 6
		local arc = math.sin(t * math.pi) * bend
		add("coin", base + 40 + t * 130, sx + (fx - sx) * t + arc, sy + (fy - sy) * t - arc * 0.5, SIZE.coin)
	end

	if not options.tutorial then
		local wanted = math.min(options.hazard * (0.6 + index * 0.09), 5)
		local count = math.floor(wanted) + (if rng:NextNumber() < wanted % 1 then 1 else 0)
		for _ = 1, count do
			local x, y = point(rng, FlightCourse.RADIUS)
			local s = base + rng:NextNumber() * 170
			-- Keep the feature itself reachable.
			if math.abs(s - fs) > 45 or math.abs(x - fx) + math.abs(y - fy) > 14 then
				add("rock", s, x, y, ROCK_RADIUS)
			end
		end
	end
	return items
end

-- Finds an item by id. cache belongs to one flight.
function FlightCourse.find(cache: { [number]: { Item } }, seed: number, id: number, options: any): Item?
	local index = id // PER_CHUNK
	if index < 0 or index > 200 then
		return nil
	end
	local chunk = cache[index]
	if not chunk then
		chunk = FlightCourse.chunk(seed, index, options)
		cache[index] = chunk
	end
	return chunk[id % PER_CHUNK + 1]
end

return FlightCourse
