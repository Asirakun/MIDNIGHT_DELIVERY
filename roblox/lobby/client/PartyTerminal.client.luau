local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")
local SoundService = game:GetService("SoundService")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local shared = ReplicatedStorage:WaitForChild("NOXShared")
local Config = require(shared.PlaceConfig)
local Staff = require(shared.StaffConfig)
local translate = require(shared.Localization)
local T = require(shared.Theme)
local UI = require(script.Parent.Components)
local Party = require(script.Parent.PartyScreens)
local Screens = require(script.Parent.StaffScreens)
local Audio = require(script.Parent.Audio)
local Surfaces = require(script.Parent.SurfaceStyling)
local Art = require(shared.AnalogAssets)
local Layout = require(script.Parent.LayoutSystem)

task.spawn(function()
	local paths, seen = {}, {}
	for _, asset in Art do
		if not seen[asset.robloxId] then
			seen[asset.robloxId] = true
			table.insert(paths, "rbxassetid://" .. asset.robloxId)
		end
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, paths)
end)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("NOXLobbyRemotes", 30)
if not remotes then return end
local request, remote = remotes:WaitForChild("Request"), remotes:WaitForChild("State")
task.defer(function()
	local lobby = workspace:WaitForChild("NOXLobby", 15)
	if lobby then Surfaces.Connect(lobby) end
end)
local isIndonesia = LocalizationService.RobloxLocaleId:sub(1, 2) == "id"
local ctx = {
	userId = player.UserId, lang = if isIndonesia then "id" else "en", category = "deliveries", cosmetics = "All",
	data = { bays = {}, profileState = "Loading", roster = {} },
}
function ctx.tr(key) return translate(ctx.lang, key) end
function ctx.send(action, arg, extra)
	if action ~= "View" and action ~= "Records" then Audio.Play(if action == "Ready" then "Ready" else "Terminal") end
	request:FireServer(action, arg, extra)
end

