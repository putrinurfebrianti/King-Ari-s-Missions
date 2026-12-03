extends Node

signal food_changed(current_food: float)
signal time_changed(seconds_left: float)
signal fuel_changed(current_fuel: float, max_fuel: float)
signal school_delivered(school_idx: int, school_name: String, delivered_count: int, total_count: int, earned_coins: int)
signal delivery_started()
signal school_route_changed()
signal mission_completed(stars: int, final_score: int, earned_coins: int)
signal mission_failed(reason: String)
signal coins_changed(new_coins: int)
signal season_changed(season: int)
signal house_purchased()
signal pothole_repaired(pothole_pos: Vector3)
signal vehicle_upgraded(part_name: String, new_level: int)
signal engine_damage_changed(damage: int)
signal tool_inventory_changed()

const BASE_FUEL_DISTANCE_METERS_PER_LITER: float = 8000.0 # Acuan GDD: 1 L per 8 km

enum State { AT_SPPG, DELIVERING, FINISHED, FAILED }
var current_state: State = State.AT_SPPG

enum Season { KEMARAU, HUJAN, MALAM }
var current_season: Season = Season.KEMARAU

var food_condition: float = 100.0
var total_time: float = 300.0
var time_left: float = total_time # 5 Menit sesuai GDD Titah Pertama Raja Ari

# Sistem Bahan Bakar (GDD Bab 5.4 & 10.2: 40 Liter Kapasitas)
var max_fuel: float = 40.0
var current_fuel: float = 40.0
# Skala 200 berarti 1 L per 40 m; rute 20 sekolah diperkirakan memakai sekitar 34,35 L.
@export_range(1.0, 1000.0, 1.0) var fuel_distance_scale: float = 200.0
var fuel_price_per_liter: int = 10

# Kondisi Awal Pemain: Uang Rp 5.000 (5000 Koin) + Bensin 40L + Mobil Basic
var coins: int = 5000
var tax_rate: float = 0.11 # Potongan Pajak Kas Kerajaan Otomatis 11%
var total_tax_paid: int = 0
var engine_damage: int = 0

var selected_driver_id: String = "fatur"
var selected_vehicle_id: String = "van_standard"
var owned_vehicles: Array[String] = ["van_standard"]

const SCHOOL_NAME_POOL: Array[String] = [
	"SD Negeri Harapan Bangsa",
	"SD Cendekia Nusantara",
	"SD Pelita Generasi",
	"SD Tunas Pertiwi",
	"SD Bintang Mulia",
	"SD Mentari Ceria",
	"SD Cahaya Insani",
	"SD Bina Prestasi",
	"SD Pusaka Bangsa",
	"SD Tunas Harapan",
	"SMP Negeri 1 Sukamaju",
	"SMP Citra Mandiri",
	"SMP Bina Karya",
	"SMP Tunas Bangsa",
	"SMP Dharma Persada",
	"SMP Generasi Emas",
	"SMP Pelita Nusantara",
	"SMP Pertiwi Mandiri",
	"SMP Cakrawala Ilmu",
	"SMP Bintang Pendidikan",
	"SMA Negeri 1 Sukamaju",
	"SMA Garuda Nusantara",
	"SMA Cendekia Utama",
	"SMA Bina Prestasi",
	"SMA Pelita Bangsa",
	"SMA Dharma Bakti",
	"SMA Pusaka Indonesia",
	"SMA Generasi Mandiri",
	"SMA Citra Bangsa",
	"SMA Bintang Persada",
	"SD Mutiara Ilmu",
	"SD Angkasa Ceria",
	"SD Taman Ilmu",
	"SMP Cakra Buana",
	"SMP Wijaya Kusuma",
	"SMP Mutiara Bangsa",
	"SMA Adi Karya",
	"SMA Cakrawala Bangsa",
	"SMA Nusantara Jaya",
	"SMA Wijaya Mandiri",
	"SD Karya Gemilang",
	"SD Bumi Cendekia",
	"SMP Lentera Pendidikan",
	"SMP Karya Nusantara",
	"SMP Bhakti Mulia",
	"SMA Lentera Harapan",
	"SMA Karya Gemilang",
	"SMA Bumi Persada",
	"SMA Tunas Cendekia",
	"SMA Mandala Bangsa"
]

