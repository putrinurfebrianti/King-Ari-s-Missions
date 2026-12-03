# Mode Peta 2D - Tenjo Island

Mode peta ini terintegrasi ke proyek utama **King Ari's Missions** dan memakai aset
serta scene dari folder ini. Gameplay 3D yang sudah ada tetap tersedia.

## Menjalankan mode peta

1. Buka proyek utama lewat `project.godot` di folder root.
2. Jalankan game dan pilih **JELAJAHI PETA 2D** di menu utama.
3. Tekan **Enter** untuk briefing, lalu **Enter** lagi untuk mulai misi.
4. Tekan **M** atau **Esc** pada menu peta untuk kembali ke menu utama.

Peta PNG diskalakan ke ruang dunia yang dipakai oleh `map_data.gd`. Lapisan
`assets/map/road_overlay.png` menandai jalur dengan aspal, marka putus-putus, dan
trotoar seperti contoh. Terrain mask `assets/map/terrain_mask.png` mencocokkan
jalur aspal tersebut: mobil melaju normal di jalan, melambat di luar jalan, dan
tidak dapat menyeberangi air. Titik spawn diletakkan di jalur keluar SPPG.

## Kontrol

| Tombol | Fungsi |
|---|---|
| W / Panah atas | Gas |
| S / Panah bawah | Rem, lalu mundur |
| A D / Panah kiri kanan | Belok |
| Spasi | Rem tangan |
| **Tahan E** | Muat MBG, serahkan ke guru, isi bensin, perbaiki jalan |
| P / Esc | Jeda |
| R | Ulang level |
| F3 | Mode debug (lihat peta terrain + koordinat mobil) |
| Menu: 1 2 3, T, panah kiri kanan | Pilih pengawal, season, level |

## Peta dan interaksi

Marker SPPG, sekolah, SPBU, dan hambatan dibuat dari koordinat di `scripts/map_data.gd`.
Sesuaikan koordinatnya bila posisi marker belum pas dengan bangunan pada gambar.
Koordinat memakai ruang dunia 2576 x 1438; PNG yang berukuran 1672 x 941 diskalakan
ke ruang itu saat game berjalan. Tekan F3 untuk melihat overlay mask dan posisi mobil.

## Rencana pemetaan gambar -> GDD

| Area di gambar | Fungsi di game |
|---|---|
| Western Region + SPPG Central Kitchen | Titik awal, ambil MBG (GDD 1.2, 4.1) |
| Transit Oriented (sekolah) | 9 sekolah tujuan, level 1 memakai 5 (GDD 4.2) |
| Tenjo Station + rel + Pasar Tenaga | Dua jalan utama utara dan selatan rel (GDD 4.2) |
| Jalan permukiman dan gang | Jalan alternatif (GDD 5.6) |
| Royal Palace of King Ari | Bangunan solid, tidak bisa ditembus |
| Southern Region (rawa, jembatan kayu) | Area jelajah, jalan tanah melambat |
| Ikon bensin oranye | 4 SPBU (GDD 5.4) |
| Jalan aspal | Kecepatan normal |
| Rumput dan tanah | Kendaraan melambat |
| Laut, danau, dan sungai | Tidak bisa dilewati |

## Sistem GDD yang sudah jalan

- **Mission**: muat MBG di SPPG, antar ke semua sekolah, upah 5 koin per sekolah (GDD 11.2).
- **Time limit**: countdown per level (Level 1 = 05:00).
- **Fuel**: 40 liter, 1 liter = 8 km, mengurangi saat jalan, isi di SPBU pakai koin (GDD 5.4, 10.2).
- **Food Condition**: mulai 100%, turun karena benturan dan lubang. 80+ baik, 50-79 menurun, 1-49 buruk, 0 gagal (GDD 5.2).
- **Route Decision (GDD 5.6)**: demo menutup jalan -> tunggu sampai bubar, cari jalan lain, atau perbaiki lubang.
- **Road Problem (GDD 5.7)**: demonstrasi, jalan berlubang, kemacetan.
- **Season**: Musim Kemarau dan Musim Hujan (pilih di menu, tombol T). Hujan membuat setir lebih licin dan layar lebih gelap.
- **Mini-map (GDD 5.5)**: posisi pemain, SPPG, sekolah, SPBU, hambatan.
- **Level 1-3** (GDD 12.2-12.3): jumlah sekolah dan tantangan bertambah.
- **Reward**: koin dan rating 1-3 bintang.