local screen = UI.Create("ScreenGui", player:WaitForChild("PlayerGui"), "NOXLobbyHUD", {
	ResetOnSpawn = false, DisplayOrder = 2, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local identity = UI.Create("Frame", screen, "EmployeeStatus", {
	Position = UDim2.fromOffset(15, 14), Size = UDim2.fromOffset(174, 62),
	BackgroundColor3 = T.panel, BackgroundTransparency = .14, BorderSizePixel = 0,
})
UI.Stroke(identity)
local rank = UI.Label(identity, "Rank", ctx.tr("Loading"), 14, T.text, T.heading, 29)
rank.Position, rank.Size = UDim2.fromOffset(9, 4), UDim2.new(1, -17, 0, 29)
local level = UI.Label(identity, "Level", "", 12, T.muted, T.mono, 20)
level.Position, level.Size = UDim2.fromOffset(9, 30), UDim2.new(1, -17, 0, 20)
local xp = UI.Progress(identity, 0)
xp.Position, xp.Size = UDim2.fromOffset(9, 52), UDim2.new(1, -18, 0, 3)

local creditsBox = UI.Create("Frame", screen, "Credits", {
	Position = UDim2.new(1, -15, 0, 14), AnchorPoint = Vector2.new(1, 0),
	Size = UDim2.fromOffset(111, 35), BackgroundColor3 = T.panel, BorderSizePixel = 0,
})
UI.Stroke(creditsBox)
UI.Icon(creditsBox, "Credits", T.amber, UDim2.fromOffset(7, 7), 21)
local money = UI.Label(creditsBox, "Balance", "—", 15, T.amber, T.mono, 35)
money.Position, money.Size = UDim2.fromOffset(33, 0), UDim2.new(1, -36, 1, 0)

local navigation = UI.Create("Frame", screen, "Navigation", {
	Position = UDim2.new(0, 15, .5, 0), AnchorPoint = Vector2.new(0, .5),
	Size = UDim2.fromOffset(43, 285), BackgroundTransparency = 1,
})
UI.List(navigation, 5)
local navScale = UI.Create("UIScale", navigation, "DeviceScale")
for index, item in Staff.Sections do
	local button = UI.Button(navigation, item.id, "", function() ctx.open(item.id) end, nil, item.icon, 42)
	button.LayoutOrder = index
end
local hint = UI.Label(screen, "LocationHint", "", 14, T.text, T.body, 30)
hint.AnchorPoint, hint.Position, hint.Size = Vector2.new(.5, 1), UDim2.new(.5, 0, 1, -17), UDim2.new(.68, 0, 0, 32)
hint.TextXAlignment, hint.BackgroundColor3, hint.BackgroundTransparency = Enum.TextXAlignment.Center, T.background, .20
local returnMarker = UI.Create("BillboardGui", screen, "ReturnBayMarker", {
	Size = UDim2.fromOffset(116, 29), StudsOffsetWorldSpace = Vector3.new(0, 5.8, 0),
	MaxDistance = 120, AlwaysOnTop = true, Enabled = false,
})
local returnLabel = UI.Status(returnMarker, "ReturnBay", "", "Warning", 29).StatusCopy
local crewToggle = UI.Button(screen, "CrewSummary", "", function() ctx.open(if ctx.data.own then "Party" else "Invites") end, nil, nil, 44)
crewToggle.AnchorPoint, crewToggle.Position, crewToggle.Size = Vector2.new(1, 1), UDim2.new(1, -15, 1, -54), UDim2.fromOffset(177, 43)
crewToggle.Visible = false
local toast = UI.Row(screen, "Toast", "", 48, T.amber)
toast.Position, toast.AnchorPoint, toast.Size = UDim2.new(.5, 0, 0, 8), Vector2.new(.5, 0), UDim2.new(.8, 0, 0, 52)
toast.ZIndex = 8
toast.Visible = false
UI.Stroke(toast, T.line)
UI.Create("UISizeConstraint", toast, "Limit", { MaxSize = Vector2.new(440, 52) })
local toastId = 0

local function message(text)
	toastId += 1
	local id = toastId
	local success = text == "SAVED" or text == "Invite received"
	toast.Copy.Text = "  " .. ctx.tr(text)
	toast.Copy.TextColor3 = if success then T.success else T.danger:Lerp(T.text, .57)
	toast:SetAttribute("VisualState", if success then "Success" else "Error")
	toast.Visible = true
	task.delay(4, function() if toastId == id then toast.Visible = false end end)
end

local overlay = UI.Create("Frame", screen, "TerminalOverlay", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.background, BackgroundTransparency = .30,
	BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 4,
})
local modal = UI.Create("Frame", overlay, "Terminal", {
	Position = UDim2.fromScale(.5, .5), AnchorPoint = Vector2.new(.5, .5),
	Size = UDim2.new(.86, 0, .90, 0), BackgroundColor3 = T.panel, BorderSizePixel = 0,
})
local frameSkin = UI.Panel(modal)
if frameSkin then frameSkin.SliceScale = .38 end
UI.Create("Frame", modal, "ApplicationSurface", {
	Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16),
	BackgroundColor3 = T.surface, BorderSizePixel = 0,
})
local rail = UI.Create("ScrollingFrame", modal, "EmployeeDirectory", {
	BackgroundColor3 = T.panel, BorderSizePixel = 0, ScrollBarThickness = 2,
	CanvasSize = UDim2.new(), Selectable = false, ScrollBarImageColor3 = T.muted,
})
UI.Pad(rail, 8, 8)
local railList = UI.List(rail, 4)
railList.VerticalAlignment = Enum.VerticalAlignment.Top
local railButtons = {}
for index, item in Staff.Sections do
	local key = UI.Button(rail, "Directory_" .. item.id, ctx.tr(item.label), function() ctx.open(item.id) end, "Quiet", item.icon, 46)
	key.LayoutOrder = index
	key.Caption.TextWrapped = false
	UI.Create("Frame", key, "ActiveIndicator", {
		Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 2, 1, -16),
		BackgroundColor3 = T.amber, BorderSizePixel = 0, Visible = false,
	})
	railButtons[item.id] = key
