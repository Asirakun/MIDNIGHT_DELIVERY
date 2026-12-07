# Laporan kualitas Night Shift Terminal

## NightShift.2

- Jalur melintang dari dispatch ke Bay 01 dan Bay 04 bertambah dari 2,5 m menjadi 4,15 m, sekitar 14,8 studs. Bukaan kedua pintu pejalan kaki bertambah dari 6 m menjadi 7,4 m, sekitar 26,4 studs. Audit Blender menjalankan 204 sinar pada 17 jalur dengan 0 hambatan. Pathfinding Studio dengan radius agen 3,4 studs menemukan rute ke kedua bay tanpa lompatan.
- Studio memakai 61 lampu, bertambah dari 43. Lampu plafon menerangi jalur melintang dan setiap kabin. Pemeriksaan material Studio menemukan 0 Part Neon. Delapan belas render Blender diperbarui. Master revisi berisi 587 objek, 144 mesh unik, 52.790 segitiga unik, dan 133.778 segitiga dengan instans.
- Model Studio memiliki 73 anchor dan 16 `Seat`, empat per bay. Uji satu avatar R15 mengonfirmasi boarding otomatis di Bay 01 dan Bay 04. Di Bay 01, tombol The Loop berfungsi selama countdown berjalan. Saat mencapai nol, pilihan terkunci dengan avatar masih duduk. Di Bay 04, tombol keluar melepas kursi, mengembalikan kamera biasa, dan memindahkan avatar 10,5 studs ke arah lorong dari pusat zona boarding.
- Van yang diuji adalah aset proyek. Pemeriksaan posisi kursi dan framing perlu diulang setelah memasang mesh Sketchfab. Pengujian ini mencakup satu klien. Keberangkatan, perpindahan ke place chapter dan performa mobile masih menunggu pengujian.

## Baseline NightShift.1

| Metrik | Hasil |
| --- | --- |
| Jejak bangunan | 240 × 180 studs atau 67,2 × 50,4 m |
| Objek scene utama | 574 |
| Mesh unik | 144 |
| Segitiga | 52.634 pada mesh unik, 133.622 dengan instans |
| Material terpakai | 26 |
| Bake | 24 PNG pada delapan set material, sekitar 8,48 MiB |
| Master / blockout / library | 3,13 / 0,13 / 0,17 MiB |
| Ekspor FBX | 32 file modular, sekitar 3,59 MiB |
| Render PNG | 18 gambar, sekitar 41,46 MiB |
| Anchor / permukaan layar | 69 / 15 |
| Collider Blender | 10 mesh struktural |

### Hasil pemeriksaan

- Master, blockout, dan asset library dibuka ulang di Blender 4.5.17. Model FBX reception, Bay 04, van modular, collider dan kalibrasi telah diimpor ulang. Kubus kalibrasi tetap 2,8 m per sisi. Pemeriksaan master menemukan 0 gambar hilang, 0 pustaka eksternal, 0 material emisi, dan seluruh matriks berisi nilai terbatas.
- Audit ruang bebas Blender menjalankan 180 sinar pada 15 jalur dengan 0 halangan. Jalur mencakup entrance, reception ke dispatch, lima ruang staf, semua gerbang pejalan kaki bay, dan semua jalur keberangkatan. Anchor memiliki ID unik, empat posisi kursi per bay, serta dua pose tiap pintu garasi. [Hasil audit](../blender/lobby/metadata/lobby_quality.json)
- Keempat bay mendapat van, terminal dan jalur masuk sendiri. Inspeksi visual mencakup 18 render Cycles dan viewport reception Roblox. Render scene berukuran 1920 × 1080, dengan denah 1920 × 1402 agar label dan area masuk muat dalam satu gambar. Posisi serta proporsi huruf signage native disesuaikan setelah memeriksa tangkapan Studio.
- Playtest Studio berjalan dengan satu avatar R15. Avatar muncul di lantai reception, bergerak ke terminal reception, dan mencapai area kumpul Bay 03 dalam jarak 0,70 stud dari target. Pathfinding tanpa lompatan menemukan rute ke empat bay, Supply, Locker, Archive, Control, dan Training.
- `Workspace.NOXLobby` sekarang berisi build `NightShift.1`, empat `SpawnLocation`, 69 anchor, 15 permukaan layar dan 43 lampu. Pemeriksaan Studio menemukan 0 Part bermaterial Neon. Model lobby sebelumnya telah dihapus.
- Model lokal `.rbxm` dibaca kembali oleh serialisasi Studio dengan 3.090 turunan, 69 anchor, dan teks signage NØX EXPRESS. Checksum file lokal cocok dengan hasil ekspor Studio.
- SHA-256 master Chapter 01 setelah pekerjaan lobby adalah `4D956EDB397C9AC1118440CECAE62016A31C1EA0B06FAA5ADB3A0FCEEAAC67D4`, sama dengan pengukuran awal.

### Batas verifikasi dan optimasi

- Model lokal Studio memakai Parts dan lampu native. Detail permukaan, tekstur, dan beberapa elemen latar tersedia di master Blender. Verifikasi FBX dilakukan di Blender. Pemasangan MeshParts dan tekstur PBR pada Roblox, berikut kalibrasi dan collision setelah pemasangan, masih perlu diuji.
- Komposisi interior mengutamakan ruang gerak dan siluet furnitur. Bagian prop kecil dan grafis cerita seperti potret kurir masih bisa diperdalam sebelum final art pass.
- Gunakan mesh instans dan bahan bersama yang tersedia. Untuk pengujian mobile, bandingkan biaya bay yang tampil bersamaan, jumlah lampu dan biaya render bagian luar. Uji dengan empat avatar dan perangkat nyata sebelum menetapkan anggaran final.
- Pemeriksaan ini belum mencakup kendaraan bergerak, animasi pintu, matchmaking, teleport, atau performa perangkat mobile. Prototipe script party di sesi Studio dinonaktifkan selama fase desain. Tidak ada unggahan aset atau publikasi dari pekerjaan ini.
