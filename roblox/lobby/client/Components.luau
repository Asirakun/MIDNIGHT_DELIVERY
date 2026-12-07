local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local TextService = game:GetService("TextService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local T = require(Shared.Theme)
local icons = require(Shared.Icons)
local Assets = require(Shared.UIAssetRegistry)
local Analog = require(Shared.AnalogAssets)
local UI = { motion = true }
local spacing = require(script.Parent.LayoutSystem).Space

function UI.Create(class, parent, name, properties)
	local obj = Instance.new(class)
	obj.Name = name
	for key, value in properties or {} do obj[key] = value end
	obj.Parent = parent
	return obj
end

function UI.Stroke(parent, color, thickness)
	return UI.Create("UIStroke", parent, "Edge", { Color = color or T.line, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function UI.BindImage(image, key)
	local asset = Analog[key] or Assets[key]
	if not asset or not asset.robloxId then return false end
	local uri = "rbxassetid://" .. asset.robloxId
	image.Image = uri
	if asset.thumbnailFallback then
		local function useApprovedThumbnail(status)
			if (status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut) and image.Image == uri then
				image.Image = "rbxthumb://type=Asset&id=" .. asset.robloxId .. "&w=420&h=420"
			end
		end
		local watch = ContentProvider:GetAssetFetchStatusChangedSignal(uri):Connect(useApprovedThumbnail)
		image.Destroying:Once(function() watch:Disconnect() end)
		useApprovedThumbnail(ContentProvider:GetAssetFetchStatus(uri))
	end
	if asset.atlas then
		image.ImageRectOffset = asset.offset
		image.ImageRectSize = asset.rect
	elseif asset.slice then
		image.ScaleType = Enum.ScaleType.Slice
		image.SliceCenter = asset.slice
		image.SliceScale = .67
	end
	return true
end

function UI.Image(parent, key, name, properties)
	local asset = Analog[key] or Assets[key]
	if not asset or not asset.robloxId then return nil end
	local image = UI.Create("ImageLabel", parent, name or key, properties)
	UI.BindImage(image, key)
	return image
end

function UI.Skin(parent, key)
	return UI.Image(parent, key, "Skin", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = parent.ZIndex,
	})
end

function UI.Panel(parent)
	local skin = UI.Skin(parent, "AnalogBezel")
	if skin then return skin end
	UI.Stroke(parent, T.line, 2)
	return nil
end

function UI.Label(parent, name, text, size, color, font, height)
	return UI.Create("TextLabel", parent, name, {
		Size = UDim2.new(1, 0, 0, height or size * 1.6), BackgroundTransparency = 1, BorderSizePixel = 0,
		Text = text, TextSize = size, Font = font or T.body, TextColor3 = color or T.text,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	})
end

function UI.List(parent, gap, horizontal)
	return UI.Create("UIListLayout", parent, "Layout", {
		Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})
end

function UI.Stack(parent, name, width, gap, color)
	local frame = UI.Create("Frame", parent, name, {
		Size = width or UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = if color then 0 else 1, BackgroundColor3 = color or T.background, BorderSizePixel = 0,
	})
	UI.List(frame, gap or 8).VerticalAlignment = Enum.VerticalAlignment.Top
	local order = 0
	frame.ChildAdded:Connect(function(child)
		if child:IsA("GuiObject") then order += 1; child.LayoutOrder = order end
	end)
	return frame
end

function UI.Split(parent, name, fraction, stacked)
	local row = UI.Create("Frame", parent, name, {
		Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	})
	UI.List(row, spacing.md, not stacked).VerticalAlignment = Enum.VerticalAlignment.Top
	local left = UI.Stack(row, "PrimaryColumn", if stacked then nil else UDim2.new(fraction, -8, 0, 0))
	local right = UI.Stack(row, "SecondaryColumn", if stacked then nil else UDim2.new(1 - fraction, -8, 0, 0))
	left.LayoutOrder, right.LayoutOrder = 1, 2
	return left, right, row
end

function UI.Pad(parent, horizontal, vertical)
	return UI.Create("UIPadding", parent, "EdgeInsets", {
		PaddingLeft = UDim.new(0, horizontal), PaddingRight = UDim.new(0, horizontal),
		PaddingTop = UDim.new(0, vertical), PaddingBottom = UDim.new(0, vertical),
	})
end

function UI.Divider(parent, color)
	return UI.Create("Frame", parent, "Rule", {
		Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = color or T.line, BorderSizePixel = 0,
	})
end

local extraIcons = {
	Close = {{ 5, 5, 19, 19 }, { 19, 5, 5, 19 }},
	Clock = {{ 8, 3, 16, 3, 21, 8, 21, 16, 16, 21, 8, 21, 3, 16, 3, 8, 8, 3 }, { 12, 7, 12, 13, 15, 15 }},
	CrewSignal = {{ 2, 12, 5, 12, 7, 7, 10, 17, 13, 5, 16, 12, 22, 12 }},
	RankRecruit = {{ 4, 6, 12, 3, 20, 6, 20, 14, 12, 21, 4, 14, 4, 6 }, { 8, 11, 12, 14, 16, 11 }},
	BadgeFirstShift = {{ 8, 3, 16, 3, 21, 8, 21, 16, 16, 21, 8, 21, 3, 16, 3, 8, 8, 3 }, { 7, 12, 10, 15, 16, 9 }},
}

function UI.Icon(parent, name, color, position, size)
	local s = size or 24
	local asset = UI.Image(parent, name, "Icon", {
		BackgroundTransparency = 1, Size = UDim2.fromOffset(s, s), Position = position or UDim2.fromOffset(0, 0),
		ImageColor3 = color or T.text,
	})
	if asset then return asset end
	local box = UI.Create("Frame", parent, "Icon", {
		BackgroundTransparency = 1, Size = UDim2.fromOffset(s, s), Position = position or UDim2.fromOffset(0, 0),
	})
	local paths = icons[name] or extraIcons[name]
	if not paths and string.sub(name, 1, 4) == "Rank" then paths = extraIcons.RankRecruit end
	for _, path in paths or {} do
		for i = 1, #path - 2, 2 do
			local x, y, dx, dy = path[i], path[i+1], path[i+2] - path[i], path[i+3] - path[i+1]
			UI.Create("Frame", box, "Stroke", {
				BackgroundColor3 = color or T.text, BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, .5),
				Position = UDim2.fromScale((x + dx / 2) / 24, (y + dy / 2) / 24),
				Size = UDim2.new(math.sqrt(dx*dx+dy*dy) / 24, 1, 0, math.max(1, (size or 24) / 15)),
				Rotation = math.deg(math.atan2(dy, dx)),
			})
		end
	end
	return box
end

function UI.Button(parent, name, text, callback, kind, icon, height)
	local primary, selected = kind == "Primary", kind == "Selected"
	local disabled = callback == nil or kind == "Loading"
	local severe = kind == "Danger" or kind == "Error"
	local quiet = kind == "Quiet"
	local physical = primary or severe or kind == "Hardware"
	local color = if primary then T.amber elseif selected then T.line elseif severe then T.danger else T.inset
	local foreground = if primary then T.ink elseif selected then T.amber elseif disabled then T.muted else T.text
	local params = {
		Size = UDim2.new(1, 0, 0, height or 42), BorderSizePixel = 0, AutoButtonColor = false,
		BackgroundColor3 = color, Selectable = not disabled, Active = not disabled,
		BackgroundTransparency = if quiet then 1 else 0,
	}
	local iconOnly = icon ~= nil and (not text or #text == 0)
	if iconOnly then
		params.ScaleType = Enum.ScaleType.Fit
	else
		params.Text = text or ""
		params.Font, params.TextSize, params.TextColor3 = T.heading, 14, foreground
		params.TextWrapped, params.TextTruncate = true, Enum.TextTruncate.None
	end
	local button = UI.Create(if iconOnly then "ImageButton" else "TextButton", parent, name, params)
	button:SetAttribute("VisualState", if disabled then (if kind == "Loading" then "Loading" else "Disabled")
		elseif selected then "Selected" else "Default")
	local faceKey = if primary then "AnalogKeyPrimary" elseif severe then "AnalogKeyError" else "AnalogKey"
	local face = if physical then UI.Skin(button, faceKey) else nil
	local edge = UI.Stroke(button, T.cyan, 2)
	edge.Enabled = false
	if face then
		face.SliceScale = .75
		button.BackgroundTransparency = 1
		if disabled then face.ImageTransparency = .64 end
	end
	if not iconOnly and (face or icon) then
		button.TextTransparency = 1
		local offset = if icon then 37 else 8
		local caption = UI.Label(button, "Caption", button.Text, 14, foreground, T.heading)
		caption.Position = UDim2.fromOffset(offset, 0)
		caption.Size, caption.TextXAlignment = UDim2.new(1, -offset - 8, 1, 0),
			if icon then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		caption.ZIndex = button.ZIndex + 1
		button:GetPropertyChangedSignal("Text"):Connect(function() caption.Text = button.Text end)
	end
	if selected then
		UI.Create("Frame", button, "Seal", {
			Position = UDim2.new(0, 4, 1, -2), Size = UDim2.new(1, -8, 0, 2), BackgroundColor3 = T.amber,
			BorderSizePixel = 0,
		})
	end
	if icon then
		local graphic = UI.Icon(button, icon, foreground, if text and #text > 0 then UDim2.new(0, 11, .5, -10) else UDim2.new(.5, -10, .5, -10), 20)
		graphic.ZIndex = button.ZIndex + 1
	end
	local animation
	local function change(tint, state)
		if animation then animation:Cancel() end
		if face then
			UI.BindImage(face, if state == "Pressed" then "AnalogKeyPressed" else faceKey)
			face.SliceScale = .75
			face.ImageColor3 = if state == "Hover" then Color3.fromRGB(255, 248, 226) else Color3.new(1, 1, 1)
		elseif not quiet and UI.motion then
			animation = TweenService:Create(button, TweenInfo.new(T.tween), { BackgroundColor3 = tint })
			animation:Play()
		else
			button.BackgroundColor3 = tint
		end
	end
	if not disabled then
		button.Activated:Connect(callback)
		button.MouseEnter:Connect(function() button:SetAttribute("VisualState", "Hover"); change(color:Lerp(T.text, .13), "Hover") end)
		button.MouseLeave:Connect(function() button:SetAttribute("VisualState", if selected then "Selected" else "Default"); change(color) end)
		button.MouseButton1Down:Connect(function() button:SetAttribute("VisualState", "Pressed"); change(color:Lerp(T.ink, .24), "Pressed") end)
		button.MouseButton1Up:Connect(function() button:SetAttribute("VisualState", if selected then "Selected" else "Default"); change(color) end)
		button.SelectionGained:Connect(function() edge.Enabled = true end)
		button.SelectionLost:Connect(function() edge.Enabled = false end)
	elseif not face then
		button.BackgroundTransparency = .45
	end
	return button
end

function UI.Slider(parent, id, label, value, changed, stacked)
	local row = UI.Create("Frame", parent, id, {
		Size = UDim2.new(1, 0, 0, if stacked then 65 else 52), BackgroundTransparency = 1,
	})
	local heading = UI.Label(row, "Label", label, 14, T.text, T.heading, if stacked then 22 else 52)
	heading.Size = UDim2.new(if stacked then 1 else .39, -8, 0, if stacked then 22 else 52)
	local controls = UI.Create("Frame", row, "Adjustment", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 })
	controls.Position = if stacked then UDim2.fromOffset(0, 22) else UDim2.new(.4, 0, 0, 6)
	controls.Size = UDim2.new(if stacked then 1 else .6, 0, 0, 40)
	local amount = UI.Label(controls, "Amount", "", 12, T.muted, T.mono, 40)
	amount.Position, amount.Size = UDim2.new(1, -97, 0, 0), UDim2.fromOffset(50, 40)
	amount.TextXAlignment = Enum.TextXAlignment.Center
	local slider = UI.Create("Frame", controls, "TrackInput", {
		Size = UDim2.new(1, -152, 1, 0), Position = UDim2.fromOffset(50, 0), Active = true, BackgroundTransparency = 1,
	})
	local track = UI.Progress(slider, value)
	track.Position, track.Size = UDim2.new(0, 0, .5, -2), UDim2.new(1, 0, 0, 4)
	local thumb = UI.Create("Frame", slider, "Thumb", {
		Size = UDim2.fromOffset(8, 16), AnchorPoint = Vector2.new(.5, .5), BorderSizePixel = 0, BackgroundColor3 = T.amber,
	})
	local function set(nextValue)
		value = math.clamp(math.round(nextValue * 100) / 100, 0, 1)
		amount.Text = math.round(value * 100) .. "%"
		track.Fill.Size = UDim2.fromScale(value, 1)
		thumb.Position = UDim2.fromScale(value, .5)
	end
	set(value)
	local less = UI.Button(controls, "Less", "−", function() set(value - .05); changed(value) end)
	local more = UI.Button(controls, "More", "+", function() set(value + .05); changed(value) end)
	less.Size = UDim2.fromOffset(44, 40)
	more.Size, more.Position = UDim2.fromOffset(44, 40), UDim2.new(1, -44, 0, 0)
	local moving, ending
	local function disconnect()
		if moving then moving:Disconnect(); moving = nil end
		if ending then ending:Disconnect(); ending = nil end
	end
	slider.InputBegan:Connect(function(input)
		local touch = input.UserInputType == Enum.UserInputType.Touch
		if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		disconnect()
		local function trackAt(position)
			set((position.X - slider.AbsolutePosition.X) / math.max(1, slider.AbsoluteSize.X))
		end
		trackAt(input.Position)
		moving = UserInputService.InputChanged:Connect(function(update)
			if (touch and update == input) or (not touch and update.UserInputType == Enum.UserInputType.MouseMovement) then trackAt(update.Position) end
		end)
		ending = UserInputService.InputEnded:Connect(function(update)
			if (touch and update == input) or (not touch and update.UserInputType == Enum.UserInputType.MouseButton1) then
				disconnect()
				changed(value)
			end
		end)
	end)
	row.Destroying:Connect(disconnect)
	return row
end

function UI.Scroll(parent, name, gap)
	local list = UI.Create("ScrollingFrame", parent, name, {
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = T.muted,
		ClipsDescendants = true, ScrollingDirection = Enum.ScrollingDirection.Y, Selectable = false,
	})
	UI.Create("UIPadding", list, "Insets", { PaddingRight = UDim.new(0, 8), PaddingLeft = UDim.new(0, 2),
		PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 4) })
	local layout = UI.List(list, gap or 8)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	return list
end

function UI.Progress(parent, fraction)
	local track = UI.Create("Frame", parent, "Progress", { Size = UDim2.new(1, 0, 0, 3),
		BorderSizePixel = 0, BackgroundColor3 = T.line })
	UI.Skin(track, "ProgressTrack")
	UI.Create("Frame", track, "Fill", { Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1),
		BorderSizePixel = 0, BackgroundColor3 = T.amber })
	return track