end
local brand = UI.Label(modal, "Brand", "NØX EXPRESS", 11, T.amber, T.heading, 17)
brand.Position, brand.Size = UDim2.fromOffset(25, 17), UDim2.new(1, -150, 0, 17)
local heading = UI.Label(modal, "PageTitle", "", 29, T.text, T.display, 36)
heading.Position, heading.Size = UDim2.fromOffset(24, 31), UDim2.new(1, -116, 0, 36)
local beam = UI.Divider(modal)
beam.Position, beam.Size = UDim2.fromOffset(24, 74), UDim2.new(1, -49, 0, 1)
local leaseClock = UI.Label(modal, "LeaseClock", "", 12, T.cyan, T.mono, 18)
leaseClock.Position, leaseClock.Size, leaseClock.TextXAlignment = UDim2.new(1, -110, 0, 10), UDim2.fromOffset(48, 18), Enum.TextXAlignment.Right
local close = UI.Button(modal, "Close", "", function() ctx.close() end, nil, "Close")
close.Position, close.Size = UDim2.new(1, -65, 0, 17), UDim2.fromOffset(42, 42)
local section = UI.Scroll(modal, "Content", 8)
section.Position, section.Size = UDim2.fromOffset(15, 59), UDim2.new(1, -23, 1, -118)
local actions = UI.Create("Frame", modal, "Actions", {
	Position = UDim2.new(0, 15, 1, -52), Size = UDim2.new(1, -30, 0, 40), BackgroundTransparency = 1,
})
local departure = UI.Create("Frame", screen, "DeparturePresentation", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.background, BackgroundTransparency = 1,
	BorderSizePixel = 0, Visible = false, ZIndex = 6,
})
local transferScreen = UI.Create("ScreenGui", screen.Parent, "NOXTransferBackground", {
	Enabled = false, ResetOnSpawn = false, DisplayOrder = 1, ScreenInsets = Enum.ScreenInsets.None,
	ClipToDeviceSafeArea = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local transferMatte = UI.Create("Frame", transferScreen, "Matte", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.background, BorderSizePixel = 0,
})
local loadingArt = UI.Image(transferMatte, "LoadingDispatch", "LoadingArtwork", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ScaleType = Enum.ScaleType.Crop,
}) or UI.Image(transferMatte, "LoadingPineRoad", "LoadingArtwork", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ScaleType = Enum.ScaleType.Crop,
})
local loadingVeil = UI.Create("Frame", transferMatte, "LoadingVeil", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.background,
	BackgroundTransparency = if loadingArt then .43 else 1, BorderSizePixel = 0, Visible = false,
})
local instruction = UI.Label(departure, "Title", "", 38, T.text, T.display, 55)
instruction.Position, instruction.Size = UDim2.new(.08, 0, .70, 0), UDim2.new(.84, 0, 0, 55)
local subtitle = UI.Label(departure, "Subtitle", "", 15, T.text, T.body, 40)
subtitle.Position, subtitle.Size = UDim2.new(.08, 0, .82, 0), UDim2.new(.63, 0, 0, 40)
local skip = UI.Button(departure, "Skip", ctx.tr("Skip"), function()
	departure.BackgroundTransparency = 0
	instruction.Text = ctx.tr("SHIFT AUTHORIZED")
	subtitle.Text = ""
	departure.Skip.Visible = false
end)
skip.Position, skip.Size = UDim2.new(1, -193, 1, -65), UDim2.fromOffset(177, 42)

local visual = require(shared.VisualClient).new(workspace:WaitForChild("NOXLobby"))
local cameraPrior
local cabinPrior, playerControls
local cabinShotStarted = 0
local cabinInput = false
task.spawn(function()
	local playerModule = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 15)
	if not playerModule then return end
	playerControls = require(playerModule):GetControls()
	if cabinInput then playerControls:Disable() end
