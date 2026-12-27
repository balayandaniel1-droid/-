--!strict
-- Building blocks of the interface: text, buttons, 3D icons, bars, tabs, windows.
-- Everything is laid out on a virtual screen (see Kit.layout), so one design fits phones, tablets and PC.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Theme = require(script.Parent.Theme)
local Models = require(Client.Core.Models)
local Signal = require(Client.Core.Signal)
local Sound = require(Client.Core.Sound)
local Locale = require(Client.Core.Locale)

local Kit = {
	resized = Signal.new(),
	compact = false, -- phone: little height
	width = 1280,
	height = 720,
	scale = 1,
}
type Props = { [any]: any }

---------------------------------------------------------------- instances
-- Kit.new("Frame", { Size = ..., Parent = ... }, { child, child })
function Kit.new(class: string, props: Props?, children: { any }?): any
	local item = Instance.new(class :: any) :: any
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	local parent = nil
	for name, value in props or {} do
		if name == "Parent" then
			parent = value
		elseif name == "corner" then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, value)
			corner.Parent = item
		elseif name == "padding" then
			local padding = Instance.new("UIPadding")
			local all = type(value) == "number"
			padding.PaddingLeft = UDim.new(0, if all then value else value[1])
			padding.PaddingRight = UDim.new(0, if all then value else value[1])
			padding.PaddingTop = UDim.new(0, if all then value else value[2])
			padding.PaddingBottom = UDim.new(0, if all then value else value[2])
			padding.Parent = item
		elseif name == "stroke" then
			local stroke = Instance.new("UIStroke")
			stroke.Color = value[1]
			stroke.Thickness = value[2]
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Parent = item
		else
			item[name] = value
		end
	end
	for _, child in children or {} do
		if child then
			child.Parent = item
		end
	end
	item.Parent = parent
	return item
end
local new = Kit.new

function Kit.frame(props: Props?, children: { any }?): Frame
	local settings: Props = props or {}
	if settings.BackgroundColor3 == nil then
		settings.BackgroundTransparency = 1
	end
	return new("Frame", settings, children)
end

-- horizontal: boolean; align: "Left" | "Center" | "Right"
function Kit.list(horizontal: boolean, gap: number, align: string?, vertical: string?): UIListLayout
	return new("UIListLayout", {
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = (Enum.HorizontalAlignment :: any)[align or "Left"],
		VerticalAlignment = (Enum.VerticalAlignment :: any)[vertical or (if horizontal then "Center" else "Top")],
	})
end

-- outline: thickness of a dark outline around the letters
function Kit.text(text: string, size: number, props: Props?): TextLabel
	local settings: Props = props or {}
	local outline, corner = settings.outline, settings.corner
	settings.outline, settings.corner = nil, nil
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		Text = text,
		TextSize = size,
		TextColor3 = Theme.Ink,
		Size = UDim2.new(1, 0, 0, math.ceil(size * 1.3)),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for name, value in settings do
		label[name] = value
	end
	if corner then
		new("UICorner", { CornerRadius = UDim.new(0, corner), Parent = label })
	end
	if outline then
		new("UIStroke", { Color = Theme.Ink, Thickness = outline, LineJoinMode = Enum.LineJoinMode.Round, Parent = label })
	end
	return label
end

function Kit.darker(color: Color3, amount: number?): Color3
	return color:Lerp(Color3.new(0, 0, 0.08), amount or 0.28)
end

function Kit.tint(color: Color3, amount: number): Color3
	return color:Lerp(Theme.White, amount)
end

function Kit.tween(item: Instance, seconds: number, goal: Props, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(item, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal :: any)
	tween:Play()
	return tween
end

-- Short jump of an element: purchase, reward, new badge.
function Kit.pop(item: GuiObject, size: number?)
	local scale = item:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = item })
	scale.Scale = size or 1.18
	Kit.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

