--!strict
-- Cuts the names of the players out of a text, for the technical reports.
local Players = game:GetService("Players")

local MARK = "<player>"

return function(text: string): string
	for _, player in Players:GetPlayers() do
		for _, name in { player.Name, player.DisplayName } do
			local first, last = string.find(text, name, 1, true)
			while first and last do
				text = string.sub(text, 1, first - 1) .. MARK .. string.sub(text, last + 1)
				first, last = string.find(text, name, first + #MARK, true)
			end
		end
	end
	return text
end