end)
local touchFrame, touchWasVisible
local dtTimers = {}
local activeSettings = Staff.Settings
local renderedPage
local titles = { Configure = "Configure bay", Join = "Join crew", Edit = "Room settings", Invites = "Crew invitation",
	Profile = "Profile", Locker = "Locker", Shop = "Supplies", Archive = "Archive", Settings = "Settings",
	Leaderboard = "Leaderboard", Party = "Party", Training = "Training" }

local function clear(parent)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
end

local function layout()
	local touch = UserInputService.TouchEnabled
	navigation.Visible = not ctx.data.cabin and not overlay.Visible and not departure.Visible
	navScale.Scale = if overlay.AbsoluteSize.X < 450 then .94 else 1
	local touchGui = player.PlayerGui:FindFirstChild("TouchGui")
	local control = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	if touch and (overlay.Visible or ctx.data.cabin ~= nil) and control then
		if touchFrame ~= control then
			touchFrame, touchWasVisible = control, control.Visible
		end
		control.Visible = false
	elseif touchFrame then
		touchFrame.Visible = touchWasVisible
		touchFrame, touchWasVisible = nil, nil
	end
end

local function shell(page)
	local gallery = (page == "Configure" or page == "Edit") and ctx.draft and ctx.draft.showChapters
	local m = Layout.Resolve(overlay.AbsoluteSize, UserInputService.TouchEnabled, page, gallery)
	ctx.compact, ctx.narrow, ctx.layout = m.compact, m.narrow, m
	modal.Position, modal.Size = UDim2.fromScale(.5, .5), UDim2.fromOffset(m.width, m.height)
	local brandWidth = if m.narrow then 72 else 142
	brand.Size, brand.Position = UDim2.fromOffset(brandWidth, m.header - 8), UDim2.fromOffset(m.padding, 4)
	brand.Text = if m.narrow then "NØX" else "NØX EXPRESS\nEMPLOYEE OS ’98"
	heading.Position, heading.Size = UDim2.fromOffset(m.padding + brandWidth + 10, 4), UDim2.new(1, -m.padding * 2 - brandWidth - 69, 0, m.header - 8)
	heading.TextSize = if m.narrow then 22 elseif m.compact then 24 else 30
	heading.TextWrapped, heading.TextTruncate = false, Enum.TextTruncate.AtEnd
	local hit = if m.touch then 44 else 36
	close.Position, close.Size = UDim2.new(1, -(m.padding + hit), 0, math.floor((m.header - hit) / 2)), UDim2.fromOffset(hit, hit)
	beam.Position, beam.Size = UDim2.fromOffset(8, m.header), UDim2.new(1, -16, 0, 1)
	leaseClock.Position, leaseClock.Size = UDim2.new(1, -m.padding - hit - 61, 0, math.floor((m.header - 20) / 2)), UDim2.fromOffset(52, 20)
	rail.Visible = not m.station
	railList.FillDirection = if m.horizontalNav then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	rail.ScrollingDirection = if m.horizontalNav then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
	rail.AutomaticCanvasSize = if m.horizontalNav then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
	rail.Position = UDim2.fromOffset(8, m.header + 1)
	rail.Size = if m.horizontalNav then UDim2.new(1, -16, 0, m.navHeight) else UDim2.new(0, m.sidebar - 8, 1, -m.header - 9)
	rail.ScrollBarThickness = if m.horizontalNav then 2 else 0
	for _, key in railButtons do
		if m.horizontalNav then
			local text = key.Caption
			local bounds = TextService:GetTextSize(text.Text, text.TextSize, text.Font, Vector2.new(512, 46))
			key.Size = UDim2.fromOffset(math.max(92, math.ceil(bounds.X) + 52), if m.touch then 44 else 36)
		else
			key.Size = UDim2.new(1, 0, 0, 46)
		end
	end
	return m
end

local function updateClock()
	local now = workspace:GetServerTimeNow()
	for _, timer in dtTimers do
		local count = math.max(0, math.ceil(timer.at - now))
		if timer.last ~= count then
			local prefix = if timer.title then ctx.tr(timer.title) .. "   " else ""
			timer.label.Text = string.format("%s%02d:%02d", prefix, math.floor(count / 60), count % 60)
			timer.last = count
		end
	end