# Lima lokasi tujuan di peta; nama sekolah dipilih acak untuk setiap misi.
# Sistem Real Estate (Beli Rumah di Tenjo Island)
var owns_house: bool = false
var house_price: int = 2500

# Sistem Upgrade Kendaraan (Bengkel)
var vehicle_upgrades: Dictionary = {
	"engine": 0,    # Max 3: Top Speed +10% per level (300 koin)
	"turbo": 0,     # Max 3: Akselerasi +15% per level (350 koin)
	"handling": 0,  # Max 3: Kemudi & Rem +15% per level (250 koin)
	"armor": 0      # Max 3: Ketahanan Makanan +20% per level (400 koin)
}

var upgrade_costs: Dictionary = {
	"engine": 300,
	"turbo": 350,
	"handling": 250,
	"armor": 400
}

# Sistem Perkakas Perbaikan Jalan
var tools_catalog: Dictionary = {
	"sekop": {
		"name": "Sekop Taktis Kerajaan",
		"price": 250,
		"desc": "Sekop dapat digunakan kembali untuk menjinakkan semua ranjau. Klik ranjau untuk membuka tindakan."
	},
	"aspal": {
		"name": "Ember Aspal Cepat Kering",
		"price": 400,
		"desc": "Sekali pakai untuk menambal satu lubang selama 3 detik. Klik lubang untuk membuka tindakan."
	}
}
var owned_tools: Dictionary = {
	"sekop": 0,
	"aspal": 0
}

# Data tujuan distribusi sekolah; jumlah dan lokasi bertambah tiap level.
var schools_data: Array[Dictionary] = [
	{
		"id": 0,
		"name": "SDN 01 Tenjo",
		"short_name": "SDN 01",
		"pos": Vector3(30.0, 0.15, -24.0),
		"delivered": false
	},
	{
		"id": 1,
		"name": "SDN 02 Harapan",
		"short_name": "SDN 02",
		"pos": Vector3(56.0, 0.15, -24.0),
		"delivered": false
	},
	{
		"id": 2,
		"name": "SMPN 01 Nusa",
		"short_name": "SMPN 01",
		"pos": Vector3(30.0, 0.15, 20.0),
		"delivered": false
	},
	{
		"id": 3,
		"name": "SDN 03 Garuda",
		"short_name": "SDN 03",
		"pos": Vector3(56.0, 0.15, 20.0),
		"delivered": false
	},
	{
		"id": 4,
		"name": "Madrasah Tenjo",
		"short_name": "Madrasah",
		"pos": Vector3(44.0, 0.15, -2.0),
		"delivered": false
	}
]
var current_school_idx: int = 0
var schools_delivered_count: int = 0
var total_schools: int = 5
var school_route_order: Array[int] = []
var current_level: int = 1
var pending_reward_coins: int = 0
var mission_reward_claimed: bool = false

const BASE_SCHOOL_COUNT: int = 5
const MAX_LEVEL: int = 16
const BASE_SCHOOL_POSITIONS: Array[Vector3] = [
	Vector3(30.0, 0.15, -24.0),
	Vector3(56.0, 0.15, -24.0),
	Vector3(30.0, 0.15, 20.0),
	Vector3(56.0, 0.15, 20.0),
	Vector3(44.0, 0.15, -2.0)
]