---------------------------------------------------------------- 3D icons
local FOV = 22
-- The same model as in the game, seen from the front right and slightly above.
-- options: spin (slow rotation), silhouette (locked item)
function Kit.icon(name: string, props: Props?, options: { spin: boolean?, silhouette: boolean?, turn: number? }?): ViewportFrame
	local settings: { spin: boolean?, silhouette: boolean?, turn: number? } = options or {}
	local view = new("ViewportFrame", {
		Name = "Icon_" .. name,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(150, 155, 180),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(0.5, -1, 0.7),
		Size = UDim2.fromOffset(40, 40),
	})
	for key, value in props or {} do
		view[key] = value
	end
	local info = Models.info(name)
	if not info then
		return view
	end
	view:SetAttribute("Model", name)
	view:SetAttribute("Silhouette", settings.silhouette == true)
	Models.create(name, CFrame.identity, { parent = view, color = if settings.silhouette then Theme.Grey else nil })
	local center = Vector3.new(info.centre[1], info.centre[2], info.centre[3])
	local size = Vector3.new(info.size[1], info.size[2], info.size[3])
	local radius = math.max(size.Y, math.sqrt(size.X * size.X + size.Z * size.Z) * 0.92) / 2
	local distance = radius / math.tan(math.rad(FOV / 2)) * 1.08 + size.Z / 2
	local camera = new("Camera", { FieldOfView = FOV, Parent = view }) :: Camera
	view.CurrentCamera = camera
	local function look(turn: number)
		local direction = CFrame.Angles(0, turn, 0) * CFrame.Angles(math.rad(14), 0, 0)
		-- Models look along -Z, so the camera stands on that side.
		camera.CFrame = CFrame.lookAt(center + direction:VectorToWorldSpace(Vector3.new(0, 0, -distance)), center)
	end
	look(settings.turn or math.rad(-28))
	if settings.spin then
		local angle = math.rad(-28)
		local connection: RBXScriptConnection
		connection = RunService.PreRender:Connect(function(dt)
			if not view:IsDescendantOf(game) then
				connection:Disconnect()
			elseif view.Visible then
				angle += dt * 0.7
				look(angle)
			end
		end)
	end
	return view
end

---------------------------------------------------------------- buttons
export type Button = {
	frame: Frame,
	set: (self: Button, props: Props) -> (), -- text, icon, color, enabled
}

-- props: text, icon, color, size, textSize, onClick, order, position, anchor, parent
function Kit.button(props: Props): Button
	local color: Color3 = props.color or Theme.Blue
	local lip = 4
	local enabled = props.enabled ~= false
	local holder = Kit.frame({
		Name = props.name or "Button",
		Size = props.size or UDim2.fromOffset(150, 44),
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		LayoutOrder = props.order or 0,
	})
	local base =
		Kit.frame({ Name = "Lip", Size = UDim2.new(1, 0, 1, -lip), Position = UDim2.fromOffset(0, lip), corner = 11, BackgroundColor3 = Kit.darker(color), Parent = holder })
	local face = new("TextButton", {
		Name = "Face",
		Size = UDim2.new(1, 0, 1, -lip),
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Text = "",
		corner = 11,
		Parent = holder,
	})
	local row = Kit.frame({ Name = "Row", Size = UDim2.fromScale(1, 1), Parent = face }, { Kit.list(true, 6, "Center") })
	local iconSize = math.floor((props.textSize or 18) * 1.45)
	local icon: ViewportFrame? = nil
	local label = Kit.text(props.text or "", props.textSize or 18, {
		Size = UDim2.fromOffset(0, iconSize),
		AutomaticSize = Enum.AutomaticSize.X,
		TextColor3 = Theme.White,
		FontFace = Theme.FontHeavy,
		LayoutOrder = 2,
		outline = 2,
		Parent = row,
	})
	local iconName: string? = nil
	local function setIcon(name: string?)
		if iconName ~= name then
			iconName = name
			if icon then
				icon:Destroy()
				icon = nil
			end
			if name then
				icon = Kit.icon(name, { Size = UDim2.fromOffset(iconSize, iconSize), LayoutOrder = 1, Parent = row })
			end
		end
	end
	setIcon(props.icon)
	local function paint()
		local shown = if enabled then color else Theme.Grey
		face.BackgroundColor3 = shown
		base.BackgroundColor3 = Kit.darker(shown)
	end
	paint()

	local function press(down: boolean)
		Kit.tween(face, 0.07, { Position = UDim2.fromOffset(0, if down then lip - 1 else 0) })
	end
	face.MouseButton1Down:Connect(function()
		press(true)
	end)
	face.MouseButton1Up:Connect(function()
		press(false)
	end)
	face.MouseEnter:Connect(function()
		if enabled then
			Kit.tween(face, 0.1, { BackgroundColor3 = Kit.tint(color, 0.14) })
		end
	end)
	face.MouseLeave:Connect(function()
		press(false)
		paint()
	end)
	local busy = false
	face.Activated:Connect(function()
		if busy then
			return
		end
		Sound.play(if enabled then "click" else "error")
		if props.onClick and (enabled or props.always) then
			-- One request at a time: a double tap must not buy twice.
			busy = true
			local ok, err = pcall(props.onClick)
			busy = false
			if not ok then
				warn(`[UI] {err}`)
			end
		end
	end)

	local self = { frame = holder } :: any
	function self.set(_, change: Props)
		if change.text ~= nil then
			label.Text = change.text
			label.Visible = change.text ~= ""
		end
		if change.icon ~= nil then
			setIcon(if change.icon == false then nil else change.icon)
		end
		if change.color ~= nil then
			color = change.color
		end
		if change.enabled ~= nil then
			enabled = change.enabled
		end
		paint()
	end
	holder.Parent = props.parent
	return self
