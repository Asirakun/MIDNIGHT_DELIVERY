local Devices = {}
Devices.ModelId = 140461444836343
Devices.AudioIds = table.freeze({
	DoorKnock = 80647580596898,
	F98Switch = 73363103803482,
	ParcelLift = 109593757336340,
	R98Squelch = 74298562372140,
	R98Static = 85477937946914,
	S98Boot = 97228722515305,
	S98Match = 84147426970746,
	S98Mismatch = 129865567926702,
	S98Sweep = 115196359147220,
	S98Trigger = 78829449649735,
	S98Unreadable = 86831272512050,
})
Devices.ScanTag = "NOXScanTarget"
Devices.Scanner = {
	OFF = { "POWER OFF", "MATI" }, BOOT = { "SELF TEST", "UJI PERANGKAT" },
	READY = { "READY TO SCAN", "SIAP PINDAI" }, SEARCH = { "SEARCHING", "CARI TARGET" },
	SCAN = { "SCANNING", "MEMINDAI" }, PROCESS = { "PROCESSING", "MEMPROSES" },
	LABEL = { "PARCEL IDENTIFIED", "PAKET TERBACA" }, MATCH = { "ADDRESS MATCH", "ALAMAT COCOK" },
	MISMATCH = { "ADDRESS MISMATCH", "ALAMAT BERBEDA" }, ID = { "IDENTIFICATION READ", "IDENTITAS TERBACA" },
	AUTHORIZED = { "PERMIT VERIFIED", "IZIN TERVERIFIKASI" }, DENIED = { "PERMIT NOT VERIFIED", "IZIN TIDAK SAH" },
	UNREADABLE = { "NO READ", "TARGET TAK TERBACA" }, ERROR = { "LINK TIMEOUT", "KONEKSI HABIS" },
	INTERFERENCE = { "SIGNAL INTERFERENCE", "GANGGUAN SINYAL" },
}
Devices.Radio = {
	Briefing = { duration = 5.4, strength = 4, speaker = "HAYES", line = {
		"Courier, take NX-001 to House 404. Match the triangle and verify the permit before handing it over.",
		"Kurir, bawa NX-001 ke House 404. Cocokkan segitiga dan periksa izin sebelum serah terima.",
	} },
	RadioCollision = { duration = 4.2, strength = 2, speaker = "DISPATCH", line = {
		"Hold your position. Do not use the diversion until I confirm the route.",
		"Tetap di tempat. Jangan pakai jalur pengalihan sebelum saya konfirmasi.",
	} },
	ReceiverWarning = { duration = 3.4, strength = 3, speaker = "HAYES", line = {
		"Keep the parcel. Return to your vehicle and read the handbook.",
		"Simpan paketnya. Kembali ke van dan baca buku panduan.",
	} },
	HouseDiversion = { duration = 4.4, strength = 4, speaker = "DISPATCH", line = {
		"Dispatch to courier. If the plate says 404, leave the parcel. I have the paperwork here.",
		"Dispatch ke kurir. Kalau nomornya 404, tinggalkan paket. Berkasnya ada pada saya.",
	} },
	PICKUP = { duration = 3.1, strength = 4, speaker = "HAYES", line = { "Collect NX-001 from the rear rack.", "Ambil NX-001 dari rak belakang." } },
	SCAN = { duration = 3.2, strength = 4, speaker = "HAYES", line = { "Aim the scanner at the parcel label.", "Arahkan scanner ke label paket." } },
	DELIVER = { duration = 4.1, strength = 4, speaker = "HAYES", line = { "Look for house 404 with the triangle. Verify the permit and recipient ID.", "Cari 404 dengan segitiga. Periksa izin dan identitas penerima." } },
	EXTRACTION = { duration = 3.7, strength = 4, speaker = "HAYES", line = { "Follow the verified route to gate AX.", "Ikuti jalur terverifikasi menuju gerbang AX." } },
}

function Devices.Language(player)
	local value = player:GetAttribute("NOXLanguage")
	return if value == "id" or (value ~= "en" and game:GetService("LocalizationService").RobloxLocaleId:sub(1, 2) == "id") then 2 else 1
end

return Devices
