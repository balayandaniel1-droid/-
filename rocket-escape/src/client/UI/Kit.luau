--!strict
-- Building blocks of the interface: plates with studs, texts, icons, buttons, bars, windows.
-- Everything is laid out on a virtual screen (see Kit.layout), so one design fits phones, tablets and PC.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Theme = require(script.Parent.Theme)
local Enchanted = require(Client.Core.Enchanted)
local Models = require(Client.Core.Models)
local Signal = require(Client.Core.Signal)
local Sound = require(Client.Core.Sound)
local Locale = require(Client.Core.Locale)
local Settings = require(Client.Core.Settings)

local Kit = {
	resized = Signal.new(),
	windowChanged = Signal.new(), -- name or nil
	compact = false, -- phone: little height
	width = 1280,
	height = 720,
	scale = 1,
	balance = nil :: ((header: Frame) -> () -> ())?, -- draws the money of the player in the header of a window
	targets = {} :: { [string]: GuiObject }, -- elements the tutorial points at
	inside = Vector2.new(900, 500), -- size of the body of the window that is being built
}
type Props = { [any]: any }

---------------------------------------------------------------- instances
-- Kit.new("Frame", { Size = ..., Parent = ... }, { child, child })
-- Short forms: corner = 8, padding = 4 or { x, y }, stroke = { color, thickness }, gradient = { from, to, rotation }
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
		elseif name == "gradient" then
			item.BackgroundColor3 = Theme.White
			local gradient = Instance.new("UIGradient")
			gradient.Color = ColorSequence.new(value[1], value[2])
			gradient.Rotation = value[3] or 90
			gradient.Parent = item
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
	if settings.BackgroundColor3 == nil and settings.gradient == nil then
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

-- White letters with a dark outline; outline = false: without it.
function Kit.text(text: string, size: number, props: Props?): TextLabel
	local settings: Props = props or {}
	local outline = settings.outline
	settings.outline = nil
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		Text = text,
		TextSize = size,
		TextColor3 = Theme.White,
		Size = UDim2.new(1, 0, 0, math.ceil(size * 1.2)),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for name, value in settings do
		label[name] = value
	end
	if outline ~= false then
		new("UIStroke", { Color = Theme.Black, Thickness = outline or math.clamp(size * 0.105, 1.4, 4), LineJoinMode = Enum.LineJoinMode.Round, Parent = label })
	end
	return label
end

-- Size of the letters at which one line is not wider than width (a letter takes about 0.57 of its height).
function Kit.fit(text: string, size: number, width: number): number
	return math.min(size, width / (math.max(utf8.len(text) or 0, 1) * 0.57))
end

function Kit.darker(color: Color3, amount: number?): Color3
	return color:Lerp(Theme.Black, amount or 0.28)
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

