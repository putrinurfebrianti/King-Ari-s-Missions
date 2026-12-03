class_name MapData
extends RefCounted
## ============================================================
## DATA PETA TENJO ISLAND
## Semua koordinat dalam ruang dunia peta (2576 x 1438).
## Gambar tenjo_island.png diskalakan ke ukuran ruang dunia ini saat runtime.
## Mau geser sekolah / SPBU / hambatan? Cukup ubah angka di file ini.
## Tekan F3 saat bermain untuk melihat overlay terrain & cek posisinya.
## ============================================================

const MAP_SIZE := Vector2(2576, 1438)

## terrain_mask.png: 644 x 360; 1 piksel mask = 4 piksel ruang dunia peta.
const MASK_SCALE := 4.0

## Skala jarak (GDD 10.2: 1 liter = 8 km, 40 liter = 320 km)
const PX_PER_KM := 60.0
const KM_PER_LITER := 8.0

## --- Titik awal ---------------------------------------------------------
const SPPG_PICKUP := Vector2(540, 800)   # Dapur SPPG (Western Region)
const SPAWN := Vector2(600, 818)         # Mobil mulai di jalur keluar dapur
const SPAWN_HEADING := 0.0               # 0 = menghadap ke timur (kanan)

## --- Sekolah tujuan (Transit Oriented, sisi timur) ----------------------
const SCHOOLS := {
	"A": {"name": "SD Tenjo Harapan",  "pos": Vector2(1856, 610)},
	"B": {"name": "SD Tenjo Mandiri",  "pos": Vector2(2155, 489)},
	"C": {"name": "SMP Tenjo Cerdas",  "pos": Vector2(2340, 485)},
	"D": {"name": "SD Tenjo Makmur",   "pos": Vector2(2048, 671)},
	"E": {"name": "SMP Tenjo Gemilang","pos": Vector2(2254, 639)},
	"F": {"name": "SD Tenjo Bahari",   "pos": Vector2(2236, 810)},
	"G": {"name": "SD Tenjo Permata",  "pos": Vector2(1830, 1049)},
	"H": {"name": "SMP Tenjo Nusantara","pos": Vector2(2046, 1054)},
	"I": {"name": "SD Tenjo Cemerlang","pos": Vector2(2254, 1046)},
}

## --- SPBU (ikon bensin oranye pada gambar) -------------------------------
const GAS_STATIONS := [
	Vector2(919, 818),
	Vector2(1692, 678),
	Vector2(1559, 928),
	Vector2(2171, 1136),
]

## --- Penghalang fisik permanen (bangunan besar) -------------------------
## Format Rect2(x, y, lebar, tinggi). Tambah sendiri bila perlu.
const BLOCKERS := [
	Rect2(1190, 40, 200, 150),   # Istana Raja Ari
]

## --- Penanda area (untuk dokumentasi) -----------------------------------
const LANDMARKS := [
	{"name": "Royal Palace of King Ari",           "pos": Vector2(1288, 130)},
	{"name": "Tenjo Station (Trade & Station)",    "pos": Vector2(1288, 640)},
	{"name": "Pasar Tenaga",                       "pos": Vector2(1540, 790)},
	{"name": "Western Region (Industry)",          "pos": Vector2(415, 530)},
	{"name": "Transit Oriented (Housing & School)","pos": Vector2(2140, 435)},
	{"name": "Southern Region (Outskirts)",        "pos": Vector2(1030, 1398)},
]

## --- Daftar level (GDD bab 12) ------------------------------------------
## type "demo"    : blokade demonstrasi (jalan ditutup, bubar sendiri setelah 'duration' detik)
## type "pothole" : jalan berlubang (makanan rusak bila dilindas, bisa diperbaiki dengan tahan E)
## type "jam"     : kemacetan (kecepatan turun saat berada di area)
const LEVELS := [
	{
		"title": "Level 1 - Titah Pertama Raja Ari",
		"time_limit": 300.0,
		"schools": ["A", "D", "E", "F", "H"],
		"obstacles": [
			{"type": "demo",    "pos": Vector2(1700, 905),  "size": Vector2(56, 150), "duration": 60.0},
			{"type": "pothole", "pos": Vector2(1250, 915)},
			{"type": "pothole", "pos": Vector2(2004, 905)},
			{"type": "pothole", "pos": Vector2(1940, 1100)},
		],
	},
	{
		"title": "Level 2 - Jarak Lebih Panjang",
		"time_limit": 300.0,
		"schools": ["B", "E", "F", "G", "I"],
		"obstacles": [
			{"type": "jam",     "pos": Vector2(1100, 705),  "size": Vector2(260, 70)},
			{"type": "demo",    "pos": Vector2(2000, 905),  "size": Vector2(56, 150), "duration": 60.0},
			{"type": "pothole", "pos": Vector2(1400, 915)},
			{"type": "pothole", "pos": Vector2(1940, 1100)},
			{"type": "pothole", "pos": Vector2(2236, 960)},
		],
	},
	{
		"title": "Level 3 - Macet dan Blokade",
		"time_limit": 360.0,
		"schools": ["A", "B", "D", "F", "G", "I"],
		"obstacles": [
			{"type": "jam",     "pos": Vector2(1250, 915),  "size": Vector2(280, 70)},
			{"type": "demo",    "pos": Vector2(1700, 905),  "size": Vector2(56, 150), "duration": 70.0},
			{"type": "demo",    "pos": Vector2(1940, 1100), "size": Vector2(110, 56), "duration": 70.0},
			{"type": "pothole", "pos": Vector2(2004, 905)},
			{"type": "pothole", "pos": Vector2(1560, 700)},
			{"type": "pothole", "pos": Vector2(2236, 960)},
			{"type": "pothole", "pos": Vector2(1830, 880)},
		],
	},
]
