# Koneksi Night Shift Terminal ke The Loop

Lobby adalah Place ID `99651524946277` dan Chapter 01 adalah Place ID `73075545151364` dalam experience privat `10781475640`. `roblox/shared/PlaceConfig.luau` mencatat kedua ID. Publikasi konfigurasi lobby dan pengujian perpindahan aktual dicatat di [status proyek](PROGRESS.md).

1. Setelah pemilik menyetujui setup cloud, buat place Chapter 01 di experience yang sama dan pasang model map beserta templat state yang sudah ada.
2. Isi ID place yang sebenarnya pada `roblox/shared/PlaceConfig.luau`, sinkronkan `roblox/lobby.project.json` ke lobby dan `roblox/chapter01.project.json` ke Chapter 01.
3. Uji dengan versi privat yang sudah dipublikasikan untuk tim. Jalankan kedua place pada experience yang sama sehingga namespace MemoryStore, profil, dan indeks rekor dapat dibagi.
4. Uji satu sampai empat anggota, termasuk kegagalan salah satu anggota, pengulangan ke reservasi yang sama, keterlambatan, dan kepulangan dari chapter.

Server lobby membuat GUID sesi dan tujuan reservasi, menulis roster serta metadata ke MemoryStore, lalu memanggil TeleportAsync. Setiap retry memakai tujuan yang sama. TeleportData hanya membawa referensi sesi. Chapter memeriksa source place, source experience, private server, job, keanggotaan, dan masa berlaku melalui adapter admission. Jika rekan tidak tiba dalam 45 detik, pemimpin dari kru yang tiba dapat melanjutkan atau setiap pemain dapat kembali ke lobby.

Perpindahan aktual memerlukan runtime Roblox yang dipublikasikan. Mode Studio mengisolasi data pemain dan adapter pengujian menguji alur transport tanpa memanggil layanan teleport produksi. [TeleportService](https://create.roblox.com/docs/reference/engine/classes/TeleportService) · [TeleportOptions](https://create.roblox.com/docs/reference/engine/classes/TeleportOptions) · [MemoryStore hash maps](https://create.roblox.com/docs/cloud-services/memory-stores/hash-map)

`Admission` memakai `ForcePublicServer` untuk satu kurir. Teleport kru memakai matchmaking place lobby tanpa ID reservasi. Kesalahan inisialisasi dan batas waktu menampilkan tombol ulang. Jika penyimpanan gagal dahulu, `REWARD_ERROR` menawarkan penyimpanan ulang dengan ID transaksi shift yang sama sebelum mengirim kru pulang. Uji Roblox Player privat masih diperlukan.
