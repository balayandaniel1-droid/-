--!strict
local Client = script.Parent.Parent.Parent
local Locale = require(Client.Core.Locale)
local Settings = require(Client.Core.Settings)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local gap = if compact then 6 else 10
	local updates = {}
	local COUNT = 6
	local function row(order: number, key: string, icon: string): Frame
		local frame = Kit.well({
			Name = key,
			Position = UDim2.new(0, 0, (order - 1) / COUNT, (order - 1) * gap / COUNT),
			Size = UDim2.new(1, 0, 1 / COUNT, -gap * (COUNT - 1) / COUNT),
			Parent = parent,
		})
		local size = if compact then 38 else 56
		Kit.icon(icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(size, size), Parent = frame })
		Kit.text(
			Locale.t("set_" .. key),
			if compact then 19 else 27,
			{ Position = UDim2.fromOffset(size + 18, 0), Size = UDim2.new(0.5, -size - 18, 1, 0), FontFace = Theme.FontHeavy, Parent = frame }
		)
		return frame
	end
	-- Ten steps, easy to hit with a finger.
	local size = if compact then 36 else 50
	local function volume(order: number, key: string, icon: string)
		local frame = row(order, key, icon)
		local function change(delta: number)
			Settings.set(key, math.clamp(math.floor(((Settings.get(key) or 0) + delta) * 10 + 0.5) / 10, 0, 1))
		end
		local function step(text: string, x: number, delta: number)
			Kit.button({
				text = text,
				textSize = if compact then 28 else 38,
				anchor = Vector2.new(1, 0.5),
				position = UDim2.new(1, x, 0.5, 0),
				size = UDim2.fromOffset(size + 8, size),
				parent = frame,
				onClick = function()
					change(delta)
				end,
			})
		end
		local width = if compact then 170 else 240
		step("−", -width - size - 28, -0.1)
		local _, set = Kit.bar({
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -size - 22, 0.5, 0),
			size = UDim2.fromOffset(width, if compact then 24 else 34),
			color = Theme.Lime,
			textSize = if compact then 16 else 22,
			parent = frame,
		})
		step("+", -8, 0.1)
		table.insert(updates, function()
			local value = Settings.get(key) or 0
			set(value, `{math.floor(value * 100 + 0.5)}%`)
		end)
	end
	local function switch(order: number, key: string, icon: string)
		local set = Kit.toggle({
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -9, 0.5, 0),
			size = UDim2.fromOffset(size * 2.4, size - 4),
			parent = row(order, key, icon),
			onClick = function(on: boolean)
				Settings.set(key, on)
			end,
		})
		table.insert(updates, function()
			set(Settings.get(key) ~= false)
		end)
	end
	local function choice(order: number, key: string, icon: string, options: { { value: any, text: string } })
		local holder = Kit.frame(
			{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.55, 0, 0, size), Parent = row(order, key, icon) },
			{ Kit.list(true, 8, "Right") }
		)
		for i, option in options do
			local button = Kit.button({
				text = Locale.t(option.text),
				textSize = if compact then 16 else 22,
				size = UDim2.new(1 / 3, -6, 1, 0),
				order = i,
				parent = holder,
				onClick = function()
					Settings.set(key, option.value)
				end,
			})
			table.insert(updates, function()
				button:set({ color = if Settings.get(key) == option.value then Theme.Lime else Theme.Dark })
			end)
		end
	end
	volume(1, "music", "Note")
	volume(2, "sounds", "Speaker")
	volume(3, "bright", "Sun")
	switch(4, "effects", "Spark")
	switch(5, "shake", "Shake")
	choice(6, "quality", "Screen", { { value = "auto", text = "auto" }, { value = "low", text = "low" }, { value = "high", text = "high" } })
	choice(7, "lang", "Globe", { { value = "auto", text = "auto" }, { value = "en", text = "english" }, { value = "ru", text = "russian" } })
	return function()
		for _, update in updates do
			update()
		end
	end
end

Kit.window("Settings", "winSettings", Theme.Blue, { { id = "Settings", title = "winSettings", icon = "Gear", build = build } }, 800, 560)
return true
