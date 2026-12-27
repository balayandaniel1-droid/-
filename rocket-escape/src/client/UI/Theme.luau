--!strict
local function hex(value: string): Color3
	return Color3.fromHex(value)
end

return {
	Blue = hex("397BFF"),
	Violet = hex("824DFF"),
	Sky = hex("65DFFF"),
	Gold = hex("FFD34E"),
	Ink = hex("151B30"),
	White = hex("FFFFFF"),
	Panel = hex("F1F5FF"),
	Card = hex("FFFFFF"),
	Line = hex("D3DCF3"),
	Muted = hex("66718F"),
	Green = hex("35C45A"),
	Red = hex("F0413F"),
	Orange = hex("FF8A2B"),
	Grey = hex("9AA6C2"),
	Coin = hex("FFC53D"),
	Gem = hex("33B8F0"),
	Research = hex("35C98A"),
	Font = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold),
	FontHeavy = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy),
	FontText = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold),
}