end

function UI.Status(parent, name, text, state, height)
	local tones = { Success = T.success, Error = T.danger, Loading = T.cyan, Warning = T.amber }
	local tone = tones[state] or T.muted
	local row = UI.Create("Frame", parent, name, { Size = UDim2.new(1, 0, 0, height or 29),
		BackgroundColor3 = T.background, BorderSizePixel = 0 })
	row:SetAttribute("VisualState", state)
	UI.Create("Frame", row, "Signal", {
		Position = UDim2.new(0, 9, .5, -2), Size = UDim2.fromOffset(5, 5), BorderSizePixel = 0, BackgroundColor3 = tone,
	})
	local label = UI.Label(row, "StatusCopy", text, 12, if state == "Error" then tone:Lerp(T.text, .57) else tone, T.mono, height or 29)
	label.Position, label.Size = UDim2.fromOffset(22, 0), UDim2.new(1, -26, 1, 0)
	return row
end

function UI.Row(parent, name, text, size, color)
	local background = UI.Create("Frame", parent, name, {
		Size = UDim2.new(1, 0, 0, size or 39), BorderSizePixel = 0, BackgroundColor3 = T.inset,
	})
	UI.Label(background, "Copy", "  " .. text, 14, color, T.body, size or 39)
	return background
end

function UI.Avatar(parent, id, size)
	return UI.Create("ImageLabel", parent, "Avatar", {
		Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(6, 5),
		BackgroundColor3 = T.background, BorderSizePixel = 0,
		Image = if id and id > 0 then "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150" else "",
	})