# Database Karakter Trio Driver Pengawal Raja Ari (GDD Bab 3 & 8.2)
var driver_profiles: Dictionary = {
	"fatur": {
		"id": "fatur",
		"name": "Fatur 'Si Kilat'",
		"title": "Pengawal Kepercayaan Raja Ari",
		"portrait_path": "res://assets/textures/characters/driver_fatur_royal_portrait.png",
		"passive": "⚡ Akselerasi +15% & Kecepatan +10%. Pengawal gesit pembuka jalan titah raja.",
		"accel_mult": 1.15,
		"speed_mult": 1.10,
		"decay_mult": 1.10,
		"steer_mult": 1.0
	},
	"mahdi": {
		"id": "mahdi",
		"name": "Mahdi 'Si Kompas'",
		"title": "Pengemudi Taktis Kerajaan",
		"portrait_path": "res://assets/textures/characters/driver_mahdi_pixel_face.png",
		"full_portrait_path": "res://assets/textures/characters/driver_mahdi_pixel_standing.png",
		"passive": "🧭 Kemudi Tajam (+25%). Driver istana yang hafal jalur rahasia kerajaan.",
		"accel_mult": 1.0,
		"speed_mult": 1.0,
		"decay_mult": 1.0,
		"steer_mult": 1.25
	},
	"zen": {
		"id": "zen",
		"name": "Zen 'Si Penjaga Ransum'",
		"title": "Pengawal Kepercayaan Raja Ari",
		"portrait_path": "res://assets/textures/characters/driver_zen_pixel_face.png",
		"full_portrait_path": "res://assets/textures/characters/driver_zen_pixel_standing.png",
		"passive": "🛡️ Pelindung Ransum: Kerusakan makanan akibat benturan & jalan berlubang berkurang 25%. Makanan tetap higienis.",
		"accel_mult": 0.95,
		"speed_mult": 0.98,
		"decay_mult": 0.75,
		"steer_mult": 1.0
	}
}

# 5 Pilihan Mobil Upgrade (GDD Bab 10.1 & Task User)
var vehicle_catalog: Dictionary = {
	"van_standard": {
		"id": "van_standard",
		"name": "1. Van MBG Dinas Kerajaan",
		"price": 0,
		"thumb_path": "res://assets/textures/ui/vehicle_van.png",
		"desc": "Kendaraan dinas MBG standar berpelat resmi istana. Seimbang dan handal untuk pemula.",
		"speed_mult": 1.0,
		"accel_mult": 1.0,
		"durability_mult": 1.0
	},
	"pickup_express": {
		"id": "pickup_express",
		"name": "2. Pick-Up MBG Patroli Cepat",
		"price": 1200,
		"thumb_path": "res://assets/textures/ui/vehicle_pickup.png",
		"desc": "Armada pick-up MBG resmi bertenaga turbo (+25% akselerasi) untuk menembus rute terjal.",
		"speed_mult": 1.15,
		"accel_mult": 1.25,
		"durability_mult": 0.9
	},
	"sedan_vvip": {
		"id": "sedan_vvip",
		"name": "3. Sedan Listrik Pengawal VVIP",
		"price": 2000,
		"thumb_path": "res://assets/textures/ui/vehicle_van.png",
		"desc": "Mobil sedan listrik prototipe kerajaan dengan kecepatan tertinggi dan handling ekstra presisi.",
		"speed_mult": 1.30,
		"accel_mult": 1.15,
		"durability_mult": 1.1
	},
	"minibus_fleet": {
		"id": "minibus_fleet",
		"name": "4. Minibus MBG Ransum Jumbo",
		"price": 3200,
		"thumb_path": "res://assets/textures/ui/vehicle_truck.png",
		"desc": "Minibus kapasitas besar berperedam kejut mutakhir (+40% ketahanan makanan).",
		"speed_mult": 1.05,
		"accel_mult": 1.05,
		"durability_mult": 1.4
	},
	"truck_heavy": {
		"id": "truck_heavy",
		"name": "5. Truk MBG Armor Heavy-Duty",
		"price": 4500,
		"thumb_path": "res://assets/textures/ui/vehicle_truck.png",
		"desc": "Armada boks berpelindung baja anti-guncangan (+60% ketahanan ransum) mandat khusus Raja Ari.",
		"speed_mult": 1.10,
		"accel_mult": 0.95,
		"durability_mult": 1.6
	}
}

func _ready() -> void:
	randomize()
	reset_game()

func _process(delta: float) -> void:
	if current_state == State.DELIVERING:
		time_left = maxf(time_left - delta, 0.0)
		time_changed.emit(time_left)
		if time_left <= 0.0:
			fail_mission("Waktu habis (05:00)! Bel sekolah telah berbunyi sebelum seluruh makanan terkirim.")
			return

func reset_game() -> void:
	current_state = State.AT_SPPG
	food_condition = 100.0
	time_left = total_time
	current_school_idx = 0
	schools_delivered_count = 0
	pending_reward_coins = 0
	mission_reward_claimed = false
	_configure_schools_for_level()
	_randomize_school_route()

	for i in range(schools_data.size()):
		schools_data[i]["delivered"] = false

	food_changed.emit(food_condition)
	time_changed.emit(time_left)
	fuel_changed.emit(current_fuel, max_fuel)
	coins_changed.emit(coins)
	delivery_started.emit()

