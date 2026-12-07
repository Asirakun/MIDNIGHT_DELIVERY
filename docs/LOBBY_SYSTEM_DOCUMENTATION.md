# Sistem lobby Night Shift Terminal

Lobby menggunakan model `Workspace.NOXLobby` dari NightShift.2. Pengaturan bay membaca anchor dan empat kursi yang sudah ada. Courier Hall, papan status, dan prompt staf menambah interaksi pada lingkungan tersebut.

## Siklus kru

1. Masuk zona bertanda pada bay kosong. Server memberi satu kurir hak konfigurasi selama 45 detik.
2. Pilih The Loop, kapasitas 1–4, privasi, dan preferensi menunggu kru penuh. Konfirmasi membuat party. Normal adalah tingkat kesulitan yang tersedia.
3. Kurir lain yang mendekati bay menerima Join Crew. Server memeriksa kapasitas, kehadiran, status, pertemanan Roblox atau undangan dari leader saat permintaan masuk.
4. Anggota dapat menutup panel, menyatakan siap, dan membukanya kembali dari HUD. Ketika keluar dari bay, server memberi waktu lima detik untuk kembali. Countdown aktif batal saat anggota keluar dari area.
5. Setelah semua siap, leader memulai countdown 10 detik. Bila kursi kosong diizinkan, leader harus mengonfirmasi berangkat dengan jumlah yang ada. Kursi van, gerak pintu, kamera, dan gerak van digunakan pada tahap keberangkatan.
6. Kode teleport memakai sesi reservasi untuk seluruh kru. Tombol Start Shift dikunci selama Place ID belum ada atau saat bermain dalam Studio.

Privasi dan roster dikelola di server. Verifikasi pertemanan yang menunggu hasil memakai versi roster untuk mencegah penggabungan ke konfigurasi yang sudah berubah. Party Friends Only dibubarkan bila leader keluar tanpa transfer yang sudah diverifikasi. Undangan satu server memiliki masa berlaku 60 detik. Prompt undangan Roblox mengajak teman ke experience melalui SocialService. Undangan platform tidak merutekan pemain ke party di server lain.

## Pelayanan staf

- Reception dan HUD membuka profil karyawan, progress EXP, hasil shift, dan statistik. Profil yang gagal dibaca tetap berstatus Unavailable.
- Employee Supply menjual tiga kosmetik Credits. Loker menyimpan pilihan pakaian dan badge yang valid. Equip dan pembelian memerlukan kedekatan dengan terminal terkait.
- Archive membuka bukti dari profil setelah peristiwa chapter yang sah. Entri lain tetap Classified.
- Training Booth menyediakan tujuh langkah latihan dengan verifikasi segel pada manifest. API latihan tidak menulis statistik kampanye.
- Settings menyimpan bahasa, volume kanal audio, bantuan kecerahan, dan preferensi aksesibilitas. Pengaturan kontrol milik Roblox tetap tersedia di menu platform.
- Sepuluh sumber WAV asli tersedia di `art/lobby/audio`. Pemutaran memakai ID yang disetujui di `StaffConfig.AudioAssetIds`. Katalog Credits aktif. Produk premium memerlukan ID Marketplace.

## Berkas

- `roblox/lobby.project.json` menyinkronkan script ke lobby tanpa membangun ulang mesh yang sudah terpasang.
- `roblox/lobby-playtest.project.json` membangun tempat uji lokal dari model tersimpan, script, dan test harness.
- `roblox/chapter01.project.json` memasang admission, UI kedatangan, dan integrasi statistik pada source The Loop. Model Chapter 01 dan templat rute harus tersedia di place tujuan yang sama.
- `roblox/shared/PlaceConfig.luau` memuat konfigurasi bay, waktu, dan ID place. Target kapasitas lobby adalah 24 pemain. Atur batas tersebut di pengaturan experience saat membuat versi uji privat.
- `roblox/shared/Profiles.luau` menangani migrasi, UpdateAsync, klaim sesi, pelepasan, autosave, dan transaksi hasil yang idempotent. Adapter Studio memakai data in-memory per sesi.
- `roblox/lobby/server/LobbyController.luau` menyatukan registry, presence, party, panel status, staf, profil, serta transport. `PartyService` dan `TeleportCoordinator` diuji tanpa jaringan.

[Panduan teleport](TELEPORT_SETUP.md) · [Papan rekor](LEADERBOARD_SYSTEM.md) · [Desain UI](UI_DESIGN_SYSTEM.md) · [Hasil QA](LOBBY_QA_REPORT.md)
