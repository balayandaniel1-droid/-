--!strict
-- Short messages at the top of the screen and rewards flying in: icon and letters, without panels.
local Client = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.Format)
local State = require(Client.Core.State)
local Locale = require(Client.Core.Locale)
local Sound = require(Client.Core.Sound)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Parts = require(script.Parent.Parts)

local Toast = {}
local list: Frame? = nil
local count = 0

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
	local height = if Kit.compact then 34 else 46
	local frame = Kit.frame(
		{ Name = "Toast", Size = UDim2.fromOffset(0, height), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = count, Parent = parent },
		{ Kit.list(true, 6) }
	)
	if icon then
		Kit.icon(icon, { Size = UDim2.fromOffset(height + 6, height + 6), LayoutOrder = 1, Parent = frame })
	end
	Kit.text(text, height * 0.7, {
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Theme.FontHeavy,
		TextColor3 = if color then Kit.tint(color, 0.35) else Theme.White,
		outline = height * 0.09,
		LayoutOrder = 2,
		Parent = frame,
	})
	Kit.pop(frame, 0.5)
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
	for _, currency in Parts.Order do
		local amount = reward[currency]
		if amount and amount > 0 then
			local info = Parts.Currency[currency]
			Toast.show("+" .. Format.number(amount), info.color, info.icon)
		end
	end
end

function Toast.start()
	local root = Kit.screen("Toasts", 60)
	local rows = Kit.list(false, 4, "Center")
	local holder = Kit.frame({ Name = "List", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromOffset(600, 200), Parent = root }, { rows })
	list = holder
	-- Over an open window: one line above it. Otherwise one under another below the counters.
	Kit.windowChanged:connect(function()
		local window = Kit.openWindow() ~= nil
		holder.Position = if window then UDim2.new(0.5, 0, 0, 10) else UDim2.fromScale(0.5, 0.2)
		rows.FillDirection = if window then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		rows.Padding = UDim.new(0, if window then 14 else 4)
	end)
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