end

function ctx.timer(parent, at, title, readout)
	local label = if readout then UI.Label(parent, "TimerDigits", "", 42, T.amber, T.mono, 55)
		else UI.Status(parent, title, "", "Loading").StatusCopy
	if readout then label.Name = title; label.TextXAlignment = Enum.TextXAlignment.Center end
	table.insert(dtTimers, { at = at, title = if readout then nil else title, label = label, last = -1 })
end

function ctx.primary(title, callback, name)
	local key = UI.Button(actions, name or "Primary", ctx.tr(title), callback, "Primary", nil, 42)
	if not ctx.narrow then
		key.AnchorPoint, key.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
		key.Size = UDim2.fromOffset(176, 42)
	end
	return key
end

function ctx.redraw()
	local pageChanged = renderedPage ~= ctx.page
	renderedPage = ctx.page
	local canvas = if pageChanged then Vector2.zero else section.CanvasPosition
	local selected = GuiService.SelectedObject
	local focusName = selected and selected.Name
	clear(section)
	clear(actions)
	table.clear(dtTimers)
	leaseClock.Text = ""
	local opening = not overlay.Visible and ctx.page ~= nil
	overlay.Visible = ctx.page ~= nil
	if not ctx.page then
		if selected and selected:IsDescendantOf(overlay) then GuiService.SelectedObject = nil end
		return
	end
	local measurement = shell(if ctx.page == "Confirm" then ctx.confirmation.parent else ctx.page)
	if ctx.page == "Confirm" then
		heading.Text = ctx.tr(ctx.confirmation.title)
		local slip = UI.Stack(section, "ConfirmationSlip", nil, 7, T.paper)
		UI.Pad(slip, 13, 11)
		UI.Label(slip, "Confirmation", ctx.confirmation.copy, 18, T.paperInk, T.body, 57)
		UI.Button(section, "Cancel", ctx.tr("Cancel"), ctx.back, "Quiet")
		ctx.primary("Confirm", function()
			local action = ctx.confirmation.action
			ctx.back()
			action()
		end, "Confirm")
	else
		local id = ctx.bay
		heading.Text = ctx.tr(titles[ctx.page] or ctx.page)
		if id and (ctx.page == "Configure" or ctx.page == "Join") and not measurement.narrow then
			heading.Text ..= string.format("   /   BAY %02d", id)
		end
		if ctx.page == "Configure" and ctx.expires then
			table.insert(dtTimers, { at = ctx.expires, label = leaseClock, last = -1 })
		end
		if ctx.page == "Locker" or ctx.page == "Shop" then
			Screens.Shop(ctx, section, ctx.page == "Locker")
		elseif ctx.page == "Edit" then
			Party.Configure(ctx, section, true)
		else
			local render = Party[ctx.page] or Screens[ctx.page]
			if render then render(ctx, section) end
		end
	end
	local footer = #actions:GetChildren() > 0
	local left, top = measurement.bodyLeft, measurement.bodyTop
	local bottom = if footer then measurement.footerHeight else measurement.padding
	local right = measurement.padding
	section.Position, section.Size = UDim2.fromOffset(left, top), UDim2.new(1, -left - right, 1, -top - bottom)
	actions.Position, actions.Size = UDim2.new(0, left, 1, -bottom + 3), UDim2.new(1, -left - right, 0, 42)
	for id, key in railButtons do
		local selected = ctx.page == id
		key.BackgroundTransparency = if selected then 0 else 1
		key.BackgroundColor3 = if selected then T.elevated else T.inset
		key.ActiveIndicator.Visible = selected
		key.Caption.TextColor3 = if selected then T.amber else T.text
		if selected and measurement.horizontalNav then
			task.defer(function()
				local start = 0
				for _, previous in railButtons do
					if previous.LayoutOrder < key.LayoutOrder then start += previous.Size.X.Offset + railList.Padding.Offset end
				end
				local leftEdge = rail.CanvasPosition.X
				if start < leftEdge or start + key.Size.X.Offset + 16 > leftEdge + rail.AbsoluteSize.X then
					rail.CanvasPosition = Vector2.new(start, 0)
				end
			end)
		end
	end
	if opening and UI.motion then
		overlay.BackgroundTransparency = .62
		TweenService:Create(overlay, TweenInfo.new(.16, Enum.EasingStyle.Quad), { BackgroundTransparency = .30 }):Play()
	else
		overlay.BackgroundTransparency = .30
	end
	for index, child in section:GetChildren() do
		if child:IsA("GuiObject") then child.LayoutOrder = index end
	end
	updateClock()
	section.CanvasPosition = canvas
	if pageChanged then
		local page = ctx.page
		RunService.PreRender:Once(function()
			if ctx.page == page then section.CanvasPosition = Vector2.zero end
		end)
	end
	if UserInputService:GetLastInputType().Name:find("Gamepad") then
		local match = focusName and overlay:FindFirstChild(focusName, true)
		local first
		for _, button in section:GetDescendants() do
			if button:IsA("GuiButton") and button.Selectable then first = button; break end
		end
		GuiService.SelectedObject = if match and match:IsA("GuiButton") and match.Selectable then match else first or close
	end