func _configure_schools_for_level() -> void:
	var school_count := mini(BASE_SCHOOL_COUNT + (current_level - 1) * 3, SCHOOL_NAME_POOL.size())
	var locations := BASE_SCHOOL_POSITIONS.duplicate()
	var x_positions: Array[float] = [18.0, 36.0, 54.0, 72.0, 0.0, -18.0, -36.0, -54.0, -72.0]
	var z_positions: Array[float] = [-26.0, -10.0, 6.0, 22.0, 38.0, -42.0, 42.0]

	for z in z_positions:
		for x in x_positions:
			if locations.size() >= school_count:
				break
			var candidate := Vector3(x, 0.15, z)
			var overlaps_existing := false
			for location in locations:
				if candidate.distance_to(location) < 12.0:
					overlaps_existing = true
					break
			if not overlaps_existing:
				locations.append(candidate)

	schools_data.clear()
	for i in range(school_count):
		schools_data.append({
			"id": i,
			"name": "",
			"short_name": "",
			"pos": locations[i],
			"delivered": false
		})

func _randomize_school_route() -> void:
	var available_names := SCHOOL_NAME_POOL.duplicate()
	available_names.shuffle()
	total_schools = schools_data.size()
	school_route_order.clear()

	for i in range(total_schools):
		var school_name: String = available_names[i]
		schools_data[i]["name"] = school_name
		schools_data[i]["short_name"] = _get_short_school_name(school_name)
		school_route_order.append(i)
	school_route_order.shuffle()
	school_route_changed.emit()

func claim_mission_reward() -> bool:
	if current_state != State.FINISHED or pending_reward_coins <= 0 or mission_reward_claimed:
		return false

	mission_reward_claimed = true
	coins += pending_reward_coins
	coins_changed.emit(coins)
	return true

func advance_to_next_level() -> bool:
	if current_state != State.FINISHED or not mission_reward_claimed or current_level >= MAX_LEVEL:
		return false

	current_level += 1
	reset_game()
	return true

func start_new_campaign() -> void:
	current_level = 1
	reset_game()

func _get_short_school_name(school_name: String) -> String:
	var short_name := school_name
	if short_name.begins_with("SD Negeri "):
		short_name = short_name.replace("SD Negeri ", "SDN ")
	elif short_name.begins_with("SMP Negeri "):
		short_name = short_name.replace("SMP Negeri ", "SMPN ")
	elif short_name.begins_with("SMA Negeri "):
		short_name = short_name.replace("SMA Negeri ", "SMAN ")

	if short_name.length() > 19:
		short_name = short_name.substr(0, 18) + ".."
	return short_name

func set_season(new_season: Season) -> void:
	current_season = new_season
	season_changed.emit(int(current_season))

func toggle_season() -> void:
	if current_season == Season.KEMARAU:
		set_season(Season.HUJAN)
	elif current_season == Season.HUJAN:
		set_season(Season.MALAM)
	else:
		set_season(Season.KEMARAU)

func get_active_driver() -> Dictionary:
	return driver_profiles.get(selected_driver_id, driver_profiles["fatur"])

func get_active_vehicle() -> Dictionary:
	return vehicle_catalog.get(selected_vehicle_id, vehicle_catalog["van_standard"])

func select_driver(driver_id: String) -> void:
	if driver_profiles.has(driver_id):
		selected_driver_id = driver_id

func select_vehicle(vehicle_id: String) -> void:
	if vehicle_catalog.has(vehicle_id) and owned_vehicles.has(vehicle_id):
		selected_vehicle_id = vehicle_id

func buy_vehicle(vehicle_id: String) -> bool:
	if not vehicle_catalog.has(vehicle_id):
		return false
	if owned_vehicles.has(vehicle_id):
		select_vehicle(vehicle_id)
		return true

	var price = vehicle_catalog[vehicle_id]["price"]
	if coins >= price:
		coins -= price
		owned_vehicles.append(vehicle_id)
		selected_vehicle_id = vehicle_id
		coins_changed.emit(coins)
		return true
	return false

