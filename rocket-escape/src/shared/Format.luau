--!strict
-- Number and time formatting shared by the whole UI.
local Format = {}

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd" }

function Format.number(value: number): string
	if value ~= value or value == math.huge then
		return "∞"
	end
	local sign = if value < 0 then "-" else ""
	value = math.abs(value)
	if value < 1000 then
		return sign .. tostring(math.floor(value))
	end
	local tier = math.min(math.floor(math.log10(value) / 3), #SUFFIX - 1)
	local scaled = value / 1000 ^ tier
	-- Round down, so the player never sees a price he "can" pay but cannot.
	local digits = if scaled >= 100 then 0 elseif scaled >= 10 then 1 else 2
	local factor = 10 ^ digits
	local text = string.format("%." .. digits .. "f", math.floor(scaled * factor + 1e-6) / factor)
	if digits > 0 then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end
	return sign .. text .. SUFFIX[tier + 1]
end

-- The client replaces the units when the language changes.
Format.units = { m = "m", km = "km", ly = "ly", ms = "m/s", kms = "km/s" }
local LIGHT_YEAR = 9.46e15 -- metres

local function thousands(value: number): string
	if value >= 100000 then
		return Format.number(value)
	elseif value >= 100 then
		return tostring(math.floor(value))
	end
	return (string.gsub(string.format("%.1f", math.floor(value * 10) / 10), "%.0$", ""))
end

function Format.distance(meters: number): string
	if meters < 10000 then
		return `{math.floor(meters)} {Format.units.m}`
	end
	if meters >= LIGHT_YEAR then
		return `{thousands(meters / LIGHT_YEAR)} {Format.units.ly}`
	end
	return `{thousands(meters / 1000)} {Format.units.km}`
end

function Format.speed(value: number): string
	if value < 10000 then
		return `{math.floor(value)} {Format.units.ms}`
	end
	return `{thousands(value / 1000)} {Format.units.kms}`
end

function Format.clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function Format.multiplier(value: number): string
	return "x" .. (string.gsub(string.gsub(string.format("%.2f", value), "0+$", ""), "%.$", ""))
end

return Format
