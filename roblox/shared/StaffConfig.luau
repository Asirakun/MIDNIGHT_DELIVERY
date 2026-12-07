local Staff = {}

Staff.Ranks = {
	{ 0, "Rookie Courier" }, { 500, "Night Courier" }, { 1600, "Senior Courier" },
	{ 3500, "District Specialist" }, { 7200, "Reality Agent" }, { 13000, "Black Division" },
}
Staff.Categories = {
	{ id = "deliveries", name = "Top Couriers", field = "TotalDeliveries", store = "NOX_LifetimeDeliveries_v1" },
	{ id = "shifts", name = "Shift Veterans", field = "CompletedShifts", store = "NOX_CompletedShifts_v1" },
	{ id = "perfect", name = "Perfect Crew", field = "PerfectShifts", store = "NOX_PerfectShifts_v1" },
}
Staff.Cosmetics = {
	{ id = "amber-crew", name = "Amber Dispatch Armband", category = "Uniform", description = "Woven dispatch band in safety amber.", price = 60, color = "FFB45B" },
	{ id = "slate-crew", name = "Night Operations Armband", category = "Uniform", description = "A muted blue band for the late shift.", price = 90, color = "65BAC7" },
	{ id = "brass-id", name = "Brass Employee ID", category = "EmployeeID", description = "Brass-colored employee badge.", price = 40, color = "BC956B" },
}
Staff.Evidence = {
	{ id = "404-manifest", name = "House 404 delivery manifest", category = "District Records",
		text = "Route A. House 404. Verify both the number and the triangle on the dispatch manifest. A matching number alone is insufficient." },
}
Staff.Settings = {
	language = "auto", music = .65, effects = .8, radio = .8, ui = .65, brightness = 0,
	subtitles = true, reducedMotion = false, reducedShake = false, reducedFlashing = false,
	graphics = "High",
	fov = .4, mouseLook = .5, touchLook = .5, padLook = .5,
	cameraBob = .35, cameraShake = .35, viewmodelSway = .45,
}
-- Populate after the original WAV sources have been uploaded with approval.
Staff.AudioAssetIds = table.freeze({
	Warehouse = 0, Conveyor = 0, Radio = 0, Terminal = 0, Confirm = 0,
	Error = 0, Ready = 0, Invite = 0, Departure = 0, Engine = 0,
})
Staff.Sections = {
	{ id = "Profile", label = "Profile", anchor = "ReceptionTerminal", icon = "Profile" },
	{ id = "Locker", label = "Locker", anchor = "LockerInteraction", icon = "Locker" },
	{ id = "Shop", label = "Supplies", anchor = "ShopInteraction", icon = "Shop" },
	{ id = "Archive", label = "Archive", anchor = "EvidenceInteraction", icon = "Evidence" },
	{ id = "Settings", label = "Settings", icon = "Settings" },
	{ id = "Leaderboard", label = "Records", icon = "Trophy" },
}
Staff.Training = {
	{ "Read address NX-012", "Baca alamat NX-012", "Map" },
	{ "Pick up the practice parcel", "Ambil paket latihan", "Package" },
	{ "Scan the label", "Pindai label", "Scanner" },
	{ "Verify number and seal", "Periksa nomor dan segel", "Ready" },
	{ "Knock at House 12", "Ketuk pintu House 12", "Home" },
	{ "Read the handbook", "Baca buku panduan", "Handbook" },
	{ "Check in on the radio", "Lapor lewat radio", "Radio" },
}

function Staff.Rank(exp)
	local rank = Staff.Ranks[1][2]
	for _, entry in Staff.Ranks do
		if exp < entry[1] then break end
		rank = entry[2]
	end
	return rank
end

function Staff.Level(exp)
	return math.floor(exp / 250) + 1
end

function Staff.Item(id)
	for _, item in Staff.Cosmetics do
		if item.id == id then return item end
	end
end

return Staff
