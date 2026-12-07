local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local Definitions = require(Shared.StaffConfig)
local Config = require(Shared.PlaceConfig)
local T = require(Shared.Theme)
local UI = require(script.Parent.Components)
local Avatar = require(script.Parent.AvatarStage)
local Screens = {}

local rankSigns = { "RankRecruit", "RankCourier", "RankLead", "RankVeteran", "RankSpecialist", "RankChief" }
local chapterArt = { "CoverTheLoop", "CoverVerticalTown", "CoverDrownedStreets", "CoverDeadLetterOffice" }
local productArt = { ["amber-crew"] = "AmberBandPreview", ["slate-crew"] = "SlateBandPreview", ["brass-id"] = "BrassIdPreview" }

function Screens.RequireProfile(ctx, parent)
	if ctx.data.profile then return ctx.data.profile end
	UI.Status(parent, "DataStatus", ctx.tr(ctx.data.profileState or "Loading"),
		if ctx.data.profileState == "Unavailable" then "Error" else "Loading", 42)
end

local function setBounds(obj, x, y, w, h)
	obj.Position = UDim2.fromOffset(x, y)
	obj.Size = UDim2.new(1, w, 0, h)
end

local function caption(parent, name, text)
	return UI.Label(parent, name, text:upper(), 12, T.muted, T.heading, 19)
end

local function itemCategory(ctx, category)
	return ctx.tr(if category == "EmployeeID" then "Employee ID" else category)
end

local function count(dictionary)
	local result = 0
	for _, value in dictionary do if value then result += 1 end end
	return result
end

