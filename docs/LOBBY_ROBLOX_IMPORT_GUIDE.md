tap# NØX EXPRESS — Panduan impor ke Roblox Studio

## Membuka lingkungan lobby

- [Place playtest lokal](../roblox/import_ready/NOX_EXPRESS_NIGHT_SHIFT_PLAYTEST.rbxl) memuat model, pencahayaan, dan script boarding. Buka file di Studio lalu gunakan **Play** untuk mencoba zona masuk bay dan panel van.
- `roblox/import_ready/NOX_EXPRESS_NIGHT_SHIFT_TERMINAL.rbxm` berisi model native dari Studio. Masukkan ke `Workspace` di Start Place melalui **Insert from File** dan gunakan satu model bernama `NOXLobby`. Di Studio yang dipakai untuk pemeriksaan, model ini sudah terpasang sebagai `Workspace.NOXLobby`.
- `blender/lobby/scenes/NOX_EXPRESS_LOBBY_MASTER.blend` adalah sumber mesh, pencahayaan, layout, dan material. `blender/lobby/exports` berisi kelompok FBX modular untuk pemasangan versi mesh. Gunakan `19_EXPORT.fbx` terlebih dahulu untuk mengukur kubus kalibrasi. Sisi 2,8 m pada FBX harus menjadi 10 studs di Studio. Masukkan kelompok arsitektur, atap, ruang staf, bay, dan kendaraan setelah skala terverifikasi. [Roblox 3D Importer](https://create.roblox.com/docs/studio/importer)
- Konversi posisi Blender `(x, y, z)` dalam meter menjadi `Vector3.new(x, z, -y) / .28` dalam studs. Gunakan origin bersama untuk FBX lingkungan. Kelompok reusable props dan van mandiri memiliki pivot lokal sesuai `placement_origin_m` di manifest.
- Terapkan gambar `BaseColor`, `Normal` dan `Roughness` pada `SurfaceAppearance` untuk mesh yang memakai material yang tersedia di `blender/lobby/textures`. File Blender memakai material prosedural. FBX tidak menyertakan pengaturan node Blender atau menghubungkan gambar hasil bake secara otomatis. Peta District 00 tersedia sebagai gambar terkemas pada material di ruang kontrol.
- Gunakan struktur dari `16_COLLISION.fbx` untuk lantai, dinding dan ambang pintu. Pertahankan collider terpisah dari permukaan visual. Uji ulang tabrakan setiap bukaan setelah mengganti model native dengan MeshParts.
- Model `.rbxm` membawa lampu di `PracticalLighting`. Pengaturan global untuk NightShift.2 adalah `ClockTime = 20.3`, `Brightness = 2.25`, `Ambient = (145, 137, 131)`, `OutdoorAmbient = (123, 133, 149)`, `EnvironmentDiffuseScale = .50` dan `EnvironmentSpecularScale = .38`.

## Pemetaan gameplay

| Sumber | Pemetaan di Roblox Studio |
| --- | --- |
| `ANCHOR_PlayerSpawn_01..04` | Empat `SpawnLocation` di reception sudah tersedia pada model native. |
| `ANCHOR_ReceptionNPC`, `ANCHOR_ReceptionTerminal` | Gunakan sebagai transform untuk NPC dan area interaksi registration. |
| `ANCHOR_Bay##_JoinZone`, `ANCHOR_Bay##_Terminal` | Zona masuk dipantau oleh server yang mengisi empat kursi pada masing-masing bay. Anchor terminal tetap tersedia untuk interaksi lanjutan. |
| `SCREEN_*` | Pasang `SurfaceGui` pada muka panel yang menghadap pemain. Uji orientasinya setelah impor mesh. Simpan status chapter, party dan countdown sebagai UI dinamis. |
| `MOV_Bay##_OverheadDoor` | Kelompokkan panel menjadi Model yang bergerak. Gunakan pivot dasar panel lalu pindah di antara anchor `DoorClosed` dan `DoorOpen`. Rel dan motor tetap pada struktur. |
| `DriverSeat` dan tiga `PassengerSeat` per bay | Model native memakai empat `Seat` pada setiap bay. Setelah mengganti bodi van, cocokkan posisi seat dengan bantalan, periksa jarak kepala R15, dan setel anchor kamera masuk. |
| `DepartureCamera`, `VanSpawn` dan `DepartureExit` | Ikat ke kamera cutscene, posisi van, dan waypoint. Posisi serta urutan jalur ada di metadata departure. |
| `ANCHOR_ReturnFromChapter` | Gunakan untuk menempatkan pemain kembali di reception. |

Data sumber ada di [manifest aset](../blender/lobby/metadata/lobby_asset_manifest.json), [anchor](../blender/lobby/metadata/lobby_gameplay_anchors.json), [screen](../blender/lobby/metadata/lobby_screen_surfaces.json), dan [departure](../blender/lobby/metadata/lobby_departure_sequence.json). Kode boarding dan pilihan tujuan berada di `roblox/lobby`. Daftar chapter ada di `roblox/shared/PlaceConfig.luau`. Kontrol kendaraan dan perpindahan ke place chapter mengikuti integrasi gameplay.

## Menjalankan pipeline Blender

Jalankan dari root proyek dengan Blender 4.5 LTS. Untuk Windows, gunakan path lengkap `blender.exe` jika Blender belum ada di PATH. Opsi `--checkpoints` menyimpan file antara untuk tahapan produksi. Pilih `--device CPU` untuk mesin tanpa GPU yang sesuai.

```powershell
blender --background --factory-startup --python-exit-code 1 --python blender/lobby/scripts/main.py -- --checkpoints build/lobby-checkpoints
blender --background --factory-startup --python-exit-code 1 --python blender/lobby/scripts/bake_lobby.py
$master = 'blender/lobby/scenes/NOX_EXPRESS_LOBBY_MASTER.blend'
blender --background $master --python-exit-code 1 --python blender/lobby/scripts/lobby_validation.py
blender --background $master --python-exit-code 1 --python blender/lobby/scripts/export_lobby.py
blender --background $master --python-exit-code 1 --python blender/lobby/scripts/render_lobby.py -- --device OPTIX --width 1920 --samples 18
```