end

-- Square button of the HUD: white tile, icon, caption under it, red badge.
function Kit.tile(props: Props): (Frame, (count: number) -> ())
	local size = props.size or 66
	local color = props.color or Theme.Blue
	local holder = Kit.frame({ Name = props.name or "Tile", Size = UDim2.fromOffset(size, size + 15), LayoutOrder = props.order or 0, Parent = props.parent })
	local face = new("TextButton", {
		Name = "Face",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Text = "",
		corner = 16,
		stroke = { Theme.White, 3 },
		Parent = holder,
	})
	Kit.icon(props.icon, { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.5, 0.47), AnchorPoint = Vector2.new(0.5, 0.5), Parent = face })
	Kit.text(props.text, if size < 60 then 12 else 14, {
		Position = UDim2.new(0.5, 0, 0, size - 9),
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(size + 24, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Theme.White,
		FontFace = Theme.FontHeavy,
		outline = 2,
		ZIndex = 3,
		Parent = holder,
	})
	local badge = Kit.text("", 13, {
		Name = "Badge",
		Size = UDim2.fromOffset(22, 22),
		Position = UDim2.new(1, -13, 0, -9),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.Red,
		TextColor3 = Theme.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		corner = nil,
		Visible = false,
		ZIndex = 4,
		Parent = holder,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = badge })
	local scale = new("UIScale", { Parent = face })
	face.MouseEnter:Connect(function()
		Kit.tween(scale, 0.12, { Scale = 1.07 })
	end)
	face.MouseLeave:Connect(function()
		Kit.tween(scale, 0.12, { Scale = 1 })
	end)
	face.Activated:Connect(function()
		Sound.play("click")
		Kit.pop(face, 0.9)
		props.onClick()
	end)
	local shown = 0
	return holder,
		function(count: number)
			badge.Visible = count > 0
			badge.Text = if count > 9 then "9+" else tostring(count)
			if count > shown then
				Kit.pop(badge, 1.5)
			end
			shown = count
		end
end

---------------------------------------------------------------- small parts
-- Returns the frame and a setter(share 0..1, text).
function Kit.bar(props: Props): (Frame, (share: number, text: string?) -> ())
	local frame = Kit.frame({
		Name = "Bar",
		Size = props.size or UDim2.new(1, 0, 0, 16),
		Position = props.position,
		AnchorPoint = props.anchor,
		LayoutOrder = props.order,
		BackgroundColor3 = props.back or Theme.Line,
		corner = 8,
		ClipsDescendants = true,
		Parent = props.parent,
	} :: Props)
	local fill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = props.color or Theme.Green, corner = 8, Parent = frame })
	local label = Kit.text(
		"",
		props.textSize or 12,
		{ Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Theme.White, outline = 1.5, ZIndex = 2, Parent = frame }
	)
	return frame, function(share: number, text: string?)
		Kit.tween(fill, 0.25, { Size = UDim2.fromScale(math.clamp(share, 0, 1), 1) })
		label.Text = text or ""
	end