function Screens.Profile(ctx, parent)
	local p = Screens.RequireProfile(ctx, parent)
	if not p then return end
	local portrait, details = UI.Split(parent, "PersonnelRecord", .30, ctx.narrow)
	local portraitHeight = if ctx.compact then 180 elseif ctx.narrow then 192 else 298
	local stage = Avatar.Character(portrait, ctx, portraitHeight, false)
	local insignia, nextRank = rankSigns[1], nil
	for i, rank in Definitions.Ranks do
		if p.TotalEXP < rank[1] then nextRank = rank; break end
		insignia = rankSigns[i]
	end
	UI.Icon(stage, insignia, T.amber, UDim2.fromOffset(12, 12), 32).ZIndex = 3
	local uniform = Definitions.Item(p.EquippedCosmetics.Uniform)
	local detailsCopy = if uniform then ctx.tr(uniform.name) else ctx.tr("Standard uniform")
	UI.Label(portrait, "Uniform", detailsCopy, 13, T.muted, T.body, 21)

	local usable = ctx.layout.contentWidth
	local cardWidth = math.min(288, math.floor(if ctx.narrow then usable - 16 else usable * .399 - 24))
	local cardHeight = math.floor(cardWidth / 1.65)
	local credentialFraction = math.clamp((cardWidth + 12) / math.max(1, usable * .70 - 8), .39, .58)
	local credential, progress = UI.Split(details, "CredentialAndGrade", credentialFraction, ctx.narrow)
	local id = UI.Create("Frame", credential, "EmployeeCard", {
		Size = UDim2.fromOffset(cardWidth, cardHeight), BorderSizePixel = 0, BackgroundColor3 = T.paper, ClipsDescendants = true,
	})
	UI.Create("UIAspectRatioConstraint", id, "CardProportion", { AspectRatio = 1.65 })
	UI.Image(id, "CredentialStock", "LaminatedStock", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageTransparency = .29,
	})
	local thumbnail = math.min(54, math.floor(cardWidth / 4))
	local face = UI.Avatar(id, ctx.userId, thumbnail)
	face.Position = UDim2.fromOffset(12, math.floor(cardHeight * .35))
	local label = UI.Label(id, "CredentialTitle", "NØX EXPRESS  /  " .. ctx.tr("Employee ID"):upper(), 11, T.paperInk, T.heading, 16)
	setBounds(label, 12, 8, -24, 16)
	local name = UI.Label(id, "EmployeeName", Players.LocalPlayer.DisplayName, if cardWidth < 230 then 20 else 25, T.paperInk, T.display, 32)
	local textX = 20 + thumbnail
	setBounds(name, textX, math.floor(cardHeight * .20), -textX - 10, 30)
	name.TextWrapped, name.TextTruncate = false, Enum.TextTruncate.AtEnd
	local identification = if ctx.userId > 0 then tostring(ctx.userId) else "—"
	setBounds(UI.Label(id, "EmployeeIdentification", identification, 11, T.paperInk, T.mono), textX, math.floor(cardHeight * .20) + 32, -textX - 8, 16)
	setBounds(UI.Label(id, "RankName", p.Rank, 13, T.paperInk, T.heading), textX, math.floor(cardHeight * .20) + 48, -textX - 8, 24)
	setBounds(UI.Label(id, "EmploymentStatus", ctx.tr("Active employee"), 11, T.paperInk, T.body), 12, cardHeight - 22, -24, 17)
	caption(progress, "Promotion", ctx.tr("Rank progress"))
	UI.Label(progress, "LevelAndExp", string.format("%s %d    %d EXP", ctx.tr("Level"), p.Level, p.TotalEXP), 18, T.text, T.heading, 30)
	local xp = UI.Progress(progress, (p.TotalEXP % 250) / 250)
	xp.Size = UDim2.new(1, 0, 0, 4)
	if nextRank then
		UI.Label(progress, "NextRank", string.format("%s\n%s  ·  %d EXP", ctx.tr("Next rank"), nextRank[2], nextRank[1] - p.TotalEXP),
			13, T.muted, T.body, 39)
	end
	local ledgers = UI.Create("Frame", details, "LeadStats", { Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1 })
	UI.List(ledgers, 8, true)
	for index, metric in { { p.TotalDeliveries, "Successful deliveries" }, { p.CompletedShifts, "Completed shifts" }, { p.PerfectShifts, "Perfect shifts" } } do
		local column = UI.Create("Frame", ledgers, "Metric" .. index, {
			Size = UDim2.new(1 / 3, -6, 1, 0), LayoutOrder = index, BackgroundTransparency = 1,
		})
		local amount = UI.Label(column, "Value", tostring(metric[1]), 31, if index == 1 then T.amber else T.text, T.display, 35)
		amount.Size = UDim2.fromScale(1, .57)
		local purpose = UI.Label(column, "MetricName", ctx.tr(metric[2]), 12, T.muted, T.body, 26)
		purpose.Position = UDim2.fromOffset(0, 35)
	end
	UI.Divider(details)
	caption(details, "OtherMetrics", ctx.tr("Shift record"))
	local ledgersLeft, ledgersRight = UI.Split(details, "SecondaryMetrics", .52, usable < 310)
	for index, row in {
		{ "Failed shifts", p.FailedShifts }, { "Rules violated", p.RulesViolated }, { "Unique anomalies", count(p.UniqueAnomalies) },
		{ "Evidence collected", count(p.EvidenceInventory) }, { "Playtime", math.floor(p.Playtime / 60) .. " min" },
	} do
		local column = if index <= 3 then ledgersLeft else ledgersRight
		local line = UI.Create("Frame", column, row[1], { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 })
		local text = UI.Label(line, "MetricName", ctx.tr(row[1]), 12, T.muted, T.body, 24)
		text.Size = UDim2.new(.72, 0, 1, 0)
		local value = UI.Label(line, "MetricValue", tostring(row[2]), 14, T.text, T.mono, 24)
		value.Position, value.Size, value.TextXAlignment = UDim2.fromScale(.72, 0), UDim2.fromScale(.28, 1), Enum.TextXAlignment.Right
		local rule = UI.Divider(line)
		rule.Position = UDim2.new(0, 0, 1, -1)
	end
	if p.UnlockedAchievements["first-shift"] then
		local award = UI.Status(ledgersRight, "Achievement", ctx.tr("First shift completed"), "Success", 30)
		UI.Icon(award, "BadgeFirstShift", T.amber, UDim2.new(1, -29, 0, 5), 20)
	end
	caption(details, "CampaignClearance", ctx.tr("Chapter clearance"))
	for index, chapter in Config.Chapters do
		local completed = p.CompletedChapters[chapter.id]
		if chapter.available or completed then
			local tile = UI.Create("Frame", details, "Chapter" .. index, {
				Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1,
			})
			UI.Image(tile, chapterArt[index], "Artwork", {
				Size = UDim2.fromOffset(112, 64), ScaleType = Enum.ScaleType.Crop, BackgroundTransparency = 1,
			})
			setBounds(UI.Label(tile, "Name", chapter.name, 15, T.text, T.heading), 128, 9, -128, 23)
			setBounds(UI.Label(tile, "Clearance", ctx.tr(if completed then "Completed" else "Available"),
				12, if completed then T.success else T.muted, T.body), 128, 35, -128, 22)
		end
	end
