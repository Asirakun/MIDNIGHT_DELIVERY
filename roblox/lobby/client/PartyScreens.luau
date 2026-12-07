local R = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local Config = require(R.PlaceConfig)
local T = require(R.Theme)
local UI = require(script.Parent.Components)
local Screens = {}

local function status(ctx, value)
	return ctx.tr(value or "Unavailable")
end

local function privacy(ctx, value)
	return ctx.tr(({ Public = "Public", Friends = "Friends only", Invite = "Invite only" })[value] or "Public")
end

local covers = {
	["the-loop"] = "CoverTheLoop", ["vertical-town"] = "CoverVerticalTown",
	["drowned-streets"] = "CoverDrownedStreets", ["dead-letter-office"] = "CoverDeadLetterOffice",
}

local function hero(ctx, parent, info, collection)
	local height = if ctx.compact then 144 elseif ctx.narrow then 172 else 245
	local card = UI.Create("Frame", parent, "ChapterCard", {
		Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = T.background, BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	UI.Cover(card, height, covers[info.id])
	local tint = UI.Create("Frame", card, "CaptionShade", {
		Position = UDim2.fromScale(0, .32), Size = UDim2.fromScale(1, .68),
		BackgroundColor3 = T.background, BorderSizePixel = 0,
	})
	UI.Create("UIGradient", tint, "Readability", {
		Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.61, .30), NumberSequenceKeypoint.new(1, .05),
		}),
	})
	local index = UI.Label(card, "ChapterIndex", ctx.tr("Chapter"):upper() .. " " .. info.number .. "   /   " ..
		ctx.tr(if info.available then "Available" else "Locked"), 11, T.amber, T.mono, 17)
	index.Position, index.Size = UDim2.fromOffset(12, height - 94), UDim2.new(1, -24, 0, 17)
	local title = UI.Label(card, "ChapterName", info.name:upper(), if ctx.compact then 32 else 39, T.text, T.display, 43)
	title.Position, title.Size = UDim2.fromOffset(11, height - 78), UDim2.new(1, -21, 0, 43)
	local readout = UI.Label(card, "MissionClass", ctx.tr(info.genre) .. "   /   " .. info.duration, 12, T.text, T.body, 29)
	readout.Position, readout.Size = UDim2.fromOffset(12, height - 36), UDim2.new(1, -24, 0, 27)
	if collection then
		local shelf = UI.Button(card, "ChapterShelf", ctx.tr(if ctx.draft.showChapters then "Hide chapters" else "Chapters"),
			function() ctx.draft.showChapters = not ctx.draft.showChapters; ctx.redraw() end, "Hardware", nil, 40)
		shelf.Position, shelf.Size = UDim2.new(1, -109, 0, 8), UDim2.fromOffset(101, 36)
	end
end

