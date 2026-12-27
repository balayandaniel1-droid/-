--!strict
local Rebirth = {
	COIN_BONUS = 0.75, -- added to the coin multiplier for every rebirth
	GEMS = 60, -- gems for the first rebirth, grows with every next one
	MAX = 25,
	-- Extra unlocks, shown in the window. Rocket requirements live in Rockets.luau.
	PET_SLOT_AT = 1,
}

-- Coins the player must hold. They are spent together with the rest of the balance.
function Rebirth.price(count: number): number
	return math.floor(150_000_000 * 9 ^ count)
end

function Rebirth.gems(count: number): number
	return Rebirth.GEMS + 30 * count
end

return Rebirth
