--!strict
-- The place of a car in 13 bytes: an unreliable message may have 1000 bytes, that is enough for a full server.
export type Place = { slot: number, x: number, y: number, z: number, yaw: number, steer: number, speed: number, drift: boolean, brake: boolean }

local Wire = { SIZE = 13 }
local TURN = 2 * math.pi

local function int(value: number, least: number, most: number): number
	return math.clamp(math.round(value), least, most)
end

function Wire.write(target: buffer, at: number, p: Place)
	buffer.writeu8(target, at, p.slot)
	buffer.writei16(target, at + 1, int(p.x * 40, -32768, 32767))
	buffer.writeu16(target, at + 3, int(p.y * 100, 0, 65535))
	buffer.writei16(target, at + 5, int(p.z * 40, -32768, 32767))
	buffer.writeu16(target, at + 7, int((p.yaw % TURN) / TURN * 65535, 0, 65535))
	buffer.writei8(target, at + 9, int(p.steer * 100, -100, 100))
	buffer.writei16(target, at + 10, int(p.speed * 50, -32768, 32767))
	buffer.writeu8(target, at + 12, (if p.drift then 1 else 0) + (if p.brake then 2 else 0))
end

function Wire.read(source: buffer, at: number): Place
	local flags = buffer.readu8(source, at + 12)
	return {
		slot = buffer.readu8(source, at),
		x = buffer.readi16(source, at + 1) / 40,
		y = buffer.readu16(source, at + 3) / 100,
		z = buffer.readi16(source, at + 5) / 40,
		yaw = buffer.readu16(source, at + 7) / 65535 * TURN,
		steer = buffer.readi8(source, at + 9) / 100,
		speed = buffer.readi16(source, at + 10) / 50,
		drift = flags % 2 == 1,
		brake = flags >= 2,
	}
end

return Wire
