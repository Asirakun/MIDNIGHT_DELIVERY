# Midnight Delivery: District 00

## NØX EXPRESS — Night Shift Terminal

Handoff lobby untuk melanjutkan layout, boarding, UI, pencahayaan, dan gameplay sebelum keberangkatan.

[Master Blender](blender/lobby/scenes/NOX_EXPRESS_LOBBY_MASTER.blend) · [Denah lobby](blender/lobby/renders/NOX_EXPRESS_LOBBY_BLUEPRINT.png) · [Panduan impor](docs/LOBBY_ROBLOX_IMPORT_GUIDE.md) · [Sistem lobby](docs/LOBBY_SYSTEM_DOCUMENTATION.md) · [Laporan QA lobby](docs/LOBBY_QA_REPORT.md)

## Melanjutkan lobby

1. Buka [lobby playtest lokal](roblox/import_ready/NOX_EXPRESS_NIGHT_SHIFT_PLAYTEST.rbxl) di Roblox Studio untuk memeriksa layout dan boarding. Snapshot lokal memberi titik awal untuk uji.
2. Untuk melihat lobby cloud terkini, gunakan Place ID `99651524946277` dalam experience `10781475640`. Chapter 01 yang dituju lobby memakai Place ID `73075545151364`. Pemilik experience dapat memberi akses Edit kepada kolaborator melalui Roblox.
3. Untuk mengubah script, jalankan `rojo serve roblox/lobby.project.json` dari root repo. Hubungkan plugin Rojo ke place lobby yang sesuai. Server lobby ada di [roblox/lobby/server](roblox/lobby/server), client di [roblox/lobby/client](roblox/lobby/client), dan ID place di [PlaceConfig](roblox/shared/PlaceConfig.luau).
4. Untuk build uji yang memasang source lobby saat ini, jalankan `rojo build roblox/lobby-playtest.project.json --output lobby-playtest.rbxlx`, lalu buka hasilnya di Studio.

Fokus verifikasi berikutnya adalah boarding Bay 02, empat kursi simultan, countdown, dan keberangkatan ke Chapter 01. [Panduan perpindahan place](docs/TELEPORT_SETUP.md)

Template runtime Savana merujuk ke aset Roblox. Untuk membangun ulang model donor, ambil aset dari sumber lisensinya dan ikuti [atribusi Savana](blender/lobby/vehicles/savana-metadata.json).