end

local function productVisual(parent, item, height)
	local preview = UI.Create("Frame", parent, "ItemVisual", {
		Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = T.inset, BorderSizePixel = 0,
	})
	local art = UI.Image(preview, productArt[item.id], "BlenderRender", {
		Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit, BackgroundTransparency = 1,
	})
	if not art then
		UI.Icon(preview, if item.category == "Uniform" then "Uniform" else "Profile", Color3.fromHex(item.color),
			UDim2.new(.5, -22, .5, -22), 44)
	end
	return preview
end

function Screens.Shop(ctx, parent, locker)
	local p = Screens.RequireProfile(ctx, parent)
	if not p then return end
	local entries = { { "All", ctx.tr("All") }, { "Uniform", ctx.tr("Uniform") }, { "EmployeeID", ctx.tr("Employee ID") } }
	local split = if locker then .42 else .60
	local inventory, details = UI.Split(parent, if locker then "LockerContent" else "SupplyCatalog", split, ctx.narrow)
	UI.Tabs(if locker then details else inventory, "Category", entries, ctx.cosmetics, function(value) ctx.cosmetics = value; ctx.redraw() end)
	if locker then
		Avatar.Character(inventory, ctx, if ctx.compact then 190 else 294, true)
		local assigned = UI.Stack(inventory, "EquippedItems", nil, 4, T.panel)
		UI.Pad(assigned, 12, 8)
		caption(assigned, "EquippedHeading", ctx.tr("Equipped items"))
		for _, entry in { { "Uniform", "Uniform" }, { "EmployeeID", "Employee ID" } } do
			local equipped = Definitions.Item(p.EquippedCosmetics[entry[1]])
			UI.Label(assigned, "Slot" .. entry[1], ctx.tr(entry[2]) .. "  /  " .. (if equipped then ctx.tr(equipped.name) else "—"),
				14, if equipped then T.text else T.muted, T.body, 31)
		end
		if next(p.EquippedCosmetics) then
			local reset = UI.Button(assigned, "ResetAppearance", ctx.tr("Reset appearance"), function()
				ctx.confirm("Reset appearance", ctx.tr("Remove equipped cosmetics?"), function() ctx.send("ResetAppearance") end)
			end, "Quiet")
			reset.Size = UDim2.fromOffset(168, 44)
		end
	else
		UI.Label(inventory, "CreditBalance", tostring(p.Credits) .. "  NØX CREDIT", 15, T.amber, T.mono, 26)
	end
	local shown = {}
	for _, item in Definitions.Cosmetics do
		if (not locker or p.OwnedCosmetics[item.id]) and (ctx.cosmetics == "All" or ctx.cosmetics == item.category) then table.insert(shown, item) end
	end
	local selectedKey = if locker then "lockerSelection" else "storeSelection"
	local selected = shown[1]
	for _, item in shown do if item.id == ctx[selectedKey] then selected = item; break end end
	if #shown == 0 then
		local empty = UI.Stack(details, "EmptyInventory", nil, 8, T.panel)
		UI.Pad(empty, 16, 16)
		local copy = UI.Label(empty, "EmptyTitle", ctx.tr(if ctx.cosmetics == "All" then "Locker is empty" else "No cosmetics in this category."),
			17, T.text, T.heading, 36)
		UI.Icon(copy, "Locker", T.muted, UDim2.fromOffset(5, 7), 22)
		UI.Create("UIPadding", copy, "GlyphGutter", { PaddingLeft = UDim.new(0, 36) })
		UI.Label(empty, "EarningNote", ctx.tr("Use delivery credits in Supplies."), 14, T.muted, T.body, 34)
		local browse = UI.Button(empty, "BrowseSupplies", ctx.tr("Browse supplies"), function() ctx.open("Shop") end, "Quiet")
		browse.Size = UDim2.fromOffset(160, 44)
	else
		local cardArea = ctx.layout.contentWidth * (if ctx.narrow then 1 elseif locker then 1 - split else split) - 20
		local columns = if cardArea >= 494 then 3 else 2
		local cellWidth = math.clamp(math.floor((cardArea - (columns - 1) * 8) / columns), 104, 198)
		local artHeight = math.floor(cellWidth * .61)
		local cellHeight = artHeight + 54
		local grid = UI.Create("Frame", if locker then details else inventory, "CatalogItems", {
			Size = UDim2.new(1, 0, 0, (cellHeight + 8) * math.ceil(#shown / columns) - 8), BackgroundTransparency = 1,
		})
		UI.Create("UIGridLayout", grid, "ProductGrid", {
			CellSize = UDim2.fromOffset(cellWidth, cellHeight), CellPadding = UDim2.fromOffset(8, 8),
			FillDirectionMaxCells = columns, SortOrder = Enum.SortOrder.LayoutOrder,
		})
		for index, item in shown do
			local card = UI.Button(grid, "Preview_" .. item.id, "", function() ctx[selectedKey] = item.id; ctx.redraw() end,
				if item == selected then "Selected" else nil)
			card.LayoutOrder = index
			productVisual(card, item, artHeight)
			local itemName = UI.Label(card, "ItemName", ctx.tr(item.name), 13, T.text, T.heading, 30)
			itemName.Position, itemName.Size = UDim2.fromOffset(8, artHeight), UDim2.new(1, -16, 0, 33)
			local owned = p.OwnedCosmetics[item.id]
			local equipped = p.EquippedCosmetics[item.category] == item.id
			local meta = if equipped then ctx.tr("Equipped") elseif owned then ctx.tr("Owned") else tostring(item.price) .. " C"
			setBounds(UI.Label(card, "ListingState", meta, 11, if equipped then T.success else T.amber, T.mono), 8, artHeight + 34, -16, 16)
		end
		local product = UI.Stack(details, "SelectedProduct", nil, 8, T.panel)
		UI.Pad(product, 12, 12)
		if not locker then
			local height = if ctx.compact then 108 else 174
			if not Avatar.Equipment(product, selected, height) then productVisual(product, selected, height) end
		end
		caption(product, "SelectedCategory", itemCategory(ctx, selected.category))
		UI.Label(product, "SelectedItem", ctx.tr(selected.name), 20, T.text, T.display, 42)
		UI.Label(product, "ItemDescription", ctx.tr(selected.description), 14, T.muted, T.body, 38)
		local button
		if locker then
			local equipped = p.EquippedCosmetics[selected.category] == selected.id
			if equipped then UI.Status(product, "Ownership", ctx.tr("Equipped"), "Success") end
			button = UI.Button(product, "EquipSelected", ctx.tr(if equipped then "Unequip" else "Equip"),
				function() ctx.send("Equip", selected.id, not equipped) end, "Primary")
		else
			local owned = p.OwnedCosmetics[selected.id]
			local missing = math.max(0, selected.price - p.Credits)
			UI.Label(product, "Price", tostring(selected.price) .. " C", 19, T.amber, T.mono, 25)
			if not owned and missing > 0 then
				UI.Status(product, "CreditShortfall", ctx.tr("Need more credits") .. "  /  " .. missing .. " C", "Warning", 35)
			end
			button = UI.Button(product, "PurchaseSelected", ctx.tr(if owned then "Owned" else "Purchase"), if owned or missing > 0 then nil else function()
				ctx.confirm("Purchase", ctx.tr(selected.name) .. "   /   " .. selected.price .. " C", function() ctx.send("Purchase", selected.id) end)
			end, "Primary")
		end
		button.Size = UDim2.fromOffset(148, 44)
	end
end

local dossiers = {
	{ "Company Documents", "Corporate Records", "Evidence" }, { "Missing Couriers", "Missing Couriers", "Profile" },
	{ "Anomaly Records", "Anomaly Reports", "CrewSignal" }, { "Monster Records", "Entity Database", "Warning" },
	{ "District Records", "District Investigations", "Map" }, { "Chapter Endings", "Chapter Endings", "Chapter" },
}

function Screens.Archive(ctx, parent)
	local p = Screens.RequireProfile(ctx, parent)
	if not p then return end
	local index, file = UI.Split(parent, "ArchiveDossier", .38, ctx.narrow)
	caption(index, "ArchiveIndex", ctx.tr("Archive index"))
	local selection = ctx.dossier or dossiers[1][1]
	local chosen = dossiers[1][2]
	for _, category in dossiers do
		local key, name, icon = table.unpack(category)
		if key == selection then chosen = name end
		local discovered, known = 0, 0
		for _, evidence in Definitions.Evidence do
			if evidence.category == key then
				known += 1
				if p.EvidenceInventory[evidence.id] then discovered += 1 end
			end
		end
		local item = UI.Button(index, key, ctx.tr(name), function() ctx.dossier = key; ctx.redraw() end,
			if key == selection then "Selected" else "Quiet", icon, 42)
		item.Caption.Size = UDim2.new(1, -74, 1, 0)
		if discovered == 0 then
			UI.Icon(item, "Lock", T.muted, UDim2.new(1, -24, .5, -8), 16)
		else
			local text = UI.Label(item, "Discoveries", string.format("%d/%d", discovered, known), 11, T.success, T.mono, 42)
			text.Position, text.Size = UDim2.new(1, -37, 0, 0), UDim2.fromOffset(35, 42)
		end
		UI.Divider(index)
	end
	local found = {}
	for _, evidence in Definitions.Evidence do
		if evidence.category == selection and p.EvidenceInventory[evidence.id] then table.insert(found, evidence) end
	end
	local case = UI.Stack(file, "CaseFile", nil, 8, T.panel)
	UI.Pad(case, 16, 16)
	local photo, notes = UI.Split(case, "CaseSummary", if ctx.narrow then .30 else .29, false)
	local cover = UI.Create("Frame", photo, "PhysicalFile", {
		Size = UDim2.new(1, 0, 0, if #found == 0 then 86 else 133), BackgroundTransparency = 1,
	})
	UI.Image(cover, if #found > 0 then "DossierEvidence" else "DossierCover", "DossierArt", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
	})
	caption(notes, "Access", ctx.tr(if #found == 0 then "Restricted file" else "Access cleared"))
	UI.Label(notes, "DossierName", ctx.tr(chosen), 19, T.text, T.display, 38)
	if #found == 0 then
		UI.Label(notes, "UnlockEvidence", ctx.tr("Collect evidence during shifts to open this file."), 13, T.muted, T.body, 44)
	end
	for _, evidence in found do
		UI.Label(case, "EvidenceName", ctx.tr(evidence.name), 16, T.text, T.heading, 28)
		UI.Label(case, "DossierText", ctx.tr(evidence.text), 14, T.muted, T.body, 72)
	end
end

return Screens
