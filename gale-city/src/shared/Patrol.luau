--!strict
-- The driver of a patrol car: follows the player along the streets, straight on when there is no house between them.
local City = require(script.Parent.City)
local Drive = require(script.Parent.Drive)

export type Mind = { stuck: number, back: number, side: number }

local Patrol = {}

function Patrol.mind(side: number): Mind
	return { stuck = 0, back = 0, side = side }
end

local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- Point to drive to now.
function Patrol.aim(x: number, z: number, tx: number, tz: number): (number, number)
	if not City.blocked(x, z, tx, tz) then
		return tx, tz
	end
	local points = City.route(x, z, tx, tz)
	-- the furthest point of the way that can be seen
	for i = #points, 1, -1 do
		local p = points[i]
		if (p.X - x) ^ 2 + (p.Y - z) ^ 2 > 60 and not City.blocked(x, z, p.X, p.Y) then
			return p.X, p.Y
		end
	end
	return points[1].X, points[1].Y
end

function Patrol.think(mind: Mind, body: Drive.Body, target: Drive.Body, dt: number): Drive.Input
	local far = math.sqrt((target.x - body.x) ^ 2 + (target.z - body.z) ^ 2)
	-- aims in front of a fast car, every patrol at another side of it
	local lead = math.clamp(far / 90, 0, 0.7)
	local sx, sz = math.cos(target.yaw) * mind.side * math.min(far * 0.1, 7), -math.sin(target.yaw) * mind.side * math.min(far * 0.1, 7)
	local ax, az = Patrol.aim(body.x, body.z, target.x + target.vx * lead + sx, target.z + target.vz * lead + sz)
	local want = math.atan2(-(ax - body.x), -(az - body.z))
	local off = wrap(want - body.yaw)
	if mind.back > 0 then
		mind.back -= dt
		return { gas = 0, brake = 1, steer = math.clamp(off * 2, -1, 1), drift = false }
	end
	mind.stuck = if math.abs(body.speed) < 6 and far > 22 then mind.stuck + dt else 0
	if mind.stuck > 0.9 then
		mind.stuck, mind.back = 0, 0.9
	end
	-- next to a car that hardly moves: stands still instead of pushing it along the street
	if far < 17 and math.sqrt(target.vx ^ 2 + target.vz ^ 2) < 14 then
		return { gas = 0, brake = if body.speed > 1 then 1 else 0, steer = 0, drift = false }
	end
	local sharp = math.abs(off)
	local close = far < 26 and math.sqrt(target.vx ^ 2 + target.vz ^ 2) < 14
	-- slower before a corner
	local corner = math.sqrt((ax - body.x) ^ 2 + (az - body.z) ^ 2)
	local fast = sharp > 0.7 and body.speed > 34 or (far > 45 and corner < 26 and body.speed > 58)
	return {
		gas = if close and body.speed > 10 or fast then 0 else 1,
		brake = if fast or (close and body.speed > 16) then 1 else 0,
		steer = math.clamp(-off * 2.6, -1, 1),
		drift = sharp > 0.9 and body.speed > 40,
	}
end

return Patrol
