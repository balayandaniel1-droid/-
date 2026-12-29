--!strict
-- Colours and fonts of the interface.
local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local Theme = {
	-- plates: buttons, headers, cards
	Lime = hex("7DF03F"),
	Blue = hex("56BEFF"),
	Red = hex("FF4545"),
	Orange = hex("FF9A2B"),
	Violet = hex("B85CFF"),
	Teal = hex("2CC7B0"),
	Pink = hex("FF6FC8"),
	Gold = hex("FFC933"),
	Grey = hex("9DA6BD"),
	Dark = hex("4B4B58"),
	-- windows
	Black = hex("0B0B12"), -- lines and outlines of letters
	Panel = hex("35353F"),
	Mark = hex("50505E"), -- studs on the panel
	Well = hex("22222A"), -- bars, empty places
	-- letters
	White = hex("FFFFFF"),
	Muted = hex("C9CCDD"),
	Yellow = hex("FFE14D"),
	Good = hex("7DFF5A"),
	Bad = hex("FF7A70"),
	Coin = hex("FFDB3D"),
	Gem = hex("6BEBFF"),
	Research = hex("86FF7A"),
	-- the world
	Ink = hex("151B30"),
	Sky = hex("65DFFF"),
}

-- Montserrat. The letters get their outline in Kit.text.
local FAMILY = "rbxasset://fonts/families/GothamSSm.json"
Theme.Font = Font.new(FAMILY, Enum.FontWeight.ExtraBold)
Theme.FontHeavy = Font.new(FAMILY, Enum.FontWeight.Heavy)
Theme.FontNumber = Font.new(FAMILY, Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
Theme.FontText = Font.new(FAMILY, Enum.FontWeight.Bold)

export type Skin = { top: Color3, bottom: Color3, edge: Color3, line: Color3 }
local PAIRS: { { any } } = {
	{ Theme.Lime, "A8FF5E", "62E636" },
	{ Theme.Blue, "69F0FF", "4C9DFF" },
	{ Theme.Red, "FF7070", "F02323" },
	{ Theme.Orange, "FFC23F", "FF741F" },
	{ Theme.Violet, "EE63F2", "8248F5" },
	{ Theme.Gold, "FFEA5C", "FFAC1C" },
}

-- Four shades of a plate: gradient, light edge, dark line around it.
function Theme.skin(color: Color3): Skin
	local top = color:Lerp(Theme.White, 0.2)
	local bottom = color:Lerp(Theme.Black, 0.14)
	for _, pair in PAIRS do
		if pair[1] == color then
			top = hex(pair[2])
			bottom = hex(pair[3])
		end
	end
	return { top = top, bottom = bottom, edge = top:Lerp(Theme.White, 0.55), line = color:Lerp(Theme.Black, 0.84) }
end

return Theme
