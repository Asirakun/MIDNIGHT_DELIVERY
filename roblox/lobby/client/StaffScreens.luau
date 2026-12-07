local Shared = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local Definitions = require(Shared.StaffConfig)
local T = require(Shared.Theme)
local UI = require(script.Parent.Components)
local Screens = require(script.Parent.Personnel)

local podiumTones = { T.amber, Color3.fromHex("ABB4AA"), Color3.fromHex("B78365") }

local function podium(parent, ctx, rows)
	local strip = UI.Create("Frame", parent, "TopCouriers", {
		Size = UDim2.new(1, 0, 0, 104), BorderSizePixel = 0, BackgroundTransparency = 1,
	})
	UI.List(strip, 8, true).VerticalAlignment = Enum.VerticalAlignment.Bottom
	for rank = 1, math.min(3, #rows) do
		local row, tint = rows[rank], podiumTones[rank]
		local plinth = UI.Create("Frame", strip, "Podium" .. rank, {
			Size = UDim2.new(1 / 3, -6, 0, if rank == 1 then 104 else 92), LayoutOrder = rank,
			BackgroundColor3 = T.inset, BorderSizePixel = 0,
		})
		local face = UI.Avatar(plinth, row.id, if ctx.narrow then 30 else 38)
		face.Position = UDim2.fromOffset(6, 6)
		local place = UI.Label(plinth, "Place", string.format("%02d", rank), 23, tint, T.display, 32)
		place.Position, place.Size = UDim2.new(1, -35, 0, 6), UDim2.fromOffset(29, 32)
		place.TextXAlignment = Enum.TextXAlignment.Right
		local who = UI.Label(plinth, "CourierName", row.name, 13, T.text, T.heading, 23)
		who.Position, who.Size = UDim2.new(0, 6, 1, -44), UDim2.new(1, -12, 0, 22)
		who.TextWrapped, who.TextTruncate = false, Enum.TextTruncate.AtEnd
		local score = UI.Label(plinth, "Score", tostring(row.score), 14, tint, T.mono, 22)
		score.Position, score.Size = UDim2.new(0, 6, 1, -22), UDim2.new(1, -12, 0, 19)
		local rail = UI.Divider(plinth, tint)
		rail.Position = UDim2.new(0, 0, 1, -1)
	end
end

function Screens.Leaderboard(ctx, parent)
	local active = ctx.category
	local entries = {}
	for _, category in Definitions.Categories do table.insert(entries, { category.id, ctx.tr(category.name) }) end
	local toolbar = UI.Create("Frame", parent, "RecordToolbar", {
		Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1,
	})
	local tabs = UI.Tabs(toolbar, "RankingTabs", entries, active, function(value) ctx.category = value; ctx.redraw() end)
	tabs.Size = UDim2.new(1, -52, 0, 47)
	local refresh = UI.Button(toolbar, "RefreshRecords", "", function() ctx.send("Records") end, nil, "Retry", 44)
	refresh.Position, refresh.Size = UDim2.new(1, -44, 0, 0), UDim2.fromOffset(44, 44)
	local board = ctx.records and ctx.records[active]
	if not board then UI.Status(parent, "Loading", ctx.tr("Loading"), "Loading", 44); return end
	if #board.rows > 0 then podium(parent, ctx, board.rows) end
	if board.status ~= "Available" then
		UI.Status(parent, "Status", ctx.tr(board.status), "Warning", 36)
	elseif #board.rows == 0 then
		local empty = UI.Create("Frame", parent, "EmptyRecords", {
			Size = UDim2.new(1, 0, 0, 100), BackgroundColor3 = T.panel, BorderSizePixel = 0,
		})
		UI.Create("UISizeConstraint", empty, "MaxWidth", { MaxSize = Vector2.new(510, 100) })
		UI.Icon(empty, "Trophy", T.amber, UDim2.fromOffset(16, 24), 36)
		local title = UI.Label(empty, "EmptyTitle", ctx.tr("No records"), 18, T.text, T.heading, 28)
		title.Position, title.Size = UDim2.fromOffset(65, 14), UDim2.new(1, -77, 0, 28)
		local help = UI.Label(empty, "EmptyContext", ctx.tr("The first completed shifts will establish the rankings."), 13, T.muted, T.body, 44)
		help.Position, help.Size = UDim2.fromOffset(65, 43), UDim2.new(1, -77, 0, 44)
	end
	if board.at then
		local synced = DateTime.fromUnixTimestamp(board.at):FormatLocalTime("HH:mm", ctx.lang == "id" and "id-id" or "en-us")
		UI.Label(parent, "LastSync", ctx.tr("Last sync") .. "   " .. synced, 12, T.muted, T.mono, 22)
	end
	if #board.rows > 0 then
		UI.Label(parent, "RankingColumns", ctx.tr("Employee rankings"):upper(), 12, T.muted, T.heading, 25)
		UI.Divider(parent)
	end
	local found
	for _, row in board.rows do
		local line = UI.Create("Frame", parent, "Rank" .. row.rank, { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 })
		local rank = UI.Label(line, "RankNumber", string.format("%02d", row.rank), 14, podiumTones[row.rank] or T.muted, T.mono, 34)
		rank.Size = UDim2.fromOffset(33, 34)
		local name = UI.Label(line, "RankName", row.name, 14, T.text, T.body, 34)
		name.Position, name.Size = UDim2.fromOffset(37, 0), UDim2.new(1, -111, 1, 0)
		name.TextWrapped, name.TextTruncate = false, Enum.TextTruncate.AtEnd
		local value = UI.Label(line, "RankScore", tostring(row.score), 15, T.text, T.mono, 34)
		value.Position, value.Size, value.TextXAlignment = UDim2.new(1, -69, 0, 0), UDim2.fromOffset(65, 34), Enum.TextXAlignment.Right
		UI.Divider(line).Position = UDim2.new(0, 0, 1, -1)
		if row.id == ctx.userId then found = row end
	end
	local p = ctx.data.profile
	if p then
		for _, category in Definitions.Categories do
			if category.id == active then
				local position = if found then "#" .. found.rank elseif board.status == "Available" then ctx.tr("Outside Top 50") else ctx.tr("Unavailable")
				local summary = UI.Status(parent, "YourRecord", ctx.tr("Your record") .. "   " .. p[category.field] .. "   /   " .. position,
					"Default", 40)
				UI.Create("UISizeConstraint", summary, "MaxWidth", { MaxSize = Vector2.new(510, 40) })
			end
		end
	end
end

local groups = { "General", "Audio", "Graphics", "Controls", "Language", "Accessibility" }

function Screens.Settings(ctx, parent)
	local p = Screens.RequireProfile(ctx, parent)
	if not p then return end
	local settings = p.Settings
	local selected = ctx.settingsTab or "General"
	local tabs = {}
	for _, name in groups do table.insert(tabs, { name, ctx.tr(name) }) end
	UI.Tabs(parent, "SettingsTabs", tabs, selected, function(value) ctx.settingsTab = value; ctx.redraw() end)
	UI.Divider(parent)
	local rows = UI.Stack(parent, "SettingRows", nil, 4)
	UI.Create("UISizeConstraint", rows, "ReadingWidth", { MaxSize = Vector2.new(720, 1600) })
	local function slider(target, key, label)
		UI.Slider(target, key, ctx.tr(label), settings[key], function(value) ctx.send("Settings", key, value) end, ctx.narrow)
	end
	local function toggle(target, key, label, description)
		local row = UI.Create("Frame", target, key, { Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1 })
		local text = UI.Label(row, "Label", ctx.tr(label), 15, T.text, T.heading, 25)
		text.Size = UDim2.new(1, -91, 0, 25)
		local help = UI.Label(row, "Description", ctx.tr(description), 12, T.muted, T.body, 29)
		help.Position, help.Size = UDim2.fromOffset(0, 25), UDim2.new(1, -91, 0, 29)
		local enabled = settings[key]
		local button = UI.Button(row, "Switch_" .. key, "",
			function() ctx.send("Settings", key, not enabled) end, nil, nil, 44)
		button.Position, button.Size = UDim2.new(1, -76, 0, 6), UDim2.fromOffset(76, 44)
		local track = UI.Create("Frame", button, "SwitchTrack", {
			Size = UDim2.fromOffset(32, 17), Position = UDim2.fromOffset(6, 13), BorderSizePixel = 0,
			BackgroundColor3 = if enabled then T.success else T.line,
		})
		UI.Create("UICorner", track, "RoundTrack", { CornerRadius = UDim.new(1, 0) })
		local knob = UI.Create("Frame", track, "Position", {
			Position = UDim2.fromOffset(if enabled then 17 else 2, 2), Size = UDim2.fromOffset(13, 13),
			BackgroundColor3 = T.text, BorderSizePixel = 0,
		})
		UI.Create("UICorner", knob, "RoundKnob", { CornerRadius = UDim.new(1, 0) })
		local state = UI.Label(button, "SwitchState", ctx.tr(if enabled then "On" else "Off"), 11, T.text, T.body, 44)
		state.Position, state.Size = UDim2.fromOffset(42, 0), UDim2.fromOffset(31, 44)
		UI.Divider(row).Position = UDim2.new(0, 0, 1, -1)
	end
	if selected == "Audio" then
		slider(rows, "music", "Music volume")
		slider(rows, "effects", "Sound effects")
		slider(rows, "radio", "Radio volume")
		slider(rows, "ui", "UI sounds")
	elseif selected == "Graphics" then
		UI.Label(rows, "Graphics", ctx.tr("Custom graphics"), 15, T.text, T.heading, 27)
		UI.Tabs(rows, "GraphicsOptions", {
			{ "Low", ctx.tr("Low") }, { "Medium", ctx.tr("Medium") },
			{ "High", ctx.tr("High") }, { "Cinematic", ctx.tr("Cinematic") },
		},
			settings.graphics, function(value) ctx.send("Settings", "graphics", value) end)
	elseif selected == "Controls" then
		slider(rows, "fov", "Field of view (65–90°)")
		slider(rows, "mouseLook", "Mouse sensitivity")
		slider(rows, "touchLook", "Touch look sensitivity")
		slider(rows, "padLook", "Gamepad look sensitivity")
		slider(rows, "cameraBob", "Camera bob")
		slider(rows, "cameraShake", "Camera shake intensity")
		slider(rows, "viewmodelSway", "Hand and item sway")
		UI.Label(rows, "Interaction", ctx.tr("Interact") .. "    E  /  X", 15, T.text, T.body, 39)
		UI.Divider(rows)
		UI.Label(rows, "TerminalBack", ctx.tr("Close terminal") .. "    B", 15, T.text, T.body, 39)
		UI.Divider(rows)
		UI.Label(rows, "Pointer", ctx.tr("Touch interaction") .. "    " .. ctx.tr("Tap"), 15, T.text, T.body, 39)
	elseif selected == "Language" then
		UI.Label(rows, "Language", ctx.tr("Language"), 15, T.text, T.heading, 27)
		UI.Tabs(rows, "LanguageOptions", { { "auto", ctx.tr("Auto") }, { "en", "English" }, { "id", "Indonesia" } },
			settings.language, function(value) ctx.send("Settings", "language", value) end)
	elseif selected == "Accessibility" then
		toggle(rows, "reducedMotion", "Reduced motion", "Skip camera and interface motion.")
		toggle(rows, "reducedShake", "Reduced camera shake", "Reduce camera shake effects.")
		toggle(rows, "reducedFlashing", "Reduced flashing", "Reduce visible flashes.")
		slider(rows, "brightness", "Brightness assistance")
	else
		toggle(rows, "subtitles", "Subtitles", "Show dialogue as text.")
	end
end

function Screens.Training(ctx, parent)
	local progress = ctx.data.training or 0
	local total = #Definitions.Training
	UI.Label(parent, "Address", string.format("NX-012  /  %d/%d", progress, total), 18, T.text, T.heading, 35)
	UI.Progress(parent, progress / total)
	UI.Label(parent, "Manifest", ctx.tr("House 12 / Triangle seal"), 13, T.amber, T.mono, 30)
	if progress == total then
		UI.Status(parent, "Complete", ctx.tr("Practice complete"), "Success", 42)
		ctx.primary("Repeat training", function() ctx.send("Practice", 1) end, "RepeatTraining")
		return
	end
	local step = progress + 1
	local current = Definitions.Training[step]
	local taskName = current[if ctx.lang == "id" then 2 else 1]
	local prop = ({ [2] = "ParcelPreview", [3] = "ScannerPreview", [6] = "HandbookPreview", [7] = "RadioPreview" })[step]
	if prop then
		UI.Image(parent, prop, "TaskEquipment", {
			Size = UDim2.new(1, 0, 0, 84), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		})
	end
	local row = UI.Row(parent, "TrainingStep" .. step, "", 52)
	UI.Icon(row, current[3], T.amber, UDim2.fromOffset(10, 14), 24)
	local text = UI.Label(row, "TrainingTask", taskName, 15, T.text, T.heading, 52)
	text.Position, text.Size = UDim2.fromOffset(47, 0), UDim2.new(1, -55, 1, 0)
	if step == 4 then
		UI.Options(parent, "VerifySeal", {{ "square", ctx.tr("Square seal") }, { "triangle", ctx.tr("Triangle seal") }}, nil,
			function(seal) ctx.send("Practice", step, seal) end)
	else
		ctx.primary("Continue", function() ctx.send("Practice", step) end, "PracticeNext")
	end
end

return Screens
