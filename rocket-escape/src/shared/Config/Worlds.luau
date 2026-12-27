--!strict
-- distance  best flight needed to open the world, m
-- coins     coin multiplier for launches from this world
-- hazard    how many obstacles the course has
-- sky       settings for client/Controllers/Atmosphere

export type World = {
	id: string,
	planet: string,
	name: { en: string, ru: string },
	desc: { en: string, ru: string },
	distance: number,
	price: number,
	coins: number,
	hazard: number,
	gravity: number,
	center: Vector3,
	color: Color3,
	sky: { [string]: any },
	trial: { time: number, gems: number, rp: number }?,
}

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end

local List: { World } = {
	{
		id = "Earth", planet = "PlanetEarth", name = { en = "Earth", ru = "Земля" }, desc = { en = "Home spaceport", ru = "Родной космодром" },
		distance = 0, price = 0, coins = 1, hazard = 0.6, gravity = 196.2, center = Vector3.new(0, 0, 0), color = c("397BFF"),
		sky = { clock = 14.2, ambient = c("7C82B8"), outdoor = c("8E97D0"), brightness = 2.8, haze = 0.9, density = 0.22, color = c("BFDcFF"), decay = c("7FA6FF"), stars = 1200, clouds = 0.55, sun = c("FFF3DC"), saturation = 0.18 },
	},
	{
		id = "Moon", planet = "PlanetMoon", name = { en = "Moon", ru = "Луна" }, desc = { en = "Low gravity, high jumps", ru = "Слабая гравитация, высокие прыжки" },
		distance = 2500, price = 9000, coins = 1.5, hazard = 0.8, gravity = 60, center = Vector3.new(4000, 0, 0), color = c("B9BED2"),
		sky = { clock = 0, ambient = c("7A82A8"), outdoor = c("8088B4"), brightness = 1.6, haze = 0, density = 0, color = c("20284A"), decay = c("10142A"), stars = 5000, clouds = 0, sun = c("DDE6FF"), saturation = 0.05 },
	},
	{
		id = "Mars", planet = "PlanetMars", name = { en = "Mars", ru = "Марс" }, desc = { en = "Red canyons and a rover trial", ru = "Красные каньоны и марсианское испытание" },
		distance = 14000, price = 260000, coins = 2.2, hazard = 1, gravity = 110, center = Vector3.new(8000, 0, 0), color = c("D9623A"),
		sky = { clock = 16.6, ambient = c("A56A5A"), outdoor = c("C08066"), brightness = 2.4, haze = 2.4, density = 0.34, color = c("F2A878"), decay = c("C4583A"), stars = 800, clouds = 0.2, sun = c("FFD2A8"), saturation = 0.15 },
		trial = { time = 42, gems = 15, rp = 20 },
	},
	{
		id = "Crystal", planet = "PlanetCrystal", name = { en = "Crystal Planet", ru = "Кристальная планета" }, desc = { en = "Everything here glows", ru = "Здесь светится всё" },
		distance = 75000, price = 6000000, coins = 3.2, hazard = 1.15, gravity = 130, center = Vector3.new(12000, 0, 0), color = c("824DFF"),
		sky = { clock = 20.4, ambient = c("7A5CC4"), outdoor = c("8A6BE0"), brightness = 1.8, haze = 1.6, density = 0.3, color = c("B07CFF"), decay = c("5A2FC0"), stars = 5000, clouds = 0.25, sun = c("E0C8FF"), saturation = 0.25 },
		trial = { time = 45, gems = 25, rp = 40 },
	},
	{
		id = "Ice", planet = "PlanetIce", name = { en = "Ice Planet", ru = "Ледяная планета" }, desc = { en = "Glaciers and a frozen station", ru = "Ледники и замёрзшая станция" },
		distance = 420000, price = 160000000, coins = 4.6, hazard = 1.3, gravity = 160, center = Vector3.new(16000, 0, 0), color = c("6CB9F2"),
		sky = { clock = 9.2, ambient = c("8FB4DC"), outdoor = c("A6C8EE"), brightness = 2.5, haze = 2, density = 0.36, color = c("DDF3FF"), decay = c("8CC4F4"), stars = 1500, clouds = 0.7, sun = c("F2FBFF"), saturation = 0.05 },
		trial = { time = 48, gems = 40, rp = 70 },
	},
	{
		id = "Golden", planet = "PlanetGolden", name = { en = "Golden Planet", ru = "Золотая планета" }, desc = { en = "Ruins of a lost civilisation", ru = "Руины исчезнувшей цивилизации" },
		distance = 2600000, price = 9000000000, coins = 6.5, hazard = 1.5, gravity = 170, center = Vector3.new(20000, 0, 0), color = c("FFC53D"),
		sky = { clock = 17.4, ambient = c("B08A5C"), outdoor = c("D0A870"), brightness = 2.7, haze = 1.4, density = 0.28, color = c("FFE2A0"), decay = c("F0A040"), stars = 2500, clouds = 0.4, sun = c("FFE6B0"), saturation = 0.2 },
		trial = { time = 50, gems = 60, rp = 120 },
	},
}

local ById: { [string]: World } = {}
for _, world in List do
	ById[world.id] = world
end

return { List = List, ById = ById, RELICS_PER_WORLD = 5, RELIC_RP = 15, RELIC_GEMS = 4 }