end

function ctx.open(page, view)
	if ctx.page == "Configure" and page ~= "Configure" and page ~= "Party" and page ~= "Confirm" then ctx.send("CancelConfiguration") end
	ctx.page = page
	if view then ctx.bay, ctx.eligibility, ctx.expires = view.bay, view.eligibility, view.endsAt end
	if page == "Configure" or page == "Edit" then
		local party = ctx.data.own
		ctx.draft = if page == "Edit" and party then table.clone(party.settings) else {
			chapter = "the-loop", capacity = Config.DefaultPartyCapacity, privacy = Config.DefaultPrivacy,
			difficulty = "Normal", waitForFull = false,
		}
		ctx.draft.minimum = if page == "Edit" and party then party.count else 1
	end
	if page == "Leaderboard" then ctx.send("Records") end
	section.CanvasPosition = Vector2.zero
	ctx.redraw()
end

function ctx.close()
	if ctx.page == "Confirm" then ctx.back(); return end
	if ctx.page == "Configure" then ctx.send("CancelConfiguration") end
	ctx.page = nil
	ctx.redraw()
end

function ctx.back()
	ctx.page = ctx.confirmation.parent
	ctx.confirmation = nil
	ctx.redraw()
end

function ctx.confirm(title, copy, action)
	ctx.confirmation = { title = title, copy = copy, action = action, parent = ctx.page }
	ctx.page = "Confirm"
	ctx.redraw()
end

function ctx.social()
	local ok, possible = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and possible then
		local success = pcall(SocialService.PromptGameInvite, SocialService, player)
		if not success then message("INVITE_UNAVAILABLE") end
	else
		message("INVITE_UNAVAILABLE")
	end
end