end

-- Coloured pill with an icon and a number.
function Kit.pill(icon: string, text: string, props: Props?): (Frame, TextLabel)
	local settings: Props = props or {}
	local height = settings.height or 26
	local frame = Kit.frame({
		Name = "Pill",
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = settings.color or Theme.Ink,
		LayoutOrder = settings.order or 0,
		corner = math.floor(height / 2),
		padding = { 8, 0 },
		Parent = settings.parent,
	}, { Kit.list(true, 4) })
	Kit.icon(icon, { Size = UDim2.fromOffset(height - 4, height - 4), LayoutOrder = 1, Parent = frame })
	local label = Kit.text(
		text,
		math.floor(height * 0.6),
		{ Size = UDim2.fromOffset(0, height), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = settings.textColor or Theme.White, LayoutOrder = 2, Parent = frame }
	)
	return frame, label
end

-- List that scrolls and grows with its content. grid = Vector2 cell size.
function Kit.scroll(props: Props): ScrollingFrame
	local frame = new("ScrollingFrame", {
		Name = props.name or "Scroll",
		BackgroundTransparency = 1,
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position or UDim2.new(),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = if props.horizontal then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
		ScrollingDirection = if props.horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
		ScrollBarThickness = if props.horizontal then 0 else 5,
		ScrollBarImageColor3 = Theme.Grey,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		padding = props.padding or 4,
	})
	if props.grid then
		new("UIGridLayout", {
			CellSize = UDim2.fromOffset(props.grid.X, props.grid.Y),
			CellPadding = UDim2.fromOffset(props.gap or 10, props.gap or 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			Parent = frame,
		})
	else
		local layout = Kit.list(props.horizontal == true, props.gap or 10)
		layout.Parent = frame
	end
	frame.Parent = props.parent
	return frame
end

-- Row of small round chips; returns a function that selects one.
export type Chip = { id: string, text: string, color: Color3? }
function Kit.chips(list: { Chip }, props: Props, onPick: (string) -> ()): (GuiObject, (string) -> ())
	local row = Kit.scroll({
		name = "Chips",
		horizontal = true,
		size = props.size or UDim2.new(1, 0, 0, 36),
		position = props.position,
		gap = 6,
		padding = { 2, 2 },
		parent = props.parent,
	})
	local buttons: { [string]: { any } } = {}
	local function select(id: string)
		for key, entry in buttons do
			local on = key == id
			entry[1].BackgroundColor3 = if on then entry[2] else Theme.Card
			entry[1].TextColor3 = if on then Theme.White else Theme.Ink
		end
	end
	for i, chip in list do
		local button = new("TextButton", {
			Name = chip.id,
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Theme.Card,
			AutoButtonColor = false,
			FontFace = Theme.Font,
			Text = chip.text,
			TextSize = 15,
			TextColor3 = Theme.Ink,
			LayoutOrder = i,
			corner = 15,
			padding = { 13, 0 },
			Parent = row,
		})
		buttons[chip.id] = { button, chip.color or Theme.Blue }
		button.Activated:Connect(function()
			Sound.play("click")
			select(chip.id)
			onPick(chip.id)
		end)
	end
	return row, select
end

---------------------------------------------------------------- screens
function Kit.screen(name: string, order: number): Frame
	local gui = new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local root = Kit.frame({ Name = "Root", Parent = gui })
	local scale = new("UIScale", { Parent = root })
	local function fit()
		scale.Scale = Kit.scale
		root.Size = UDim2.fromScale(1 / Kit.scale, 1 / Kit.scale)
	end
	Kit.resized:connect(fit)
	fit()
	return root
end

-- Height of the Roblox bar in virtual pixels: nothing of ours goes under its buttons.
function Kit.topInset(): number
	return math.ceil(GuiService.TopbarInset.Height / Kit.scale)
end

function Kit.layout()
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	if size.X < 2 or size.Y < 2 then
		return
	end
	local compact = size.Y < 500
	local wanted = if compact
		then math.min(size.Y / 430, size.X / 780)
		elseif size.Y < 900 then math.min(size.Y / 760, size.X / 1180)
		else math.min(size.Y / 860, size.X / 1180, 1.8)
	Kit.compact = compact
	Kit.scale = math.max(wanted, 0.45)
	Kit.width = size.X / Kit.scale
	Kit.height = size.Y / Kit.scale
	Kit.resized:fire()
end

function Kit.start()
	Kit.layout()
	local function watch()
		local camera = Workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(Kit.layout)
			Kit.layout()
		end
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watch)
	watch()