## Struktur file

```
scenes/MapGame.tscn       scene peta yang dipanggil dari menu utama
assets/map/tenjo_island.png  gambar peta
assets/map/road_overlay.png  lapisan jalan aspal, marka, dan trotoar
assets/map/terrain_mask.png  klasifikasi jalan, daratan, dan air untuk gameplay
scripts/main.gd           alur game: state, misi, aksi, ekonomi, gambar marker
scripts/map_data.gd       SEMUA koordinat peta + definisi level  <- paling sering diedit
scripts/car.gd            fisika mobil arcade
scripts/terrain.gd        membaca terrain mask untuk kecepatan dan batas air
scripts/obstacle.gd       demo / lubang / macet
scripts/hud.gd            UI (waktu, bensin, MBG, panel menu, toast)
scripts/minimap.gd        mini-map
scripts/rain_overlay.gd   efek hujan
assets/map/tenjo_island.jpg   gambar peta
assets/map/terrain_mask.png   peta terrain hasil deteksi
assets/audio/             taruh SFX (mesin, rem, klakson, hujan) di sini
```

## Cara mengubah

1. **Geser sekolah / SPBU / hambatan**: buka `scripts/map_data.gd`, ubah angka `Vector2(x, y)`.
   Koordinat = piksel pada gambar peta (lebar 2576, tinggi 1438).
2. **Cari koordinat yang tepat**: jalankan game, tekan **F3**, bawa mobil ke titik yang diinginkan,
   baca `pos=(x, y)` di dekat mobil, lalu salin ke `map_data.gd`.
3. **Tambah level**: tambah satu blok di `LEVELS` (pilih kunci sekolah "A".."I" dan daftar hambatan).
4. **Tambah bangunan solid**: tambah `Rect2(x, y, lebar, tinggi)` di `BLOCKERS`.
5. **Atur kecepatan / kesulitan**: `max_speed`, `accel` di `car.gd`; `time_limit` di `map_data.gd`;
   `LITERS_PER_COIN`, `WAGE_PER_SCHOOL` di `main.gd`.
6. **Tambah suara**: taruh file di `assets/audio/`, lalu tambahkan `AudioStreamPlayer`
   di `main.gd` dan panggil `.play()` pada `_on_car_crashed`, `_complete_action`, dan `_finish`.

## Catatan penting

- **2D, bukan 3D.** GDD menyebut stylized 3D, tetapi peta yang dibuat berupa pixel art 2D top-down,
  jadi prototype ini 2D. Logika (misi, ekonomi, hambatan) tetap bisa dipakai ulang bila nanti pindah ke 3D.
- **Balancing waktu.** Peta cukup kecil sehingga 5 sekolah bisa selesai jauh di bawah 5 menit.
  Bila terasa terlalu mudah, kecilkan `time_limit` atau perlambat `max_speed` setelah playtest.
- **Hambatan Level 1 sesuai GDD**: jalan ditutup demo dan jalan berlubang, rute alternatif tersedia.
- Collision bangunan selain istana belum dibuat. Tambahkan lewat `BLOCKERS`.
- Fitur GDD yang belum ada: servis kendaraan, upgrade kendaraan/pakaian, setoran 10% ke kerajaan,
  NPC lalu lintas, SFX/BGM. Struktur kode sudah disiapkan untuk menambahkannya.
