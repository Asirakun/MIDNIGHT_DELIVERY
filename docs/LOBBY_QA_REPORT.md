# QA Night Shift Terminal

## Pemeriksaan otomatis

Roblox Studio menjalankan 22 tes dan seluruhnya lolos. Tes meliputi hak konfigurasi bay, penolakan permintaan bersamaan, batas empat anggota, empat bay independen, mutasi roster, privasi, undangan kedaluwarsa, countdown, dan pemimpin baru setelah pemimpin keluar. Tes transport memakai adapter lokal untuk tujuan kosong, kegagalan parsial, batas retry, dan penggunaan reservasi yang sama. Tes data memeriksa transaksi hadiah ganda, migrasi profil, validasi sesi chapter, urutan Top 50, dan penggunaan snapshot saat backend gagal.

## Playtest Roblox Studio

- Desktop. Avatar R15 mencapai zona Bay 01 dan menerima konfigurasi otomatis. Klik konfirmasi membuat kru. Permintaan siap mengubah status layar bay menjadi READY. Tombol keberangkatan terkunci ketika Place ID Chapter 01 kosong. Menutup modal mempertahankan anggota dan menampilkan ringkasan kru.
- Dua klien Studio. Dua avatar R15 bersaing atas konfigurasi satu bay. Server menolak pembuat kedua, menerima gabung terkonfirmasi, memperbarui readiness, dan mempertahankan anggota saat pemimpin keluar.
- Kapasitas empat pemain dan penolakan pemain kelima lolos di pengujian otomatis. Pada percobaan lima klien dan penambahan klien bertahap, Studio berhenti di dua klien yang muncul; percobaan lanjutan undangan privat tidak berhasil membuka klien. Pengujian fisik empat avatar bersamaan belum terverifikasi.
- iPhone 17 Pro dalam mode portrait. Viewport 401×778 menampilkan panel 353×569. Pemeriksaan visual menunjukkan pilihan kapasitas, privasi, dan tombol konfirmasi dapat terlihat tanpa menabrak kontrol gerak. Permintaan server dari klien simulator berhasil membuat kru dan memperbarui HUD. Injeksi klik simulator tidak memicu Activated, sehingga klik sentuh pada perangkat asli belum terverifikasi. Studio dikembalikan ke viewport desktop.
- Binding gamepad Button B tersedia pada klien. Pengujian melalui controller fisik masih tertunda.
- Pratinjau fisik keberangkatan di Studio menempatkan satu avatar di kursi, menggeser van 35,21 studs, dan mengangkat panel pintu 4,5 studs. Fungsi pemulihan mengembalikan aset dan melepas kursi. Pratinjau ini berhenti sebelum teleport.
- Pilihan bahasa Indonesia berhasil diterapkan pada data profil selama sesi. Training Booth menolak segel persegi untuk NX-012, menerima segel segitiga, dan menyelesaikan tujuh langkah tanpa menambah jumlah pengiriman atau Credits.

## Aset dan batas pengujian

- Master, blockout, dan asset library lobby berhasil dibuka kembali di Blender 4.5.17. Sampel FBX kalibrasi, collider, reception, Bay 04, dan van juga berhasil dibuka. Kubus referensi tetap 2,8 m per sisi pada 0,28 m per stud.
- Courier Hall ditambahkan di Reception Hall. Pemeriksaan bounding box frame tidak menemukan tabrakan dengan geometri lama. Pathfinding dari area spawn ke terminal rekor berhasil tanpa lompatan. Papan global menampilkan keadaan kosong di Studio dan podium memakai mannequin netral. Pemeriksaan model menemukan empat panel bay, 16 kursi, dan 68 lampu serta nol Part bermaterial Neon.
- Studio memakai data profil in-memory. Persistensi cloud, ranking dengan data produksi, dan avatar podium berperingkat nyata memerlukan lingkungan uji privat. The Loop belum memiliki Place ID. Roblox tidak menjalankan teleport lintas place dari Studio.
- Ikon 28 PNG RGBA dan 10 sumber WAV lolos pemeriksaan format. Audio yang dihasilkan tersedia sebagai sumber lokal dan belum memiliki ID aset Roblox.

[Konfigurasi desktop](../art/lobby/qa/room-configuration-desktop.jpg) · [Konfigurasi ponsel](../art/lobby/qa/room-configuration-mobile.jpg) · [Courier Hall](../art/lobby/qa/courier-hall.jpg) · [Sistem lobby](LOBBY_SYSTEM_DOCUMENTATION.md) · [Konfigurasi teleport](TELEPORT_SETUP.md)