local function refresh()
	local profile = ctx.data.profile
	activeSettings = if profile then profile.Settings else Staff.Settings
	ctx.lang = if activeSettings.language == "id" or (activeSettings.language == "auto" and isIndonesia) then "id" else "en"
	UI.motion = not activeSettings.reducedMotion
	visual:SetSettings(activeSettings)
	for _, name in { "music", "effects", "radio", "ui" } do
		local group = SoundService:FindFirstChild("NOX_" .. name)
		if group then group.Volume = activeSettings[name] end
	end
	rank.Text = if profile then profile.Rank else ctx.tr(ctx.data.profileState)
	level.Text = if profile then ctx.tr("Level") .. " " .. profile.Level .. "   /   " .. profile.TotalEXP .. " EXP" else ""
	xp.Fill.Size = UDim2.fromScale(if profile then profile.TotalEXP % 250 / 250 else 0, 1)
	money.Text = if profile then tostring(profile.Credits) else "—"
	for _, item in Staff.Sections do railButtons[item.id].Text = ctx.tr(item.label) end
	navigation.Visible = not ctx.data.cabin and not overlay.Visible and not departure.Visible
	identity.Visible, creditsBox.Visible = not transferScreen.Enabled, not transferScreen.Enabled
	local party = ctx.data.own
	crewToggle.Visible = (party ~= nil or ctx.data.invitation ~= nil) and not overlay.Visible and not departure.Visible
	crewToggle.Text = if party and ctx.data.cabin then string.format("%s   ·   %d/%d", ctx.tr("Bay settings"), party.count, party.settings.capacity)
		elseif party then string.format("BAY %02d   %d/%d   •   %s", party.bay, party.count, party.settings.capacity, ctx.tr(party.status))
		else ctx.tr("Crew invitation")
	hint.Visible = ctx.data.nearby ~= nil and not overlay.Visible and not departure.Visible and party == nil
	hint.Text = if ctx.data.nearby then string.format("BAY %02d", ctx.data.nearby) else ""
	local lobby = workspace:FindFirstChild("NOXLobby")
	local anchors = lobby and lobby:FindFirstChild("GameplayAnchors")
	local target = if ctx.data.grace and party and anchors then anchors:FindFirstChild(string.format("ANCHOR_Bay%02d_JoinZone", party.bay)) else nil
	returnMarker.Adornee, returnMarker.Enabled = target, target ~= nil and not overlay.Visible and not departure.Visible
	if target then returnLabel.Text = string.format("BAY %02d", party.bay) end
end

local function drawCrewCamera()
	local target = ctx.data.cabin
	if not target or departure.Visible then return end
	local camera = workspace.CurrentCamera
	local elapsed = os.clock() - cabinShotStarted
	local intro = if activeSettings.reducedMotion then 0 else (1 - math.clamp(elapsed / 1.65, 0, 1)) ^ 3
	local drift = if activeSettings.reducedMotion or activeSettings.reducedShake then 0 else math.sin(elapsed * .73) * .28
	local portrait = camera.ViewportSize.X < camera.ViewportSize.Y
	local focus = target.Position + target.LookVector * 13
	local offset = target:PointToWorldSpace(Vector3.new(1.30 * intro + drift, .42 * intro, 1.80 * intro + (if portrait then 8 else 0)))
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = if portrait then 71 else 51
	camera.CFrame, camera.Focus = CFrame.lookAt(offset, focus), CFrame.new(focus)
end

local function syncCabin()
	local placement = ctx.data.cabin
	local aboard = typeof(placement) == "CFrame"
	if aboard ~= cabinInput then
		cabinInput = aboard
		if playerControls then
			if aboard then playerControls:Disable() else playerControls:Enable() end
		end
	end
	if departure.Visible then return end
	local camera = workspace.CurrentCamera
	if aboard then
		if not cabinPrior then
			cabinPrior = { type = camera.CameraType, field = camera.FieldOfView }
			cabinShotStarted = os.clock()
			RunService:BindToRenderStep("NOXCrewCamera", Enum.RenderPriority.Camera.Value + 1, drawCrewCamera)
		end
		drawCrewCamera()
	elseif cabinPrior then
		RunService:UnbindFromRenderStep("NOXCrewCamera")
		camera.CameraType, camera.FieldOfView = cabinPrior.type, cabinPrior.field
		local character = player.Character
		local human = character and character:FindFirstChildOfClass("Humanoid")
		if human then camera.CameraSubject = human end
		cabinPrior = nil
	end
end