end

function UI.Options(parent, id, entries, selected, changed, height, maxColumns)
	local columns, rowHeight, gap = maxColumns or #entries, height or 42, 4
	local rows = math.ceil(#entries / columns)
	local grid = UI.Create("Frame", parent, id, {
		Size = UDim2.new(1, 0, 0, rows * rowHeight + (rows - 1) * gap), BackgroundTransparency = 1,
	})
	UI.Create("UIGridLayout", grid, "Choices", {
		CellPadding = UDim2.fromOffset(gap, gap), CellSize = UDim2.new(1 / columns, -gap, 0, rowHeight),
		SortOrder = Enum.SortOrder.LayoutOrder, FillDirectionMaxCells = columns,
	})
	for index, entry in entries do
		local button = UI.Button(grid, "Option" .. index, entry[2], if entry[3] == false then nil else function() changed(entry[1]) end,
			if entry[1] == selected then "Selected" else nil)
		button.LayoutOrder = index
	end
	return grid
end

function UI.Tabs(parent, id, entries, selected, changed, height)
	local rowHeight = height or 44
	local strip = UI.Create("ScrollingFrame", parent, id, {
		Size = UDim2.new(1, 0, 0, rowHeight + 3), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 2, ScrollBarImageColor3 = T.muted, Selectable = false,
	})
	UI.List(strip, spacing.xs, true).VerticalAlignment = Enum.VerticalAlignment.Top
	local offset = 0
	for index, entry in entries do
		local w = math.clamp(math.ceil(TextService:GetTextSize(entry[2], 14, T.heading, Vector2.new(1000, 42)).X) + spacing.lg, 64, 180)
		local active = entry[1] == selected
		local button = UI.Button(strip, "Option" .. index, entry[2], function() changed(entry[1]) end, if active then "Selected" else nil)
		button.Size, button.LayoutOrder = UDim2.fromOffset(w, rowHeight), index
		if active then
			local start = offset
			task.defer(function()
				if strip.Parent and start + w > strip.AbsoluteSize.X then strip.CanvasPosition = Vector2.new(start, 0) end
			end)
		end
		offset += w + spacing.xs
	end
	return strip
end

function UI.Cover(parent, height, asset)
	local art = UI.Image(parent, asset or "CoverTheLoop", "TheLoopCover", {
		Size = UDim2.new(1, 0, 0, height or 94), BackgroundColor3 = T.inset, BorderSizePixel = 0,
		ScaleType = Enum.ScaleType.Crop,
	})
	if art then return art end
	local frame = UI.Create("ViewportFrame", parent, "TheLoopCover", {
		Size = UDim2.new(1, 0, 0, height or 94), BackgroundColor3 = Color3.fromHex("232E39"), BorderSizePixel = 0,
		Ambient = Color3.fromHex("8799AA"), LightColor = T.amber, LightDirection = Vector3.new(-3, -4, -1),
	})
	local scene = UI.Create("WorldModel", frame, "CoverSet")
	local function piece(name, pos, size, color)
		return UI.Create("Part", scene, name, { Position = pos, Size = size, Color = Color3.fromHex(color), Anchored = true })
	end
	piece("Road", Vector3.new(0, 0, 0), Vector3.new(5.7, .25, 24), "292E30")
	piece("Ground", Vector3.new(0, -.36, 0), Vector3.new(75, .38, 30), "243630")
	for i = -4, 4 do
		piece("RoadMark", Vector3.new(0, .138, i * 2.1), Vector3.new(.09, .02, .51), "B49B5C")
	end
	for i = 1, 6 do
		for _, side in { -1, 1 } do
			local z = -12 + i * 3.45
			local x = side * (4 + i % 3)
			piece("Trunk", Vector3.new(x, .65, z), Vector3.new(.21, 1.3, .21), "403B2A")
			for level = 1, 4 do
				local width = 2.6 - level * .44
				piece("Pine", Vector3.new(x, level * .59 + .45, z), Vector3.new(width, .61, width), "304C42")
			end
		end
	end
	piece("DeliveryVan", Vector3.new(-1.35, .87, 1), Vector3.new(1.5, 1.65, 2.8), "D6C9AD")
	piece("Cabin", Vector3.new(-1.35, .77, -.41), Vector3.new(1.44, 1.4, .7), "B8AC8D")
	piece("FrontGlass", Vector3.new(-1.35, 1.10, -.77), Vector3.new(1.24, .49, .045), "243C48")
	for _, side in { -1, 1 } do
		piece("Lamp", Vector3.new(-1.35 + .47 * side, .47, -.78), Vector3.new(.24, .16, .06), "F8BB68")
	end
	local camera = UI.Create("Camera", frame, "Camera", { CFrame = CFrame.lookAt(Vector3.new(7.5, 4.1, -8.8), Vector3.new(0,.55,1.2)), FieldOfView = 36 })
	frame.CurrentCamera = camera
	return frame
end

return UI