# Sistem Upgrade Kendaraan (Bengkel)
func upgrade_vehicle_part(part_name: String) -> bool:
	if not vehicle_upgrades.has(part_name):
		return false
	var cost = upgrade_costs.get(part_name, 300)
	if part_name == "engine" and engine_damage > 0:
		if coins < cost:
			return false
		coins -= cost
		engine_damage -= 1
		coins_changed.emit(coins)
		engine_damage_changed.emit(engine_damage)
		vehicle_upgraded.emit(part_name, vehicle_upgrades[part_name])
		return true

	var cur_lvl = vehicle_upgrades[part_name]
	if cur_lvl >= 3:
		return false # Sudah maksimal

	if coins >= cost:
		coins -= cost
		vehicle_upgrades[part_name] += 1
		coins_changed.emit(coins)
		vehicle_upgraded.emit(part_name, vehicle_upgrades[part_name])
		return true
	return false

# Sistem Toko Perkakas
func buy_tool(tool_id: String) -> bool:
	if not tools_catalog.has(tool_id):
		return false
	var price = tools_catalog[tool_id]["price"]
	if coins >= price:
		coins -= price
		owned_tools[tool_id] = int(owned_tools.get(tool_id, 0)) + 1
		coins_changed.emit(coins)
		tool_inventory_changed.emit()
		return true
	return false

func consume_tool(tool_id: String) -> bool:
	var quantity: int = int(owned_tools.get(tool_id, 0))
	if not tools_catalog.has(tool_id) or quantity <= 0:
		return false
	owned_tools[tool_id] = quantity - 1
	tool_inventory_changed.emit()
	return true

func damage_engine() -> void:
	if engine_damage >= 3:
		return
	engine_damage += 1
	engine_damage_changed.emit(engine_damage)

func get_engine_speed_multiplier() -> float:
	return 1.0 - float(engine_damage) * 0.2

# Sistem Real Estate (Beli Rumah)
func buy_house() -> bool:
	if owns_house:
		return true
	if coins >= house_price:
		coins -= house_price
		owns_house = true
		coins_changed.emit(coins)
		house_purchased.emit()
		return true
	return false

func start_delivery() -> void:
	if current_state == State.AT_SPPG:
		current_state = State.DELIVERING
		food_condition = 100.0
		time_left = total_time
		current_school_idx = 0
		schools_delivered_count = 0
		food_changed.emit(food_condition)
		time_changed.emit(time_left)
		fuel_changed.emit(current_fuel, max_fuel)
		delivery_started.emit()
		print("[KingAri] Titah Raja Dimulai! Ransum dimuat di SPPG. Menuju Sekolah 1/%d." % total_schools)

func get_active_target_pos() -> Vector3:
	if current_state == State.AT_SPPG:
		return Vector3(-50.0, 0.15, -2.0) # SPPG
	var school_idx := get_active_school_index()
	if school_idx >= 0:
		return schools_data[school_idx]["pos"]
	return Vector3.ZERO

func get_active_target_name() -> String:
	if current_state == State.AT_SPPG:
		return "SPPG (Ambil Ransum)"
	var school_idx := get_active_school_index()
	if school_idx >= 0:
		return "%s (%d/%d)" % [schools_data[school_idx]["name"], current_school_idx + 1, total_schools]
	return "Selesai"

func get_active_school_index() -> int:
	if current_school_idx < 0 or current_school_idx >= school_route_order.size():
		return -1
	return school_route_order[current_school_idx]

func get_school_route_position(school_idx: int) -> int:
	return school_route_order.find(school_idx) + 1

func get_school_route_text() -> String:
	var route: Array[String] = []
	for route_idx in range(school_route_order.size()):
		var school_idx := school_route_order[route_idx]
		route.append("%d. %s" % [route_idx + 1, schools_data[school_idx]["name"]])
	return "\n".join(route)

# Konsumsi bahan bakar oleh mobil saat melaju
func consume_fuel(amount: float) -> void:
	if current_state != State.DELIVERING:
		return
	current_fuel = max(0.0, current_fuel - amount)
	fuel_changed.emit(current_fuel, max_fuel)
	if current_fuel <= 0.0:
		fail_mission("Kendaraan kehabisan bahan bakar di tengah jalan! Kunjungi SPBU untuk isi bensin.")