end

---------------------------------------------------------------- windows
export type Tab = { id: string, title: string, build: (parent: Frame) -> () -> () }
type Window = {
	name: string,
	title: string,
	icon: string,
	color: Color3,
	tabs: { Tab },
	width: number,
	height: number,
	frame: Frame?,
	tab: string?,
	pages: { [string]: { frame: Frame, update: () -> () } },
	select: ((string) -> ())?,
}
local windows: { [string]: Window } = {}
local opened: string? = nil
local layer: Frame? = nil
local shade: TextButton? = nil
Kit.windowChanged = Signal.new() -- name or nil

function Kit.window(name: string, title: string, icon: string, color: Color3, tabs: { Tab }, width: number?, height: number?)
	windows[name] =
		{ name = name, title = title, icon = icon, color = color, tabs = tabs, width = width or 940, height = height or 580, frame = nil, tab = nil, pages = {}, select = nil }
end

function Kit.openWindow(): string?
	return opened
end

-- Updates the visible page of the open window.
function Kit.refresh()
	local window = opened and windows[opened]
	local page = window and window.tab and window.pages[window.tab]
	if page then
		page.update()
	end
end

local function create(window: Window, parent: Frame)
	local compact = Kit.compact
	local head = if compact then 44 else 58
	local frame = Kit.frame({
		Name = window.name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Theme.Panel,
		corner = 20,
		stroke = { Theme.Ink, 4 },
		Parent = parent,
	})
	local function fit()
		frame.Size = UDim2.fromOffset(math.min(Kit.width - 24, window.width), math.min(Kit.height - (if Kit.compact then 16 else 90), window.height))
	end
	fit()
	-- Header: colour, icon, title, close button.
	local header = Kit.frame({ Name = "Header", Size = UDim2.new(1, 0, 0, head), BackgroundColor3 = window.color, corner = 18, Parent = frame })
	Kit.frame({ Name = "Square", Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20), BackgroundColor3 = window.color, Parent = header })
	Kit.icon(window.icon, { Size = UDim2.fromOffset(head + 6, head + 6), Position = UDim2.fromOffset(12, -8), ZIndex = 2, Parent = header })
	Kit.text(Locale.t(window.title), if compact then 24 else 30, {
		Name = "Title",
		Position = UDim2.fromOffset(head + 26, 0),
		Size = UDim2.new(1, -150, 1, 0),
		FontFace = Theme.FontHeavy,
		TextColor3 = Theme.White,
		outline = 2.5,
		ZIndex = 2,
		Parent = header,
	})
	local close = new("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(head - 12, head - 12),
		BackgroundColor3 = Theme.Red,
		AutoButtonColor = false,
		FontFace = Theme.FontHeavy,
		Text = "X",
		TextSize = if compact then 20 else 26,
		TextColor3 = Theme.White,
		corner = 12,
		ZIndex = 2,
		Parent = header,
	})
	close.Activated:Connect(function()
		Kit.close()
	end)

	local top = head + 10
	local many = #window.tabs > 1
	local buttons: { [string]: TextButton } = {}
	local tabHeight = if compact then 34 else 40
	if many then
		local row = Kit.frame({ Name = "Tabs", Position = UDim2.fromOffset(14, top), Size = UDim2.new(1, -28, 0, tabHeight), Parent = frame }, { Kit.list(true, 8) })
		for i, tab in window.tabs do
			local button = new("TextButton", {
				Name = tab.id,
				Size = UDim2.new(1 / #window.tabs, -8 + 8 / #window.tabs, 1, 0),
				AutoButtonColor = false,
				FontFace = Theme.FontHeavy,
				Text = Locale.t(tab.title),
				TextSize = if compact then 16 else 18,
				BackgroundColor3 = Theme.Card,
				TextColor3 = Theme.Ink,
				LayoutOrder = i,
				corner = 11,
				Parent = row,
			})
			buttons[tab.id] = button
			button.Activated:Connect(function()
				Sound.play("click")
				if window.select then
					window.select(tab.id)
				end
			end)
		end
		top += tabHeight + 10
	end
	local body = Kit.frame({ Name = "Body", Position = UDim2.fromOffset(14, top), Size = UDim2.new(1, -28, 1, -top - 12), Parent = frame })
	window.frame = frame
	window.select = function(id: string)
		window.tab = id
		for key, button in buttons do
			button.BackgroundColor3 = if key == id then window.color else Theme.Card
			button.TextColor3 = if key == id then Theme.White else Theme.Ink
		end
		for key, page in window.pages do
			page.frame.Visible = key == id
		end
		local page = window.pages[id]
		if not page then
			for _, tab in window.tabs do
				if tab.id == id then
					local holder = Kit.frame({ Name = id, Size = UDim2.fromScale(1, 1), Parent = body })
					page = { frame = holder, update = tab.build(holder) }
					window.pages[id] = page
				end
			end
		end
		if page then
			page.update()
		end
	end
end

function Kit.close()
	local window = opened and windows[opened]
	opened = nil
	if window and window.frame then
		local frame = window.frame :: Frame
		Sound.play("open", 0.8)
		local scale = frame:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = frame })
		Kit.tween(scale, 0.12, { Scale = 0.85 })
		task.delay(0.12, function()
			if opened ~= window.name then
				frame.Visible = false
			end
		end)
	end
	if shade then
		shade.Visible = false
	end
	Kit.windowChanged:fire(nil)