local function chapterShelf(ctx, parent)
	local grid = UI.Create("Frame", parent, "ChapterGallery", {
		Size = UDim2.new(1, 0, 0, if ctx.narrow then 212 else 111), BackgroundTransparency = 1,
	})
	local columns = if ctx.narrow then 2 else 4
	UI.Create("UIGridLayout", grid, "Gallery", {
		CellSize = UDim2.new(1 / columns, -7, 0, 101), CellPadding = UDim2.fromOffset(8, 8),
		FillDirectionMaxCells = columns, SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for i, chapter in Config.Chapters do
		local tile = UI.Create("Frame", grid, "Chapter" .. chapter.number, {
			LayoutOrder = i, BackgroundColor3 = T.inset, BorderSizePixel = 0, ClipsDescendants = true,
		})
		UI.Image(tile, covers[chapter.id], "Cover", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
			ImageTransparency = if chapter.available then .12 else .36,
		})
		local plate = UI.Create("Frame", tile, "Plate", {
			Position = UDim2.new(0, 0, 1, -37), Size = UDim2.new(1, 0, 0, 37), BackgroundColor3 = T.background, BorderSizePixel = 0,
		})
		local name = UI.Label(plate, "Title", chapter.name, 13, T.text, T.heading, 18)
		name.Position, name.Size = UDim2.fromOffset(6, 0), UDim2.new(1, -12, 0, 20)
		if not chapter.available then UI.Icon(plate, "Lock", T.muted, UDim2.fromOffset(6, 20), 12) end
		local state = UI.Label(plate, "Availability", ctx.tr(if chapter.available then "Available" else "Locked"), 11,
			if chapter.available then T.success else T.muted, T.body, 16)
		state.Position, state.Size = UDim2.fromOffset(if chapter.available then 6 else 23, 19), UDim2.new(1, -27, 0, 16)
	end
end

local function paperColumn(parent)
	local paper = UI.Stack(parent, "CrewManifest", nil, 4, T.paper)
	UI.Pad(paper, 9, 8)
	return paper
end

function Screens.Configure(ctx, parent, editing)
	local draft = ctx.draft
	local artwork, controls = UI.Split(parent, "DispatchAuthorization", if ctx.compact then .36 else .52, ctx.narrow)
	hero(ctx, artwork, Config.Chapters[1], true)
	if not ctx.compact then
		UI.Label(artwork, "Briefing", ctx.tr(Config.Chapters[1].description), 14, T.muted, T.body, 38)
	end
	local paper = paperColumn(controls)
	UI.Label(paper, "ManifestTitle", ctx.tr("Crew manifest"):upper(), 18, T.paperInk, T.display, 23)
	local capacity, reserve = paper, paper
	if ctx.compact then capacity, reserve = UI.Split(paper, "ShortManifest", .50, false) end
	local height = if ctx.compact then 36 else 39
	local function section(target, name, title)
		UI.Label(target, name, ctx.tr(title):upper(), 11, T.paperInk, T.heading, 15)
	end
	section(capacity, "CrewCapacity", "Crew capacity")
	UI.Options(capacity, "Capacity", {
		{ 1, ctx.tr("Solo"), draft.minimum <= 1 }, { 2, ctx.tr("Duo"), draft.minimum <= 2 },
		{ 3, ctx.tr("Trio"), draft.minimum <= 3 }, { 4, ctx.tr("Squad") },
	}, draft.capacity, function(value) draft.capacity = value; ctx.redraw() end, height)
	section(if ctx.compact then reserve else paper, "RoomPrivacy", "Privacy")
	UI.Options(reserve, "Privacy", {
		{ "Public", ctx.tr("Public") }, { "Friends", ctx.tr(if ctx.compact then "Friends" else "Friends only") },
		{ "Invite", ctx.tr(if ctx.compact then "Invite" else "Invite only") },
	}, draft.privacy, function(value) draft.privacy = value; ctx.redraw() end, height)
	section(capacity, "Difficulty", "Difficulty")
	UI.Options(capacity, "DifficultyOptions", { { "Normal", ctx.tr("Normal") }, { "Hard", ctx.tr("Hard"), false },
		{ "Nightmare", ctx.tr("Nightmare"), false } },
		draft.difficulty, function(value) draft.difficulty = value; ctx.redraw() end, height)
	if ctx.compact then section(reserve, "ReadinessLabel", "Readiness") end
	UI.Button(reserve, "RequireFull", ctx.tr("Wait for full crew") .. "  /  " .. ctx.tr(if draft.waitForFull then "On" else "Off"), function()
		draft.waitForFull = not draft.waitForFull; ctx.redraw()
	end, if draft.waitForFull then "Selected" else nil, nil, height)
	local seats = UI.Create("Frame", paper, "CapacitySlots", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 })
	UI.List(seats, 8, true)
	for slot = 1, 4 do
		local position = UI.Create("Frame", seats, "Seat" .. slot, {
			LayoutOrder = slot, Size = UDim2.fromOffset(20, 24), BackgroundTransparency = 1,
		})
		UI.Icon(position, if slot <= draft.capacity then "Players" else "Lock",
			if slot <= draft.capacity then T.paperInk else Color3.fromHex("6F705A"), UDim2.fromOffset(2, 4), 16)
	end
	if ctx.compact then
		UI.Label(artwork, "Briefing", ctx.tr(Config.Chapters[1].description), 13, T.muted, T.body, 28)
	end
	if draft.showChapters then chapterShelf(ctx, parent) end
	ctx.primary(if editing then "Save" else "Create crew", function()
		local data = { capacity = draft.capacity, privacy = draft.privacy, chapter = draft.chapter,
			difficulty = draft.difficulty, waitForFull = draft.waitForFull }
		if editing then
			ctx.send("Update", data)
			ctx.open("Party")
		else
			ctx.send("Create", ctx.bay, data)
		end
	end, "ConfirmParty")
end

