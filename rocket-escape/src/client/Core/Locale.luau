--!strict
-- Texts of the interface in English and Russian. Names from the configs come as { en, ru } tables.
local LocalizationService = game:GetService("LocalizationService")
local Settings = require(script.Parent.Settings)
local Texts = require(script.Parent.Texts)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local State = require(script.Parent.State)

local Locale = {}

function Locale.language(): string
	local chosen = Settings.get("lang")
	if chosen == "en" or chosen == "ru" then
		return chosen
	end
	local id = string.lower(LocalizationService.RobloxLocaleId)
	for _, prefix in { "ru", "uk", "be", "kk" } do
		if string.sub(id, 1, 2) == prefix then
			return "ru"
		end
	end
	return "en"
end

local UNITS = {
	en = { m = "m", km = "km", ly = "ly", ms = "m/s", kms = "km/s" },
	ru = { m = "м", km = "км", ly = "св. г.", ms = "м/с", kms = "км/с" },
}
Format.units = UNITS[Locale.language()]
State.changed:connect(function(fields)
	if fields.settings then
		Format.units = UNITS[Locale.language()]
	end
end)

-- { en = "...", ru = "..." } -> text
function Locale.pick(value: any): string
	return if type(value) == "table" then value[Locale.language()] or value.en or "" else tostring(value)
end

-- string.upper leaves Russian letters as they are.
function Locale.upper(text: string): string
	local letters = {}
	for _, code in utf8.codes(string.upper(text)) do
		table.insert(letters, utf8.char(if code >= 0x430 and code <= 0x44F then code - 0x20 elseif code == 0x451 then 0x401 else code))
	end
	return table.concat(letters)
end

-- Text by key; {1}, {2} are replaced with the arguments.
function Locale.t(key: string, ...: any): string
	local entry = Texts[key]
	if not entry then
		warn("[Locale] no text " .. key)
		return key
	end
	local text = Locale.pick(entry)
	for i, value in { ... } do
		text = string.gsub(text, "{" .. i .. "}", (string.gsub(tostring(value), "%%", "%%%%")))
	end
	return text
end

return Locale
