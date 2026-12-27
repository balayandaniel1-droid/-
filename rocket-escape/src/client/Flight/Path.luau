--!strict
-- The road of a flight: straight up from the pad, then a wide bend towards space.
-- Course coordinates: s studs forward, x to the right, y up.
local Path = {}
Path.__index = Path

local BEND, STEP = 200, 10
local CLIMB, START = math.rad(24), math.rad(90)
local UP = Vector3.yAxis

local function pitch(s: number): number
	local k = math.clamp(s / BEND, 0, 1)
	return START + (CLIMB - START) * k * k * (3 - 2 * k)
end

-- Way over the ground and height at every STEP of the bend.
local along: { number }, height: { number } = { 0 }, { 0 }
for i = 1, BEND / STEP do
	local angle = pitch((i - 0.5) * STEP)
	along[i + 1] = along[i] + math.cos(angle) * STEP
	height[i + 1] = height[i] + math.sin(angle) * STEP
end

-- origin: the middle of the rocket at s = 0; side: the horizontal direction of the flight
function Path.new(origin: Vector3, side: Vector3)
	return setmetatable({ origin = origin, side = side }, Path)
end
export type Path = typeof(Path.new(Vector3.zero, Vector3.zAxis))

function Path.at(self: Path, s: number): CFrame
	local angle = pitch(s)
	local forward = self.side * math.cos(angle) + UP * math.sin(angle)
	local top = UP * math.cos(angle) - self.side * math.sin(angle)
	local way, up = 0, s
	if s >= BEND then
		way = along[#along] + (s - BEND) * math.cos(CLIMB)
		up = height[#height] + (s - BEND) * math.sin(CLIMB)
	elseif s > 0 then
		local i = math.floor(s / STEP)
		local k = s / STEP - i
		way = along[i + 1] + (along[i + 2] - along[i + 1]) * k
		up = height[i + 1] + (height[i + 2] - height[i + 1]) * k
	end
	return CFrame.fromMatrix(self.origin + self.side * way + UP * up, forward:Cross(top), top, -forward)
end

return Path