end

function Kit.open(name: string, tab: string?)
	local window = windows[name]
	if not window then
		warn("[UI] no window " .. name)
		return
	end
	if not layer then
		layer = Kit.screen("Windows", 20)
		shade = new(
			"TextButton",
			{ Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.55, AutoButtonColor = false, Text = "", Parent = layer }
		);
		(shade :: TextButton).Activated:Connect(function()
			Kit.close()
		end)
	end
	local previous = opened and windows[opened]
	if previous and previous ~= window and previous.frame then
		previous.frame.Visible = false
	end
	opened = name
	if not window.frame then
		create(window, layer :: Frame)
	end
	local frame = window.frame :: Frame
	frame.Visible = true
	if shade then
		shade.Visible = true
	end
	if window.select then
		window.select(tab or window.tab or window.tabs[1].id)
	end
	local scale = frame:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = frame })
	scale.Scale = 0.85
	Kit.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	Sound.play("open")
	Kit.windowChanged:fire(name)
end

-- After a change of the language or of the screen the windows are built again on the next opening.
function Kit.forget()
	local current = opened
	local currentTab = current and windows[current].tab
	for _, window in windows do
		if window.frame then
			window.frame:Destroy()
		end
		window.frame, window.pages, window.select = nil, {}, nil
	end
	if current then
		opened = nil
		Kit.open(current, currentTab)
	end
end

return Kit
