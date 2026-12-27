--!strict
local Client = script.Parent.Parent.Parent
local Locale = require(Client.Core.Locale)
local Theme = require(Client.UI.Theme)
local Kit = require(Client.UI.Kit)
local Settings = require(Client.Core.Settings)

local function build(parent: Frame): () -> ()
	local compact = Kit.compact
	local list = Kit.scroll({ gap = 8, parent = parent })
	local updates = {}
	local height = if compact then 46 else 58
	local function row(order: number, key: string): Frame
		local frame = Kit.frame({ Name = key, Size = UDim2.new(1, -4, 0, height), BackgroundColor3 = Theme.Card, corner = 13, LayoutOrder = order, Parent = list })
		Kit.text(Locale.t("set_" .. key), if compact then 16 else 19, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, -20, 1, 0), Parent = frame })
		return frame
	end
	-- Ten steps, easy to hit with a finger.
	local function volume(order: number, key: string)
		local frame = row(order, key)
		local function change(delta: number)
			Settings.set(key, math.clamp(math.floor(((Settings.get(key) or 0) + delta) * 10 + 0.5) / 10, 0, 1))
		end
		local size = height - 14
		Kit.button({
			text = "−",
			textSize = 24,
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -268, 0.5, 0),
			size = UDim2.fromOffset(46, size),
			parent = frame,
			onClick = function()
				change(-0.1)
			end,
		})
		local _, set =
			Kit.bar({ anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -62, 0.5, 0), size = UDim2.fromOffset(198, 22), color = Theme.Blue, textSize = 14, parent = frame })
		Kit.button({
			text = "+",
			textSize = 24,
			anchor = Vector2.new(1, 0.5),
			position = UDim2.new(1, -8, 0.5, 0),
			size = UDim2.fromOffset(46, size),
			parent = frame,
			onClick = function()
				change(0.1)
			end,
		})
		table.insert(updates, function()
			local value = Settings.get(key) or 0
			set(value, `{math.floor(value * 100 + 0.5)}%`)
		end)
	end
	local function choice(order: number, key: string, options: { { value: any, text: string } })
		local frame = row(order, key)
		local holder = Kit.frame(
			{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.5, 0, 1, -12), Parent = frame },
			{ Kit.list(true, 6, "Right") }
		)
		for i, option in options do
			local button = Kit.button({
				text = Locale.t(option.text),
				textSize = if compact then 14 else 16,
				size = UDim2.new(1 / 3, -6, 1, 0),
				order = i,
				parent = holder,
				onClick = function()
					Settings.set(key, option.value)
				end,
			})
			table.insert(updates, function()
				button:set({ color = if Settings.get(key) == option.value then Theme.Blue else Theme.Grey })
			end)
		end
	end
	local switch = { { value = true, text = "on" }, { value = false, text = "off" } }
	volume(1, "music")
	volume(2, "sounds")
	choice(3, "effects", switch)
	choice(4, "shake", switch)
	choice(5, "quality", { { value = "auto", text = "auto" }, { value = "low", text = "low" }, { value = "high", text = "high" } })
	choice(6, "lang", { { value = "auto", text = "auto" }, { value = "en", text = "english" }, { value = "ru", text = "russian" } })
	return function()
		for _, update in updates do
			update()
		end
	end
end

Kit.window("Settings", "winSettings", "IconGear", Theme.Muted, { { id = "Settings", title = "winSettings", build = build } }, 760, 520)
return true