function Screens.Join(ctx, parent)
	local party = ctx.data.bays[ctx.bay]
	if not party or not party.settings then
		UI.Status(parent, "BayVacant", ctx.tr("Available"), "Success")
		ctx.primary("Configure bay", function() ctx.send("ConfigureBay", ctx.bay) end, "OpenConfiguration")
		return
	end
	local artwork, manifest = UI.Split(parent, "JoinDispatch", .51, ctx.narrow)
	hero(ctx, artwork, Config.Chapters[1])
	local leader = UI.Row(manifest, "LeaderCard", "", 50, T.text)
	UI.Avatar(leader, party.leader, 38)
	local label = UI.Label(leader, "LeaderName", party.leaderName .. "  /  " .. ctx.tr("Leader"), 14, T.text, T.heading, 50)
	label.Position, label.Size = UDim2.fromOffset(54, 0), UDim2.new(1, -60, 1, 0)
	UI.Label(manifest, "CrewCount", string.format("%d/%d   %s   •   %s", party.count, party.settings.capacity,
		privacy(ctx, party.settings.privacy), party.settings.difficulty), 16, T.text, T.body, 36)
	UI.Status(manifest, "Status", status(ctx, party.status), if party.status == "READY" then "Success" else "Default")
	local eligibility = ctx.eligibility
	if party.status == "DEPARTING" or party.status == "TELEPORTING" or party.status == "COUNTDOWN" then
		eligibility = "SHIFT_DEPARTING"
	elseif party.count >= party.settings.capacity then
		eligibility = "BAY_FULL"
	elseif party.settings.privacy == "Invite" and (not ctx.data.invitation or ctx.data.invitation.id ~= party.id) then
		eligibility = "INVITATION_REQUIRED"
	end
	if eligibility then UI.Status(manifest, "Eligibility", ctx.tr(eligibility), "Warning", 42) end
	ctx.primary("Join crew", if eligibility then nil else function() ctx.send("Join", ctx.bay) end, "JoinCrew")
end

