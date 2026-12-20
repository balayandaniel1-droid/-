--!strict
-- ServerScriptService/Economy  (ModuleScript)
--
-- Деньги игроков: Player.leaderstats.Cash (IntValue, видно в таблице игроков).
-- Менять Cash можно ТОЛЬКО через этот модуль и только на сервере.
-- leaderstats создаётся сам для каждого игрока, как только модуль подключён через require.

local Players = game:GetService("Players")

local START_CASH = 200

local Economy = {}

local function getCashValue(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = if leaderstats then leaderstats:FindFirstChild("Cash") else nil
	if cash and cash:IsA("IntValue") then
		return cash
	end
	return nil
end

local function setupPlayer(player: Player)
	if player:FindFirstChild("leaderstats") then
		return -- уже создано
	end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats" -- имя ровно такое: Roblox покажет Cash в таблице игроков
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Value = START_CASH
	cash.Parent = leaderstats
	leaderstats.Parent = player
end

function Economy.GetCash(player: Player): number
	local cash = getCashValue(player)
	return if cash then cash.Value else 0
end

function Economy.AddCash(player: Player, amount: number)
	local cash = getCashValue(player)
	if cash and amount > 0 then
		cash.Value += math.floor(amount)
	end
end

-- Списывает деньги, только если их хватает. true = списано.
function Economy.TrySpend(player: Player, amount: number): boolean
	local cash = getCashValue(player)
	if not cash or amount < 0 or cash.Value < amount then
		return false
	end
	cash.Value -= amount
	return true
end

function Economy.AddCashToAll(amount: number)
	for _, player in Players:GetPlayers() do
		Economy.AddCash(player, amount)
	end
end

-- Рестарт игры: всем игрокам на сервере снова стартовые деньги
function Economy.ResetAll()
	for _, player in Players:GetPlayers() do
		local cash = getCashValue(player)
		if cash then
			cash.Value = START_CASH
		end
	end
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in Players:GetPlayers() do -- кто успел зайти до загрузки модуля
	setupPlayer(player)
end

return Economy
