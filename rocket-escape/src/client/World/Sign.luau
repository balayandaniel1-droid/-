--!strict
-- Letters that hang in the air over things of the map.
local Players = game:GetService("Players")
local Client = script.Parent.Parent
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

local Sign = {}

-- width, height: in studs; distance: from which it is visible; offset: from the middle of the part, in world axes
function Sign.new(part: BasePart, name: string, width: number, height: number, distance: number, offset: Vector3?): BillboardGui
	return Kit.new("BillboardGui", {
		Name = name,
		Adornee = part,
		Size = UDim2.new(width, 0, height, 0),
		StudsOffsetWorldSpace = offset or Vector3.zero,
		MaxDistance = distance,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
end

-- One line of a sign; top and height are shares of the sign.
function Sign.line(parent: Instance, top: number, height: number, color: Color3, heavy: boolean?): TextLabel
	return Kit.text("", 10, {
		Position = UDim2.fromScale(0, top),
		Size = UDim2.fromScale(1, height),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = if heavy then Theme.FontHeavy else nil,
		TextColor3 = color,
		outline = if heavy then 2 else 1.5,
		Parent = parent,
	})
end

return Sign
