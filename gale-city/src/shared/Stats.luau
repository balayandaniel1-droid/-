--!strict
-- What follows from a profile: numbers of the car, prices, payments. The server decides with it, the client shows it.
local Cars = require(script.Parent.Config.Cars)
local GameConfig = require(script.Parent.Config.GameConfig)

local Stats = {}

function Stats.level(data: any, car: string, part: string): number
	local own = data.cars[car]
	return own and own[part] or 0
end

-- Numbers for Drive of a car with its upgrades.
function Stats.car(id: string, own: any?): Cars.Car
	local base = Cars.ById[id] or Cars.List[1]
	local car: Cars.Car = table.clone(base)
	local U = GameConfig.UPGRADES
	local engine, grip = own and own.engine or 0, own and own.grip or 0
	car.top *= 1 + engine * U.engine.top
	car.pull *= 1 + engine * U.engine.pull
	car.grip *= 1 + grip * U.grip.grip
	car.turn *= 1 + grip * U.grip.turn
	return car
end

-- Price of the next level, nil when there is none.
function Stats.upgradePrice(data: any, car: string, part: string): number?
	local rule, base = GameConfig.UPGRADES[part], Cars.ById[car]
	if not rule or not base then
		return nil
	end
	local level = Stats.level(data, car, part)
	if level >= rule.max then
		return nil
	end
	local factor = 1 + base.price / 9000
	return math.floor(rule.price * rule.growth ^ level * factor / 10 + 0.5) * 10
end

function Stats.pay(data: any): number
	return 1 + Stats.level(data, data.car, "cabin") * GameConfig.UPGRADES.cabin.pay
end

-- Seconds for a trip that still count as quick.
function Stats.par(distance: number): number
	return 9 + distance / 46
end

return Stats