# Setiap interaksi membeli paling banyak satu liter bensin.
func purchase_fuel() -> float:
	var available_space: float = maxf(max_fuel - current_fuel, 0.0)
	if available_space <= 0.0 or coins <= 0:
		return 0.0

	var liters_to_buy: float = minf(
		1.0,
		minf(available_space, float(coins) / fuel_price_per_liter)
	)
	var cost: int = roundi(liters_to_buy * fuel_price_per_liter)
	if cost <= 0 or cost > coins:
		return 0.0

	coins -= cost
	current_fuel += liters_to_buy
	coins_changed.emit(coins)
	fuel_changed.emit(current_fuel, max_fuel)
	return liters_to_buy

# Pengiriman ke sekolah dengan POTONGAN PAJAK OTOMATIS 11%
func deliver_to_school(school_idx: int) -> void:
	if current_state != State.DELIVERING:
		return
	if school_idx < 0 or school_idx >= schools_data.size():
		push_error("Indeks sekolah tidak valid: %d" % school_idx)
		return
	if school_idx != get_active_school_index():
		return

	schools_data[school_idx]["delivered"] = true
	schools_delivered_count += 1

	# Sistem Upah & Pajak 11% (GDD Bab 11.2 & 11.3)
	var gross_earned = 5 # Upah kotor 5 koin per sekolah
	var tax_amount = int(round(gross_earned * tax_rate)) # 11% -> 1 koin kas kerajaan
	var net_earned = gross_earned - tax_amount # 4 koin masuk dompet pengawal

	total_tax_paid += tax_amount
	coins += net_earned
	coins_changed.emit(coins)

	var school_name = schools_data[school_idx]["name"]
	print("[KingAri] Penyerahan MBG ke %s! Upah Kotor: +%d Koin | Pajak 11%%: -%d Koin | Bersih: +%d Koin" % [school_name, gross_earned, tax_amount, net_earned])
	school_delivered.emit(school_idx, school_name, schools_delivered_count, total_schools, net_earned)

	if schools_delivered_count >= total_schools:
		finish_level_1()
	else:
		current_school_idx += 1

func finish_level_1() -> void:
	current_state = State.FINISHED
	var stars = 1
	if food_condition >= 80.0 and time_left >= 60.0:
		stars = 3
	elif food_condition >= 50.0:
		stars = 2
	var score = int(time_left * 20.0 + food_condition * 50.0 + schools_delivered_count * 200.0)
	pending_reward_coins = 20 + stars * 10
	mission_reward_claimed = false

	print("[KingAri] LEVEL %d SELESAI! Bintang: %d | Hadiah dapat diklaim: %d koin | Kas Pengawal: %d" % [
		current_level,
		stars,
		pending_reward_coins,
		coins
	])
	mission_completed.emit(stars, score, pending_reward_coins)

func _notify_pothole_repaired(pothole_pos: Vector3) -> void:
	pothole_repaired.emit(pothole_pos)

func apply_impact(speed: float) -> void:
	if current_state != State.DELIVERING:
		return

	var drv = get_active_driver()
	var veh = get_active_vehicle()
	var driver_decay = drv.get("decay_mult", 1.0)
	var veh_durability = veh.get("durability_mult", 1.0)

	# Bonus perlindungan dari upgrade armor bengkel
	var armor_bonus = 1.0 + (vehicle_upgrades["armor"] * 0.20)

	var base_damage = clamp((speed / 24.0) * 5.0, 2.5, 7.0)
	var final_damage = base_damage * (driver_decay / (veh_durability * armor_bonus))

	food_condition = max(0.0, food_condition - final_damage)
	food_changed.emit(food_condition)
	print("[KingAri] Benturan! Sisa kondisi makanan: ", int(food_condition), "% (-", snapped(final_damage, 0.1), "%)")
	if food_condition <= 0.0:
		fail_mission("Makanan hancur dan rusak berantakan! Ransum tidak layak konsumsi.")

func fail_mission(reason: String) -> void:
	if current_state != State.DELIVERING and current_state != State.AT_SPPG:
		return
	current_state = State.FAILED
	print("[KingAri] MISI GAGAL: ", reason)
	AudioManager.play_mission_failed_sound()
	mission_failed.emit(reason)
