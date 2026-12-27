--!strict
-- Enchantments of pets. An enchanted pet glows, wears an aura and earns more.
-- They come with some of the hatched pets and are given at the altar of the base for gems that are earned in the game.

export type Enchant = {
	id: string,
	model: string, -- the aura, see client/Core/Enchanted
	icon: string,
	factor: number, -- the pet earns so many times more
	chance: number, -- % of all enchantments, shown to the player as they are
	color: Color3,
	second: Color3?, -- the colour runs between the two
	name: { en: string, ru: string },
}

local List: { Enchant } = {}
local ById: { [string]: Enchant } = {}
local function add(id: string, icon: string, factor: number, chance: number, color: string, en: string, ru: string, second: string?)
	local enchant: Enchant = {
		id = id,
		model = "Aura" .. id,
		icon = icon,
		factor = factor,
		chance = chance,
		color = Color3.fromHex(color),
		second = if second then Color3.fromHex(second) else nil,
		name = { en = en, ru = ru },
	}
	table.insert(List, enchant)
	ById[id] = enchant
end

add("Wind", "Wind", 1.2, 26, "6BF0BE", "Wind", "Ветер")
add("Frost", "Snow", 1.35, 22, "6FD8FF", "Frost", "Мороз")
add("Fire", "Flame", 1.5, 18, "FF7A1F", "Fire", "Огонь")
add("Storm", "Bolt", 1.75, 14, "FFE52E", "Lightning", "Молния")
add("Shadow", "Skull", 2, 9, "A24DFF", "Darkness", "Тьма")
add("Light", "Sun", 2.5, 6, "FFF0B0", "Radiance", "Сияние")
add("Rainbow", "Rainbow", 3, 3.5, "FF5A6E", "Rainbow", "Радуга")
add("Cosmos", "Galaxy", 5, 1.5, "FF6BE8", "Cosmos", "Космос", "7DF3FF")

local Enchants = {
	List = List,
	ById = ById,
	COST = 10, -- gems for one try at the altar
	HATCH_CHANCE = 0.2, -- so many pets come out of the egg enchanted
	STRONG = 2, -- from this factor on an enchantment is not replaced without a question
}

-- What the altar can give: always something else than the pet has now. Chances in %.
function Enchants.chances(current: string?): { { enchant: Enchant, chance: number } }
	local list, total = {}, 0
	for _, enchant in List do
		local chance = if enchant.id == current then 0 else enchant.chance
		total += chance
		table.insert(list, { enchant = enchant, chance = chance })
	end
	for _, entry in list do
		entry.chance *= 100 / total
	end
	return list
end

-- value: a random number from 0 to 1
function Enchants.pick(value: number, current: string?): Enchant
	local rest = value * 100
	local best = List[1]
	for _, entry in Enchants.chances(current) do
		if entry.chance > 0 then
			best = entry.enchant
			rest -= entry.chance
			if rest <= 0 then
				break
			end
		end
	end
	return best
end

function Enchants.factor(id: string?): number
	local enchant = id and ById[id]
	return if enchant then enchant.factor else 1
end

-- "LavaGolem/Fire": how a pet is written into the attributes that everybody sees.
function Enchants.join(pet: string, enchant: string?): string
	return if enchant then pet .. "/" .. enchant else pet
end

function Enchants.split(value: string): (string, string?)
	local parts = string.split(value, "/")
	return parts[1], if ById[parts[2] or ""] then parts[2] else nil
end

return Enchants