---------------------------------------------------------------- plates
-- Marks of studs: in this square font rows of the letter L look like the lit edges of building bricks.
local STUD = Font.new("rbxasset://fonts/families/Michroma.json")
function Kit.studs(parent: Instance, pitch: number, rows: number, columns: number, color: Color3, transparency: number)
	local line = string.rep("L ", columns)
	-- The letters of one text cannot stand as close as in a square grid: odd and even rows are two texts.
	for first = 1, math.min(rows, 2) do
		new("TextLabel", {
			Name = "Studs",
			BackgroundTransparency = 1,
			FontFace = STUD,
			Text = table.concat(table.create((rows - first) // 2 + 1, line), "\n"),
			TextSize = pitch * 1.25,
			LineHeight = 1.6,
			TextColor3 = color,
			TextTransparency = transparency,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(pitch * 0.2, (first - 1.19) * pitch),
			Size = UDim2.fromOffset(columns * pitch, (rows + 1) * pitch),
			ZIndex = 0,
			Parent = parent,
		})
	end
end

-- Rays of light behind an item; at: the centre of the item inside the card.
function Kit.rays(parent: Instance, at: UDim2?, transparency: number?)
	local shown = transparency or 0.74
	local frame = Kit.frame({
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at or UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.2, 2.2),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
		BackgroundColor3 = Theme.White,
		ZIndex = 0,
	})
	-- Twelve equal wedges around the centre.
	local ok = pcall(function()
		new("UIGradient", {
			Type = Enum.GradientType.Conical,
			TileMode = Enum.GradientTileMode.Repeat,
			Scale = 1 / 12,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, shown),
				NumberSequenceKeypoint.new(0.48, shown),
				NumberSequenceKeypoint.new(0.52, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = frame,
		})
	end)
	if ok then
		frame.Parent = parent
	end
end

export type Plate = {
	frame: any, -- the content goes here
	fill: Frame, -- the coloured surface
	paint: (color: Color3) -> (),
	mark: (on: boolean, color: Color3?) -> (), -- bright line around a chosen card
}
local OWN = { class = true, color = true, corner = true, line = true, edge = true, studs = true, pitch = true, columns = true, across = true }

-- The surface of all buttons and cards: a gradient with a light edge, a thick dark line around it and studs.
-- props: color, class, corner, line and edge (thickness), studs (rows), pitch, columns, across (gradient from left to right)
-- and all the properties of the frame itself.
function Kit.plate(props: Props): Plate
	local corner, line, edge, rows, pitch = props.corner or 4, props.line or 2, props.edge or 2.5, props.studs or 0, props.pitch or 14
	local frame = new(props.class or "Frame", { corner = corner })
	if props.class then
		frame.Text = ""
		frame.AutoButtonColor = false
	end
	local border = new("UIStroke", { Thickness = line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = frame })
	local fill = Kit.frame({
		Name = "Fill",
		Position = UDim2.fromOffset(edge, edge),
		Size = UDim2.new(1, -edge * 2, 1, -edge * 2),
		BackgroundColor3 = Theme.White,
		corner = math.max(corner - edge * 0.7, 1.5),
		ClipsDescendants = true,
		ZIndex = 0,
		Parent = frame,
	})
	local gradient = new("UIGradient", { Rotation = if props.across then 0 else 90, Parent = fill })
	if rows > 0 then
		Kit.studs(fill, pitch, rows, props.columns or 26, Theme.Black, 0.88)
	end
	local color: Color3, marked = props.color or Theme.Blue, false
	local markColor: Color3? = nil
	local function draw()
		local skin = Theme.skin(color)
		frame.BackgroundColor3 = skin.edge
		gradient.Color = ColorSequence.new(skin.top, skin.bottom)
		border.Color = if marked then markColor or Theme.White else skin.line
		border.Thickness = if marked then line + 1 else line
	end
	draw()
	for name, value in props do
		if not OWN[name] then
			frame[name] = value
		end
	end
	return {
		frame = frame,
		fill = fill,
		paint = function(value: Color3)
			if value ~= color then
				color = value
				draw()
			end
		end,
		mark = function(on: boolean, value: Color3?)
			if on ~= marked or value ~= markColor then
				marked, markColor = on, value
				draw()
			end
		end,
	}
end

-- A card with an item: large studs and rays of light. props: those of Kit.plate and "at", the centre of the rays (false: none)
function Kit.card(props: Props): Plate
	local size, pitch = props.Size, props.pitch or 21
	local settings = table.clone(props)
	settings.at = nil
	settings.edge = props.edge or 2
	settings.corner = props.corner or 4
	settings.pitch = pitch
	settings.studs = props.studs or (if size and size.Y.Scale == 0 then math.ceil(size.Y.Offset / pitch) else 8)
	settings.columns = props.columns or (if size and size.X.Scale == 0 then math.ceil(size.X.Offset / pitch) else 12)
	local plate = Kit.plate(settings)
	if props.at ~= false then
		Kit.rays(plate.fill, props.at)
	end
	return plate
end

-- A dark sunken place: bars, lists, empty slots.
function Kit.well(props: Props): Frame
	local settings = table.clone(props)
	settings.BackgroundColor3 = props.BackgroundColor3 or Theme.Well
	settings.corner = props.corner or 5
	settings.stroke = props.stroke or { Theme.Black, 2 }
	return Kit.frame(settings)
end

---------------------------------------------------------------- icons
local FOV, FLAT_FOV = 22, 8
local LOOK = CFrame.Angles(0, math.rad(-28), 0) * CFrame.Angles(math.rad(14), 0, 0)

-- A flat sticker (models Sticker...) or a model of the game with a thick outline (the plate Edge... stands behind it).
-- options: spin (slow rotation, without the outline), silhouette (locked item), enchant (id: the pet glows in its colour,
-- together with spin it also wears the aura)
type Icon = { spin: boolean?, silhouette: boolean?, enchant: string? }

-- Pictures of a list are drawn when they come near the part of it that is on the screen:
-- a list of a hundred eggs opens at once and loads only what is seen.
type Waiting = { view: ViewportFrame, list: ScrollingFrame, draw: () -> () }
local waiting: { Waiting } = {}
local function onScreen(item: Instance): boolean
	local at: Instance? = item
	while at and not at:IsA("ScreenGui") do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end
local function reveal()
	if #waiting == 0 then
		return
	end
	local seen: { [ScrollingFrame]: boolean } = {}
	for i = #waiting, 1, -1 do
		local entry = waiting[i]
		local list = entry.list
		if not entry.view:IsDescendantOf(list) then
			table.remove(waiting, i)
			continue
		end
		if seen[list] == nil then
			seen[list] = onScreen(list)
		end
		if seen[list] then
			local offset, size = entry.view.AbsolutePosition - list.AbsolutePosition, list.AbsoluteSize
			local picture = entry.view.AbsoluteSize
			if offset.Y < size.Y * 1.5 and offset.Y + picture.Y > size.Y * -0.5 and offset.X < size.X * 1.5 and offset.X + picture.X > size.X * -0.5 then
				table.remove(waiting, i)
				entry.draw()
			end
		end
	end
end

local function picture(view: ViewportFrame, name: string, settings: Icon)
	local flat = Models.info("Sticker" .. name)
	local info = flat or Models.info(name)
	if not info then
		return
	end
	view:SetAttribute("Model", if flat then "Sticker" .. name else name)
	view:SetAttribute("Look", if settings.silhouette then "silhouette" elseif settings.spin then "spin" else "")
	local enchant = settings.enchant
	view:SetAttribute("Enchant", enchant)
	local camera = new("Camera", { FieldOfView = if flat then FLAT_FOV else FOV, Parent = view }) :: Camera
	view.CurrentCamera = camera
	local center, size = info.centre, info.size
	if flat then
		Models.create("Sticker" .. name, CFrame.identity, { parent = view })
		local distance = math.max(size.X, size.Y) / 2 / math.tan(math.rad(FLAT_FOV / 2)) * 1.03 + size.Z / 2
		camera.CFrame = CFrame.lookAt(center - Vector3.new(0, 0, distance), center)
		return
	end
	if info.icon and not settings.spin then
		if not settings.silhouette then
			Models.create(name, CFrame.identity, {
				parent = view,
				ready = function(model)
					if enchant then
						Enchanted.paint(Enchanted.glowing(model), Enchanted.color(enchant, 0))
					end
				end,
			})
		end
		Models.create("Edge" .. name, CFrame.identity, { parent = view })
		camera.CFrame = CFrame.lookAt(info.icon, info.icon + LOOK:VectorToWorldSpace(Vector3.zAxis))
		return
	end
	local glowing: { PartOperation }? = nil
	Models.create(name, CFrame.identity, {
		parent = view,
		ready = function(model)
			if enchant then
				local parts = Enchanted.glowing(model)
				Enchanted.paint(parts, Enchanted.color(enchant, 0))
				if Enchanted.changes(enchant) then
					glowing = parts
				end
			end
		end,
	})
	local radius = math.max(size.Y, math.sqrt(size.X * size.X + size.Z * size.Z) * 0.92) / 2
	if enchant then
		local ground = CFrame.new(center.X, center.Y - size.Y / 2, center.Z)
		Models.create("Aura" .. enchant, ground, { parent = view, scale = Enchanted.scale(size, math.huge) })
		radius *= 1.12
	end
	local distance = radius / math.tan(math.rad(FOV / 2)) * 1.06 + size.Z / 2
	local function look(turn: number)
		-- Models look along -Z, so the camera stands on that side.
		local direction = CFrame.Angles(0, turn, 0) * LOOK
		camera.CFrame = CFrame.lookAt(center - direction:VectorToWorldSpace(Vector3.zAxis) * distance, center)
	end
	look(0)
	if settings.spin then
		local angle = 0
		local connection: RBXScriptConnection
		connection = RunService.PreRender:Connect(function(dt)
			if not view:IsDescendantOf(game) then
				connection:Disconnect()
			elseif view.Visible then
				angle += dt * 0.7
				look(angle)
				if glowing and enchant then
					Enchanted.paint(glowing, Enchanted.color(enchant, angle / 0.7))
				end
			end
		end)
	end
end

function Kit.icon(name: string, props: Props?, options: Icon?): ViewportFrame
	local settings: Icon = options or {}
	local flat = Models.info("Sticker" .. name)
	local view = new("ViewportFrame", {
		Name = "Icon_" .. name,
		BackgroundTransparency = 1,
		Ambient = if flat then Theme.White else Color3.fromRGB(160, 162, 185),
		LightColor = if flat then Color3.new() else Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(0.5, -1, 0.7),
		Size = UDim2.fromOffset(40, 40),
	})
	for key, value in props or {} do
		view[key] = value
	end
	local list = if settings.spin then nil else view:FindFirstAncestorWhichIsA("ScrollingFrame")
	if list then
		table.insert(waiting, {
			view = view,
			list = list,
			draw = function()
				picture(view, name, settings)
			end,
		})
	else
		picture(view, name, settings)
	end
	return view
end

---------------------------------------------------------------- buttons
export type Button = {
	frame: Frame,
	set: (self: Button, props: Props) -> (), -- text, icon (false: none), color, enabled
}

-- props: text, icon, color, size, textSize, iconSize, gap, align, onClick, order, position, anchor, parent, enabled, always (works when grey),
-- width (for a size in shares: a long text gets smaller letters)
function Kit.button(props: Props): Button
	local color: Color3 = props.color or Theme.Blue
	local size: UDim2 = props.size or UDim2.fromOffset(150, 44)
	local textSize = props.textSize or 17
	local enabled = props.enabled ~= false
	local holder = Kit.frame({
		Name = props.name or "Button",
		Size = size,
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		LayoutOrder = props.order or 0,
		ZIndex = props.ZIndex or 1,
	})
	local plate = Kit.plate({
		class = "TextButton",
		color = color,
		studs = math.max((if size.Y.Scale == 0 then size.Y.Offset else 44) // 15, 1),
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	local face = plate.frame
	local scale = new("UIScale", { Parent = face })
	local row = Kit.frame(
		{ Name = "Row", Position = UDim2.fromOffset(if props.align then 5 else 0, 0), Size = UDim2.fromScale(1, 1), Parent = face },
		{ Kit.list(true, props.gap or 3, props.align or "Center") }
	)
	local iconSize = props.iconSize or math.floor(textSize * 1.35)
	local label = Kit.text(props.text or "", textSize, {
		Size = UDim2.new(0, 0, 0, textSize),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Theme.FontHeavy,
		LayoutOrder = 2,
		Visible = (props.text or "") ~= "",
		ZIndex = 2,
		Parent = row,
	})
	local icon: ViewportFrame? = nil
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
	local width: number? = props.width or (if size.X.Scale == 0 then size.X.Offset else nil)
	local function fit()
		if width then
			label.TextSize = Kit.fit(label.Text, textSize, width - (if iconName then iconSize + 3 else 0) - 10)
		end
	end
	fit()
	local function paint()
		plate.paint(if enabled then color else Theme.Grey)
		label.TextColor3 = if enabled then Theme.White else Color3.fromRGB(226, 229, 240)
		if icon then
			icon.ImageColor3 = if enabled then Theme.White else Color3.fromRGB(190, 194, 208)
		end
	end
	paint()

	local function grow(value: number)
		Kit.tween(scale, 0.1, { Scale = value })
	end
	face.MouseButton1Down:Connect(function()
		grow(0.93)
	end)
	face.MouseButton1Up:Connect(function()
		grow(1)
	end)
	face.MouseEnter:Connect(function()
		grow(if enabled then 1.04 else 1)
	end)
	face.MouseLeave:Connect(function()
		grow(1)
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
		fit()
		paint()
	end
	holder.Parent = props.parent
	return self
end

-- Red circle on the corner of a button; returns a function that sets the number.
function Kit.badge(parent: Instance): (count: number) -> ()
	local badge = Kit.text("", 14, {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(21, 21),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.Red,
		FontFace = Theme.FontHeavy,
		TextXAlignment = Enum.TextXAlignment.Center,
		outline = false,
		Visible = false,
		ZIndex = 5,
		Parent = parent,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = badge })
	new("UIStroke", { Color = Theme.White, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = badge })
	local shown = 0
	return function(count: number)
		if count ~= shown then
			badge.Visible = count > 0
			badge.Text = if count == 1 then "!" elseif count > 9 then "9+" else tostring(count)
			if count > shown then
				Kit.pop(badge, 1.5)
			end
			shown = count
		end
	end
end

-- Square button with a big icon and a caption on its lower edge.
function Kit.tile(props: Props): Frame
	local size = props.size or 48
	local button = Kit.button({
		name = props.name,
		icon = props.icon,
		color = props.color,
		iconSize = math.floor(size * 0.76),
		size = UDim2.fromOffset(size, size),
		order = props.order,
		parent = props.parent,
		onClick = props.onClick,
	})
	Kit.text(props.text or "", props.textSize or 11, {
		Name = "Caption",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, 1),
		Size = UDim2.fromOffset(size + 30, 14),
		FontFace = Theme.FontHeavy,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		Parent = button.frame,
	})
	return button.frame
end

-- Switch: a dark track with a coloured knob. Returns the setter.
function Kit.toggle(props: Props): (on: boolean) -> ()
	local size: UDim2 = props.size or UDim2.fromOffset(78, 32)
	local track = new("TextButton", {
		Name = props.name or "Toggle",
		Size = size,
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		LayoutOrder = props.order or 0,
		BackgroundColor3 = Theme.Well,
		AutoButtonColor = false,
		Text = "",
		corner = 5,
		stroke = { Theme.Black, 2.5 },
		Parent = props.parent,
	})
	local knob = Kit.plate({ color = Theme.Grey, corner = 5, Name = "Knob", Size = UDim2.new(0, size.Y.Offset * 1.15, 1, 0), Parent = track })
	local state = false
	track.Activated:Connect(function()
		Sound.play("click")
		props.onClick(not state)
	end)
	return function(on: boolean)
		state = on
		knob.paint(if on then Theme.Lime else Theme.Grey)
		Kit.tween(knob.frame, 0.14, { Position = UDim2.fromScale(if on then 1 else 0, 0), AnchorPoint = Vector2.new(if on then 1 else 0, 0) })
	end
end

---------------------------------------------------------------- small parts
-- Returns the frame and a setter (share 0..1, text, color).
function Kit.bar(props: Props): (Frame, (share: number, text: string?, color: Color3?) -> ())
	local size: UDim2 = props.size or UDim2.new(1, 0, 0, 16)
	local height = size.Y.Offset
	local frame = Kit.well({
		Name = props.name or "Bar",
		Size = size,
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchor or Vector2.zero,
		LayoutOrder = props.order or 0,
		BackgroundColor3 = props.back,
		corner = math.min(height // 3, 5),
		Parent = props.parent,
	})
	local color: Color3 = props.color or Theme.Lime
	local skin = Theme.skin(color)
	local fill = Kit.frame({ Name = "Fill", Size = UDim2.fromScale(0, 1), gradient = { skin.edge, skin.bottom }, corner = math.min(height // 3, 5), Parent = frame })
	local gradient = fill:FindFirstChildOfClass("UIGradient") :: UIGradient
	local label = Kit.text("", props.textSize or 12, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2, Parent = frame })
	return frame,
		function(share: number, text: string?, newColor: Color3?)
			Kit.tween(fill, 0.2, { Size = UDim2.fromScale(math.clamp(share, 0, 1), 1) })
			label.Text = text or ""
			if newColor and newColor ~= color then
				color = newColor
				local shades = Theme.skin(newColor)
				gradient.Color = ColorSequence.new(shades.edge, shades.bottom)
			end
		end
end

-- Icon and number side by side.
function Kit.amount(icon: string, text: string, props: Props?): (Frame, TextLabel)
	local settings: Props = props or {}
	local height = settings.height or 24
	local frame = Kit.frame({
		Name = settings.name or "Amount",
		AnchorPoint = settings.anchor or Vector2.zero,
		Position = settings.position or UDim2.new(),
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = settings.order or 0,
		Parent = settings.parent,
	}, { Kit.list(true, settings.gap or 3) })
	Kit.icon(icon, { Size = UDim2.fromOffset(height, height), LayoutOrder = 1, Parent = frame })
	local label = Kit.text(text, settings.textSize or math.floor(height * 0.75), {
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Theme.FontNumber,
		TextColor3 = settings.color or Theme.White,
		LayoutOrder = 2,
		Parent = frame,
	})
	return frame, label
end

-- "— Title —" over a part of a window.
function Kit.title(text: string, size: number, props: Props?): TextLabel
	local settings: Props = props or {}
	settings.FontFace = Theme.FontHeavy
	settings.TextXAlignment = settings.TextXAlignment or Enum.TextXAlignment.Center
	settings.TextColor3 = settings.TextColor3 or Theme.Yellow
	return Kit.text(`— {text} —`, size, settings)
end

-- List that scrolls and grows with its content. grid = Vector2 cell size.
-- Size of the cells of a grid that fill a scroll of this width; a cell is not narrower than minimum.
function Kit.cell(width: number, minimum: number, gap: number, ratio: number): Vector2
	local free = width - 14 -- padding and scroll bar
	local columns = math.max(1, (free + gap) // (minimum + gap))
	local x = (free + gap) // columns - gap
	return Vector2.new(x, math.floor(x * ratio))
end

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
		ScrollBarImageColor3 = Theme.Muted,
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

-- Row of small buttons, one of them is on; returns a function that selects one.
export type Chip = { id: string, text: string, color: Color3? }
function Kit.chips(list: { Chip }, props: Props, onPick: (string) -> ()): (GuiObject, (string) -> ())
	local row = Kit.scroll({
		name = "Chips",
		horizontal = true,
		size = props.size or UDim2.new(1, 0, 0, 34),
		position = props.position,
		gap = 7,
		padding = { 3, 3 },
		parent = props.parent,
	})
	local buttons: { [string]: { any } } = {}
	local function select(id: string)
		for key, entry in buttons do
			local on = key == id
			local skin = Theme.skin(if on then entry[2] else Theme.Dark)
			entry[1].BackgroundColor3 = if on then skin.bottom else Theme.Dark
			entry[1].TextColor3 = if on then Theme.White else Theme.Muted
		end
	end
	for i, chip in list do
		local button = new("TextButton", {
			Name = chip.id,
			Size = UDim2.fromOffset(0, if Kit.compact then 28 else 34),
			AutomaticSize = Enum.AutomaticSize.X,
			AutoButtonColor = false,
			FontFace = Theme.Font,
			Text = chip.text,
			TextSize = if Kit.compact then 14 else 19,
			LayoutOrder = i,
			corner = 4,
			padding = { 10, 0 },
			stroke = { Theme.Black, 2 },
			Parent = row,
		})
		new("UIStroke", { Color = Theme.Black, Thickness = 1.3, Parent = button })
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
local probe: ScreenGui? = nil -- as large as the screen without the cutout and the rounded corners of a phone

local function gui(name: string, order: number): ScreenGui
	return new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		-- Buttons stay in the safe area, backgrounds (Kit.cover) go to the very edge of the screen.
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ClipToDeviceSafeArea = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
end

function Kit.screen(name: string, order: number): Frame
	local root = Kit.frame({ Name = "Root", Parent = gui(name, order) })
	local scale = new("UIScale", { Parent = root })
	local function fit()
		scale.Scale = Kit.scale
		root.Size = UDim2.fromScale(1 / Kit.scale, 1 / Kit.scale)
	end
	Kit.resized:connect(fit)
	fit()
	return root
end

-- Covers the whole screen, also behind the cutout of a phone.
function Kit.cover(props: Props): any
	props.AnchorPoint = Vector2.new(0.5, 0.5)
	props.Position = UDim2.fromScale(0.5, 0.5)
	props.Size = UDim2.new(1, 500, 1, 200)
	return new(if props.Text then "TextButton" else "Frame", props)
end

-- Height of the bar with the buttons of Roblox: they lie over our interface.
function Kit.topInset(): number
	return math.ceil(GuiService.TopbarInset.Max.Y / Kit.scale)
end

function Kit.layout()
	local camera = Workspace.CurrentCamera
	local size = if probe then probe.AbsoluteSize elseif camera then camera.ViewportSize else Vector2.new(1280, 720)
	if size.X < 2 or size.Y < 2 then
		return
	end
	local compact = size.Y < 500
	local wanted = if compact
		then math.min(size.Y / 430, size.X / 760)
		elseif size.Y < 900 then math.min(size.Y / 760, size.X / 1180)
		else math.min(size.Y / 860, size.X / 1180, 1.8)
	Kit.compact = compact
	Kit.scale = math.max(wanted, 0.45)
	Kit.width = size.X / Kit.scale
	Kit.height = size.Y / Kit.scale
	Kit.resized:fire()
end

function Kit.start()
	local screen = gui("Probe", 0)
	probe = screen
	Kit.layout()
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(Kit.layout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(Kit.layout)
	RunService.PreRender:Connect(reveal)
end

---------------------------------------------------------------- boxes
-- A dark box with a studded coloured header. props: name, title, color, size, position, anchor, head, parent
-- Returns the box, its header and its body.
function Kit.box(props: Props): (Frame, Frame, Frame)
	local head, skin = props.head or (if Kit.compact then 40 else 52), Theme.skin(props.color or Theme.Lime)
	local box = Kit.frame({
		Name = props.name or "Box",
		Size = props.size,
		Position = props.position or UDim2.fromScale(0.5, 0.5),
		AnchorPoint = props.anchor or Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Panel,
		corner = 5,
		stroke = { Theme.Black, 3 },
		Active = true,
		Parent = props.parent,
	})
	local back = Kit.frame({ Name = "Back", Position = UDim2.fromOffset(0, head), Size = UDim2.new(1, 0, 1, -head), ClipsDescendants = true, ZIndex = 0, Parent = box })
	Kit.studs(back, 13, math.ceil((props.size.Y.Offset - head) / 13), math.ceil(props.size.X.Offset / 13), Theme.White, 0.955)
	local header = Kit.frame({ Name = "Header", Size = UDim2.new(1, 0, 0, head), BackgroundColor3 = Kit.darker(skin.bottom, 0.4), corner = 5, Parent = box })
	local face = Kit.frame({
		Name = "Fill",
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		gradient = { skin.top, skin.bottom, 0 },
		corner = 4,
		ClipsDescendants = true,
		ZIndex = 0,
		Parent = header,
	})
	Kit.studs(face, 14, 4, math.ceil(props.size.X.Offset / 14), Theme.Black, 0.88)
	-- Slanting gloss, as on a sheet of plastic.
	local gloss = Kit.frame({ Name = "Gloss", Position = UDim2.fromScale(0.36, 0), Size = UDim2.fromScale(0.4, 1), BackgroundColor3 = Theme.White, ZIndex = 1, Parent = face })
	new("UIGradient", {
		Rotation = 24,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 1),
			NumberSequenceKeypoint.new(0.205, 0.72),
			NumberSequenceKeypoint.new(0.62, 0.72),
			NumberSequenceKeypoint.new(0.625, 1),
			NumberSequenceKeypoint.new(0.7, 1),
			NumberSequenceKeypoint.new(0.705, 0.78),
			NumberSequenceKeypoint.new(0.8, 0.78),
			NumberSequenceKeypoint.new(0.805, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = gloss,
	})
	Kit.frame({ Name = "Line", Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Theme.Black, ZIndex = 2, Parent = header })
	Kit.text(props.title or "", head * 0.66, {
		Name = "Title",
		Position = UDim2.fromOffset(12, -1),
		Size = UDim2.new(1, -24, 1, 0),
		FontFace = Theme.FontHeavy,
		TextXAlignment = props.align or Enum.TextXAlignment.Left,
		ZIndex = 3,
		Parent = header,
	})
	local pad = if Kit.compact then 9 else 14
	local body = Kit.frame({ Name = "Body", Position = UDim2.fromOffset(pad, head + pad), Size = UDim2.new(1, -pad * 2, 1, -head - pad * 2), Parent = box })
	return box, header, body
end

---------------------------------------------------------------- windows
-- title: under the icon of the tab; head: in the header of the window while the tab is open
export type Tab = { id: string, title: string, icon: string, head: string?, build: (parent: Frame) -> () -> () }
type Window = {
	name: string,
	title: string,
	color: Color3,
	tabs: { Tab },
	width: number,
	height: number,
	frame: Frame?,
	tab: string?,
	pages: { [string]: { frame: Frame, update: () -> () } },
	select: ((string) -> ())?,
	money: (() -> ())?,
}
local windows: { [string]: Window } = {}
local opened: string? = nil
local layer: Frame? = nil
local shade: TextButton? = nil
local blur: BlurEffect? = nil

function Kit.window(name: string, title: string, color: Color3, tabs: { Tab }, width: number?, height: number?)
	windows[name] =
		{ name = name, title = title, color = color, tabs = tabs, width = width or 960, height = height or 600, frame = nil, tab = nil, pages = {}, select = nil, money = nil }
end

function Kit.openWindow(): string?
	return opened
end

-- Updates the visible page of the open window.
function Kit.refresh()
	local window = opened and windows[opened]
	local page = window and window.tab and window.pages[window.tab]
	if window and page then
		page.update()
		if window.money then
			window.money()
		end
	end
end

local function create(window: Window, parent: Frame)
	local compact = Kit.compact
	local head = if compact then 40 else 52
	-- The tabs stand outside, at the right edge of the window.
	local side = if #window.tabs < 2 then 0 elseif compact then 76 else 104
	local top, below = Kit.topInset() + (if compact then 3 else 12), if compact then 7 else 24
	local height = math.min(Kit.height - top - below, window.height)
	local width = math.min(Kit.width - side - 14, window.width)
	local frame, header, body = Kit.box({
		name = window.name,
		title = Locale.t(window.title),
		color = window.color,
		head = head,
		size = UDim2.fromOffset(width, height),
		position = UDim2.new(0.5, -side / 2, 0, top + (Kit.height - top - below) / 2),
		parent = parent,
	})
	Kit.inside = Vector2.new(width - body.Position.X.Offset * 2, height - body.Position.Y.Offset - body.Position.X.Offset)
	Kit.button({
		name = "Close",
		text = "X",
		color = Theme.Red,
		textSize = head * 0.56,
		anchor = Vector2.new(1, 0),
		position = UDim2.new(1, -5, 0, 5),
		size = UDim2.fromOffset(head - 10, head - 11),
		ZIndex = 4,
		parent = header,
		onClick = function()
			Kit.close()
		end,
	})
	window.money = if Kit.balance then Kit.balance(header) else nil

	local tabs: { [string]: { icon: ViewportFrame, label: TextLabel, scale: UIScale } } = {}
	if side > 0 then
		local size = if compact then 46 else 64
		local column = Kit.frame(
			{ Name = "Tabs", Position = UDim2.new(1, 6, 0, head), Size = UDim2.new(0, side - 6, 1, -head), Parent = frame },
			{ Kit.list(false, if compact then 9 else 14) }
		)
		for i, tab in window.tabs do
			local button = new("TextButton", {
				Name = tab.id,
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = "",
				Size = UDim2.new(1, 0, 0, size + (if compact then 8 else 12)),
				LayoutOrder = i,
				Parent = column,
			})
			local icon = Kit.icon(tab.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(size, size), Parent = button })
			local text = Locale.t(tab.title)
			local label = Kit.text(text, Kit.fit(text, if compact then 14 else 19, side - 8), {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.new(1, 16, 0, if compact then 17 else 23),
				FontFace = Theme.FontHeavy,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 2,
				Parent = button,
			})
			tabs[tab.id] = { icon = icon, label = label, scale = new("UIScale", { Parent = button }) }
			button.Activated:Connect(function()
				Sound.play("tab")
				if window.select then
					window.select(tab.id)
				end
			end)
		end
	end
	window.frame = frame
	local title = header:FindFirstChild("Title") :: TextLabel
	window.select = function(id: string)
		window.tab = id
		for _, tab in window.tabs do
			if tab.id == id then
				title.Text = Locale.t(tab.head or window.title)
			end
		end
		for key, tab in tabs do
			local on = key == id
			tab.label.TextColor3 = if on then Theme.Yellow else Theme.White
			tab.icon.ImageColor3 = if on then Theme.White else Color3.fromRGB(178, 182, 200)
			Kit.tween(tab.scale, 0.15, { Scale = if on then 1.08 else 0.94 })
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
		Kit.refresh()
	end
end

-- The world behind an open window is out of focus.
function Kit.blur(on: boolean)
	if on and not blur and not Settings.low() then
		blur = new("BlurEffect", { Size = 0, Parent = Lighting })
	end
	if blur then
		Kit.tween(blur, 0.2, { Size = if on then 14 else 0 })
	end
end

local function focus(on: boolean)
	if shade then
		shade.Visible = on
	end
	Kit.blur(on)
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
	focus(false)
	Kit.windowChanged:fire(nil)
end

function Kit.open(name: string, tab: string?)
	local window = windows[name]
	if not window then
		warn("[UI] no window " .. name)
		return
	end
	local parent = layer
	if not parent then
		parent = Kit.screen("Windows", 20)
		layer = parent
		local cover = Kit.cover({ Name = "Shade", BackgroundColor3 = Theme.Black, BackgroundTransparency = 0.6, AutoButtonColor = false, Text = "", Parent = parent })
		cover.Activated:Connect(Kit.close)
		shade = cover
	end
	local previous = opened and windows[opened]
	if previous and previous ~= window and previous.frame then
		previous.frame.Visible = false
	end
	opened = name
	if not window.frame then
		create(window, parent :: Frame)
	end
	local frame = window.frame :: Frame
	frame.Visible = true
	focus(true)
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
		window.frame, window.pages, window.select, window.money = nil, {}, nil, nil
	end
	if current then
		opened = nil
		Kit.open(current, currentTab)
	end
end

return Kit
