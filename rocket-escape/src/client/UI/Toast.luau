--!strict
-- Short messages at the top of the screen and rewards flying in.
local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.Format)
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)

local Toast = {}
local list: Frame? = nil
local count = 0
local ICON: { [string]: string } = { coins = "Coin", gems = "Gem", rp = "Flask" }

function Toast.show(text: string, color: Color3?, icon: string?)
	local parent = list
	if not parent then
		return
	end
	count += 1
	-- No more than three at once.
	local shown: { Instance } = {}
	for _, child in parent:GetChildren() do
		if child:IsA("Frame") then
			table.insert(shown, child)
		end
	end
	if #shown >= 3 then
		shown[1]:Destroy()
	end
	local frame = Kit.frame({
		Name = "Toast",
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = color or Theme.Ink,
		corner = 14,
		padding = { 16, 0 },
		LayoutOrder = count,
		Parent = parent,
	}, { Kit.list(true, 8) })
	if icon then
		Kit.icon(icon, { Size = UDim2.fromOffset(36, 36), LayoutOrder = 1, Parent = frame })
	end
	Kit.text(text, 18, { Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Theme.White, LayoutOrder = 2, Parent = frame })
	Kit.pop(frame, 0.6)
	task.delay(2.6, function()
		local scale = frame:FindFirstChildOfClass("UIScale")
		if scale then
			Kit.tween(scale, 0.18, { Scale = 0 })
		end
		task.wait(0.2)
		frame:Destroy()
	end)
end

function Toast.reward(reward: { [string]: number }, title: string?)
	if title then
		Toast.show(Locale.t(title), Theme.Violet, "Artifact")
	end
	for _, currency in { "coins", "gems", "rp" } do
		local amount = reward[currency]
		if amount and amount > 0 then
			Toast.show("+" .. Format.number(amount), Theme.Ink, ICON[currency])
		end
	end
end

function Toast.start()
	local root = Kit.screen("Toasts", 60)
	local holder = Kit.frame(
		{ Name = "List", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(500, 200), Parent = root },
		{ Kit.list(false, 8, "Center") }
	)
	list = holder
	local lastError, lastAt = "", 0
	State.failed:connect(function(key)
		-- "busy" only means that the button was pressed too fast.
		if key == "busy" or (key == lastError and os.clock() - lastAt < 1.5) then
			return
		end
		lastError, lastAt = key, os.clock()
		Sound.play("error")
		Toast.show(Locale.t("err_" .. key), Theme.Red)
	end)
	State.on("notice", function(key)
		Toast.show(Locale.t("err_" .. key), Theme.Red)
	end)
end

return Toast