local function presented(kind, payload)
	local camera = workspace.CurrentCamera
	visual:SetCutscene(kind == "Cutscene")
	if kind == "Cutscene" then
		ctx.close()
		transferScreen.Enabled = false
		if loadingArt then loadingArt.Visible = false end
		loadingVeil.Visible = false
		cameraPrior = { type = camera.CameraType, field = camera.FieldOfView }
		departure.Visible, departure.BackgroundTransparency = true, 1
		instruction.Text = ctx.tr("SHIFT AUTHORIZED")
		subtitle.Text = if activeSettings.subtitles then "NØX EXPRESS   /   THE LOOP" else ""
		skip.Visible = true
		skip.Text = ctx.tr("Skip")
		Audio.Play("Departure")
		Audio.Play("Engine")
		if not activeSettings.reducedMotion then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame, camera.Focus = CFrame.lookAt(payload.camera, payload.target), CFrame.new(payload.target)
		end
	elseif kind == "Loading" then
		ctx.page = nil
		departure.Visible, departure.BackgroundTransparency = true, 1
		transferScreen.Enabled = true
		if loadingArt then loadingArt.Visible = true end
		loadingVeil.Visible = loadingArt ~= nil
		instruction.Text = ctx.tr("Connecting")
		subtitle.Text, skip.Visible = "", false
	elseif kind == "Restored" then
		transferScreen.Enabled = false
		departure.Visible = false
		if cameraPrior then
			camera.CameraType, camera.FieldOfView = cameraPrior.type, cameraPrior.field
			local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if human then camera.CameraSubject = human end
			cameraPrior = nil
		end
		if payload then message(payload) end
	end
end

remote.OnClientEvent:Connect(function(snapshot, kind, payload)
	if type(snapshot) ~= "table" or type(snapshot.bays) ~= "table" then return end
	local ended = ctx.data.cabin and not snapshot.own
	ctx.data = snapshot
	if ended and (ctx.page == "Party" or ctx.page == "Edit" or ctx.page == "Invites" or ctx.page == "Confirm") then
		ctx.page, ctx.confirmation = nil, nil
	end
	refresh()
	if kind == "Staged" then
		ctx.page, ctx.confirmation = nil, nil
	elseif kind == "Open" then
		ctx.open(payload.page, payload)
	elseif kind == "Notice" then
		Audio.Play(if payload == "SAVED" then "Confirm" else "Error")
		message(payload)
	elseif kind == "Eligibility" and ctx.page == "Join" and payload.bay == ctx.bay then
		ctx.eligibility = if payload.allowed then nil else payload.reason
	elseif kind == "ConfigurationExpired" and ctx.page == "Configure" and payload.bay == ctx.bay then
		ctx.page = nil
		message("CONFIG_EXPIRED")
	elseif kind == "Records" then
		ctx.records = payload
	elseif kind == "Invite" then
		Audio.Play("Invite")
		message("Invite received")
	elseif kind == "Grace" then
		message("Return to bay")
	elseif kind == "Return" then
		message(ctx.tr("Return report") .. "  /  " .. ctx.tr(if payload.completed then "Completed" else "Failed shift"))
	elseif kind == "Cutscene" or kind == "Loading" or kind == "Restored" then
		presented(kind, payload)
	end
	ctx.redraw()
	refresh()
	layout()
	syncCabin()
end)

ContextActionService:BindAction("NOXBayPanel", function(_, state)
	if state ~= Enum.UserInputState.Begin or not ctx.data.cabin or departure.Visible then return Enum.ContextActionResult.Pass end
	if ctx.page then ctx.close() else ctx.open("Party"); refresh(); layout() end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.B, Enum.KeyCode.ButtonX)

ContextActionService:BindAction("NOXBack", function(_, state)
	if ctx.page and state == Enum.UserInputState.Begin then ctx.close(); return Enum.ContextActionResult.Sink end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.ButtonB)
RunService.Heartbeat:Connect(updateClock)
section:GetPropertyChangedSignal("Visible"):Connect(refresh)
overlay:GetPropertyChangedSignal("Visible"):Connect(layout)
overlay:GetPropertyChangedSignal("Visible"):Connect(refresh)
overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	layout()
	if ctx.page then ctx.redraw() end
end)
UserInputService.LastInputTypeChanged:Connect(function(inputType)
	if overlay.Visible and inputType.Name:find("Gamepad") then ctx.redraw() end
end)
layout()
refresh()
for _, name in { "Warehouse", "Conveyor", "Radio" } do Audio.Play(name, true) end
ctx.send("View")