function Screens.Party(ctx, parent)
	local party = ctx.data.own
	if not party then
		UI.Status(parent, "Empty", ctx.tr("Enter a delivery bay to create or join a crew."), "Default", 55)
		return
	end
	local leader, ownReady = party.leader == ctx.userId, false
	for _, member in party.members do
		if member.id == ctx.userId then ownReady = member.ready; break end
	end
	local recruiting = party.status == "RECRUITING" or party.status == "READY"
	local roster, controls = UI.Split(parent, "CrewOperations", .57, ctx.narrow)
	UI.Label(roster, "RoomDetails", string.format("BAY %02d   %d/%d   %s   /   %s", party.bay, party.count,
		party.settings.capacity, privacy(ctx, party.settings.privacy), party.settings.difficulty), 15, T.text, T.heading, 26)
	UI.Divider(roster)
	if party.countdown and party.status == "COUNTDOWN" then
		ctx.timer(controls, party.countdown, "Countdown", true)
	else
		local done = party.count >= party.settings.capacity
		local signal = if party.status == "READY" then "Success" elseif party.status == "TELEPORTING" then "Loading"
			elseif party.status == "ERROR" then "Error" else "Default"
		UI.Status(controls, "Status", status(ctx, party.status) .. (if done and recruiting then "   /   " .. ctx.tr("BAY_FULL") else ""), signal, 40)
		if party.countdown then ctx.timer(controls, party.countdown, "Countdown", true) end
	end
	if ctx.data.grace then ctx.timer(controls, ctx.data.grace, "Return to bay") end
	if party.error then UI.Status(controls, "Failure", ctx.tr(party.error), "Error", 42) end
	local function setReady() ctx.send("Ready", not ownReady) end
	if leader and (recruiting or party.countdown) then
		UI.Button(controls, "ReadyToggle", ctx.tr(if ownReady then "Not ready" else "Ready"), setReady,
			if ownReady then "Selected" else "Hardware")
	end
	for index = 1, 4 do
		local member = party.members[index]
		local copy = if member then member.name else ctx.tr(if index <= party.settings.capacity then "Open slot" else "Locked slot")
		local line = UI.Create("Frame", roster, "PlayerSlot" .. index, {
			Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1,
		})
		if member then
			UI.Avatar(line, member.id, 32)
			copy ..= if member.id == party.leader then "  /  " .. ctx.tr("Leader") else ""
			local ready = UI.Label(line, "MemberState",
				ctx.tr(if member.ready then "Ready" elseif member.connected then "Standing by" else "Disconnected"),
				11, if member.ready then T.success else T.muted, T.mono, 42)
			ready.TextXAlignment = Enum.TextXAlignment.Right
			ready.Position, ready.Size = UDim2.fromScale(.66, 0), UDim2.new(.34, -4, 1, 0)
		else
			UI.Icon(line, if index <= party.settings.capacity then "Players" else "Lock", T.muted, UDim2.fromOffset(9, 12), 19)
		end
		local label = UI.Label(line, "SlotCopy", copy, 14, if member then T.text else T.muted, T.body, 42)
		label.TextWrapped, label.TextTruncate = false, Enum.TextTruncate.AtEnd
		label.Position, label.Size = UDim2.fromOffset(46, 0), UDim2.new(if member then .66 else 1, -48, 1, 0)
		UI.Divider(line).Position = UDim2.new(0, 0, 1, -1)
		if leader and member and member.id ~= ctx.userId and recruiting then
			UI.Options(roster, "MemberActions" .. index, {
				{ "Transfer", ctx.tr("Transfer leader") }, { "Kick", ctx.tr("Remove member") },
			}, nil, function(action)
				ctx.confirm(if action == "Kick" then "Remove member" else "Transfer leader", member.name, function()
					ctx.send(action, member.id)
				end)
			end)
		end
	end
	if leader and recruiting then
		UI.Button(controls, "InviteFriends", ctx.tr("Invite crew"), function() ctx.open("Invites") end)
		UI.Button(controls, "RoomSettings", ctx.tr("Room settings"), function() ctx.open("Edit") end)
	end
	if recruiting or party.countdown then
		UI.Button(controls, "Leave", ctx.tr("Leave party"), function() ctx.send("Leave"); ctx.close() end, "Quiet")
		if leader then
			UI.Button(controls, "Disband", ctx.tr("Disband crew"), function()
				ctx.confirm("Disband crew", ctx.tr("Release this delivery bay?"), function() ctx.send("Disband"); ctx.close() end)
			end, "Danger")
		end
	end
	if leader and party.countdown then
		ctx.primary("Cancel countdown", function() ctx.send("CancelCountdown") end, "CancelCountdown")
	elseif leader and recruiting then
		if not ctx.data.destination then
			UI.Status(controls, "Unavailable", ctx.tr("Destination offline"), "Warning")
		end
		ctx.primary("Start shift", if party.status ~= "READY" or not ctx.data.destination then nil else function()
			if party.count < party.settings.capacity and not party.settings.waitForFull then
				ctx.confirm("Start with available crew", string.format("%d/%d", party.count, party.settings.capacity), function()
					ctx.send("Start", true)
				end)
			else ctx.send("Start", false) end
		end, "StartShift")
	elseif recruiting or party.countdown then
		ctx.primary(if ownReady then "Not ready" else "Ready", setReady, "ReadyToggle")
	end
end

function Screens.Invites(ctx, parent)
	local invite = ctx.data.invitation
	if invite then
		UI.Row(parent, "Invitation", string.format("%s   /   BAY %02d   •   %d/%d", invite.leaderName, invite.bay,
			invite.count, invite.settings.capacity), 51, T.amber)
		ctx.timer(parent, invite.endsAt, "Invitation")
		UI.Button(parent, "AcceptInvite", ctx.tr("Accept invitation"), function() ctx.send("Respond", true) end, "Primary")
		UI.Button(parent, "DeclineInvite", ctx.tr("Decline"), function() ctx.send("Respond", false) end)
	end
	if ctx.data.own and ctx.data.own.leader == ctx.userId then
		UI.Label(parent, "Nearby", ctx.tr("Players in this lobby"), 18, T.text, T.heading, 36)
		if #ctx.data.roster == 0 then UI.Row(parent, "None", ctx.tr("No eligible players in this server."), 43, T.muted) end
		for _, candidate in ctx.data.roster do
			UI.Row(parent, "Candidate" .. candidate.id, candidate.name, 37)
			UI.Options(parent, "InviteActions" .. candidate.id, {{ "Invite", ctx.tr("Invite") }, { "Revoke", ctx.tr("Revoke") }}, nil, function(action)
				ctx.send(action, candidate.id)
			end)
		end
		UI.Button(parent, "PlatformInvite", ctx.tr("Invite Roblox friends"), ctx.social)
	end
end

return Screens
