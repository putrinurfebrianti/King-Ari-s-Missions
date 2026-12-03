extends Node2D
const Terrain = preload("res://map/scripts/terrain.gd")
const Car = preload("res://map/scripts/car.gd")
const Hud = preload("res://map/scripts/hud.gd")
const Obstacle = preload("res://map/scripts/obstacle.gd")
const MapData = preload("res://map/scripts/map_data.gd")
## ============================================================
## KING ARI'S MISSIONS - Tenjo Island (Prototype Map)
## Script utama: membangun dunia, mengatur alur misi, ekonomi, dan UI.
## Alur (sesuai GDD 1.2):
##   Menu -> Briefing (Titah Raja Ari) -> Ambil MBG di SPPG -> Berkendara
##   -> Hadapi hambatan -> Antar ke sekolah -> Upah 5 koin/sekolah -> Hasil
## ============================================================

enum State { MENU, BRIEFING, PLAYING, PAUSED, RESULT }

const START_COINS := 10
const MAX_FUEL := 40.0                    # GDD 10.2
const LITERS_PER_COIN := 4.0              # harga BBM (balancing: 1 koin = 4 liter)
const WAGE_PER_SCHOOL := 5                # GDD 11.2
const CAMERA_ZOOM := 1.5

const DRIVER_NAMES := ["Fatur", "Mahdi", "Zen"]
const DRIVER_COLORS := [Color(0.91, 0.77, 0.28), Color(0.29, 0.64, 0.87), Color(0.88, 0.38, 0.31)]
const SEASON_NAMES := ["Musim Kemarau", "Musim Hujan"]
const SEASON_TINTS := [Color(1.0, 0.97, 0.88), Color(0.68, 0.76, 0.9)]

var state := State.MENU
var terrain := Terrain.new()
var car: Car
var cam: Camera2D
var map_tex: Texture2D
var mask_sprite: Sprite2D
var tint: CanvasModulate
var obstacle_root: Node2D
var hud: Hud

var driver_idx := 0
var season_idx := 0
var level_idx := 0
var level: Dictionary = {}

var time_left := 0.0
var fuel := MAX_FUEL
var coins := START_COINS
var coins_at_start := START_COINS
var food := 100.0
var has_food := false
var delivered := {}
var obstacles: Array = []

var action_kind := ""
var action_id := -1
var action_progress := 0.0
var show_debug := false

# ------------------------------------------------------------
func _ready() -> void:
	_setup_input()
	var game_manager := get_node_or_null("/root/GameManager")
	if game_manager != null:
		match str(game_manager.get("selected_driver_id")):
			"mahdi": driver_idx = 1
			"zen": driver_idx = 2

	map_tex = _load_map_texture("res://map/assets/map/tenjo_island.png")
	if map_tex == null:
		push_error("Peta Tenjo Island tidak dapat dimuat.")
		set_process(false)
		set_physics_process(false)
		return

	# Peta (gambar) paling bawah
	var map_sprite := Sprite2D.new()
	map_sprite.texture = map_tex
	map_sprite.centered = false
	map_sprite.scale = Vector2(
		MapData.MAP_SIZE.x / map_tex.get_width(),
		MapData.MAP_SIZE.y / map_tex.get_height()
	)
	map_sprite.z_index = -10
	add_child(map_sprite)

	var road_path := "res://map/assets/map/road_overlay.png"
	var road_tex := _load_map_texture(road_path)
	if road_tex == null:
		push_error("Jalan aspal peta tidak dapat dimuat: " + road_path)
		set_process(false)
		set_physics_process(false)
		return
	var road_sprite := Sprite2D.new()
	road_sprite.texture = road_tex
	road_sprite.centered = false
	road_sprite.scale = map_sprite.scale
	road_sprite.z_index = -8
	add_child(road_sprite)

	# Overlay terrain untuk debug (F3)
	var mask_path := "res://map/assets/map/terrain_mask.png"
	var mask_tex := _load_map_texture(mask_path)
	if mask_tex != null:
		terrain.setup(mask_tex)
		mask_sprite = Sprite2D.new()
		mask_sprite.texture = mask_tex
		mask_sprite.centered = false
		mask_sprite.scale = Vector2(MapData.MASK_SCALE, MapData.MASK_SCALE)
		mask_sprite.modulate = Color(1, 1, 1, 0.45)
		mask_sprite.z_index = -9
		mask_sprite.visible = false
		add_child(mask_sprite)
	else:
		push_warning("Terrain mask tidak dapat dimuat: " + mask_path)

	tint = CanvasModulate.new()
	add_child(tint)

	# Bangunan besar yang tidak bisa ditembus
	var blockers := StaticBody2D.new()
	blockers.collision_layer = 1
	for r in MapData.BLOCKERS:
		var rect: Rect2 = r
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = rect.size
		cs.shape = rs
		cs.position = rect.position + rect.size / 2.0
		blockers.add_child(cs)
	add_child(blockers)

	obstacle_root = Node2D.new()
	add_child(obstacle_root)

	car = Car.new()
	car.terrain = terrain
	car.moved.connect(_on_car_moved)
	car.crashed.connect(_on_car_crashed)
	add_child(car)

	cam = Camera2D.new()
	cam.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(MapData.MAP_SIZE.x)
	cam.limit_bottom = int(MapData.MAP_SIZE.y)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	add_child(cam)
	cam.make_current()

	hud = Hud.new()
	add_child(hud)
	hud.minimap.map_tex = map_tex

	_apply_season()
	_load_level(false)
	_go_menu()

func _load_map_texture(resource_path: String) -> Texture2D:
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(resource_path)) != OK:
		return null
	return ImageTexture.create_from_image(image)

func _setup_input() -> void:
	var bindings := {
		"accelerate": [KEY_W, KEY_UP],
		"brake": [KEY_S, KEY_DOWN],
		"steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT],
		"handbrake": [KEY_SPACE],
		"interact": [KEY_E],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k as Key
			InputMap.action_add_event(action, ev)

# ------------------------------------------------------------ Level
func _load_level(reset_coins: bool) -> void:
	level = MapData.LEVELS[level_idx]
	if reset_coins:
		coins = coins_at_start
	else:
		coins_at_start = coins
	time_left = level["time_limit"]
	fuel = MAX_FUEL
	food = 100.0
	has_food = false
	delivered = {}
	action_kind = ""
	action_progress = 0.0

	car.global_position = MapData.SPAWN
	car.heading = MapData.SPAWN_HEADING
	car.rotation = MapData.SPAWN_HEADING
	car.speed = 0.0
	car.body_color = DRIVER_COLORS[driver_idx]
	car.input_enabled = false
	cam.global_position = car.global_position
	cam.reset_smoothing()

	for o in obstacles:
		if is_instance_valid(o):
			o.queue_free()
	obstacles.clear()
	for d in level["obstacles"]:
		var ob := Obstacle.new()
		ob.setup(d)
		ob.cleared.connect(_on_obstacle_cleared)
		obstacle_root.add_child(ob)
		obstacles.append(ob)

func _apply_season() -> void:
	tint.color = SEASON_TINTS[season_idx]
	car.rain = (season_idx == 1)
	if hud != null:
		hud.set_rain(season_idx == 1)

# ------------------------------------------------------------ State & input
func _go_menu() -> void:
	state = State.MENU
	car.input_enabled = false
	hud.set_prompt("")
	_refresh_menu()

func _refresh_menu() -> void:
	var t := "KING ARI'S MISSIONS\nTenjo Island - Prototype Map\n\n"
	t += "Pengawal  [1] Fatur  [2] Mahdi  [3] Zen    >> %s\n" % DRIVER_NAMES[driver_idx]
	t += "Season    [T] %s\n" % SEASON_NAMES[season_idx]
	t += "Level     [<] [>]  %s\n\n" % MapData.LEVELS[level_idx]["title"]
	t += "Tekan ENTER untuk menerima titah Raja Ari"
	hud.show_panel(t)

func _show_briefing() -> void:
	state = State.BRIEFING
	var n: int = level["schools"].size()
	var t := "TITAH RAJA ARI\n\n"
	t += "\"Wahai pengawalku %s, antarkan Makan Bergizi Gratis dari dapur SPPG ke %d sekolah sebelum bel berbunyi!\"\n\n" % [DRIVER_NAMES[driver_idx], n]
	t += "Batas waktu: %02d:%02d   |   Upah: %d koin perak per sekolah\n\n" % [int(level["time_limit"]) / 60, int(level["time_limit"]) % 60, WAGE_PER_SCHOOL]
	t += "1. Menuju dapur SPPG (kotak merah di minimap), TAHAN [E] untuk memuat MBG.\n"
	t += "2. Antar ke tiap sekolah (lingkaran hijau), TAHAN [E] untuk menyerahkan ke guru.\n"
	t += "3. Hindari lubang, tunggu demo bubar atau cari rute lain. Lubang bisa diperbaiki (tahan [E]).\n"
	t += "4. Bensin menipis? Mampir SPBU (ikon oranye), tahan [E] untuk isi (bayar koin).\n\n"
	t += "Tekan ENTER untuk mulai misi"
	hud.show_panel(t)

func _start_play() -> void:
	state = State.PLAYING
	car.input_enabled = true
	hud.hide_panel()
	hud.toast("Misi dimulai! Menuju dapur SPPG.", 3.0)

func _unhandled_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	var is_enter := (k == KEY_ENTER or k == KEY_KP_ENTER)

	if k == KEY_F3:
		show_debug = not show_debug
		if is_instance_valid(mask_sprite):
			mask_sprite.visible = show_debug
		return

	match state:
		State.MENU:
			if k == KEY_ESCAPE or k == KEY_M:
				get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
				return
			if k == KEY_1: driver_idx = 0
			elif k == KEY_2: driver_idx = 1
			elif k == KEY_3: driver_idx = 2
			elif k == KEY_T:
				season_idx = 1 - season_idx
				_apply_season()
			elif k == KEY_RIGHT or k == KEY_D:
				level_idx = (level_idx + 1) % MapData.LEVELS.size()
				_load_level(false)
			elif k == KEY_LEFT or k == KEY_A:
				level_idx = (level_idx - 1 + MapData.LEVELS.size()) % MapData.LEVELS.size()
				_load_level(false)
			elif is_enter:
				_load_level(false)
				_show_briefing()
				return
			car.body_color = DRIVER_COLORS[driver_idx]
			_refresh_menu()
		State.BRIEFING:
			if is_enter:
				_start_play()
			elif k == KEY_ESCAPE:
				_go_menu()
		State.PLAYING:
			if k == KEY_P or k == KEY_ESCAPE:
				state = State.PAUSED
				car.process_mode = Node.PROCESS_MODE_DISABLED
				hud.show_panel("JEDA\n\n[P] Lanjut     [R] Ulang level     [M] Menu utama")
			elif k == KEY_R:
				_restart()
		State.PAUSED:
			if k == KEY_P or k == KEY_ESCAPE:
				car.process_mode = Node.PROCESS_MODE_INHERIT
				state = State.PLAYING
				hud.hide_panel()
			elif k == KEY_R:
				car.process_mode = Node.PROCESS_MODE_INHERIT
				_restart()
			elif k == KEY_M:
				car.process_mode = Node.PROCESS_MODE_INHERIT
				get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
		State.RESULT:
			if is_enter:
				if has_food and delivered.size() == level["schools"].size() and level_idx + 1 < MapData.LEVELS.size():
					level_idx += 1
					_load_level(false)
					_show_briefing()
				else:
					_restart()
			elif k == KEY_R:
				_restart()
			elif k == KEY_M:
				get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _restart() -> void:
	_load_level(true)
	state = State.PLAYING
	car.input_enabled = true
	hud.hide_panel()
	hud.toast("Level diulang.", 2.0)

# ------------------------------------------------------------ Gameplay loop
func _physics_process(delta: float) -> void:
	if car == null:
		return
	cam.global_position = car.global_position
	if state == State.PLAYING:
		_update_mission(delta)
	_push_hud()
	queue_redraw()

func _update_mission(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish(false, "Waktu habis! Bel sekolah sudah berbunyi sebelum semua MBG tiba.")
		return

	# --- Efek hambatan ---
	var mod := 1.0
	for o in obstacles:
		if not is_instance_valid(o):
			continue
		var ob: Obstacle = o
		var d := car.global_position.distance_to(ob.global_position)
		if ob.kind == "pothole":
			if (not ob.repaired) and d < 20.0 and ob.hit_cd <= 0.0 and abs(car.speed) > 10.0:
				ob.hit_cd = 1.0
				car.speed *= 0.45
				food = max(0.0, food - 8.0)
				hud.toast("Jalan berlubang! Kondisi MBG turun.", 2.0)
				if has_food and food <= 0.0:
					_finish(false, "Makanan MBG rusak total di perjalanan.")
					return
		elif ob.kind == "jam":
			var zone := Rect2(ob.global_position - ob.size / 2.0, ob.size)
			if zone.has_point(car.global_position):
				mod = min(mod, 0.35)
	car.speed_mod_external = mod

	# --- Aksi tahan-E (muat, serahkan, isi BBM, perbaiki jalan) ---
	var cand := _find_action()
	if cand.is_empty():
		action_kind = ""
		action_id = -1
		action_progress = 0.0
		hud.set_prompt("")
	else:
		if cand["kind"] != action_kind or cand["id"] != action_id:
			action_kind = cand["kind"]
			action_id = cand["id"]
			action_progress = 0.0
		hud.set_prompt("Tahan [E]: " + cand["label"])
		if Input.is_action_pressed("interact") and abs(car.speed) < 40.0:
			action_progress += delta / float(cand["duration"])
			if action_progress >= 1.0:
				action_progress = 0.0
				_complete_action(cand)
		else:
			action_progress = 0.0

func _find_action() -> Dictionary:
	var p := car.global_position
	if has_food:
		for key in level["schools"]:
			if delivered.has(key):
				continue
			var s: Dictionary = MapData.SCHOOLS[key]
			if p.distance_to(s["pos"]) < 75.0:
				return {"kind": "deliver", "id": hash(key), "key": key, "duration": 1.5, "label": "serahkan MBG ke guru %s" % s["name"]}
	elif p.distance_to(MapData.SPPG_PICKUP) < 75.0:
		return {"kind": "load", "id": 1, "duration": 1.5, "label": "muat MBG dari dapur SPPG"}
	if fuel < MAX_FUEL - 0.5:
		for i in MapData.GAS_STATIONS.size():
			var gp: Vector2 = MapData.GAS_STATIONS[i]
			if p.distance_to(gp) < 70.0:
				return {"kind": "refuel", "id": 100 + i, "duration": 1.2, "label": "isi bensin (1 koin = 4 L)"}
	for o in obstacles:
		if not is_instance_valid(o):
			continue
		var ob: Obstacle = o
		if ob.kind == "pothole" and not ob.repaired and p.distance_to(ob.global_position) < 60.0:
			return {"kind": "repair", "id": ob.get_instance_id(), "obj": ob, "duration": 2.5, "label": "perbaiki jalan (perkakas dasar)"}
	return {}

func _complete_action(cand: Dictionary) -> void:
	match cand["kind"]:
		"load":
			has_food = true
			food = 100.0
			hud.toast("MBG dimuat! Antar ke sekolah tujuan.", 3.0)
		"deliver":
			delivered[cand["key"]] = true
			coins += WAGE_PER_SCHOOL
			hud.toast("MBG diterima! +%d koin  (%d/%d sekolah)" % [WAGE_PER_SCHOOL, delivered.size(), level["schools"].size()], 3.0)
			if delivered.size() >= level["schools"].size():
				_finish(true, "Semua MBG tiba sebelum bel berbunyi!")
		"refuel":
			var need := MAX_FUEL - fuel
			var cost := int(ceil(need / LITERS_PER_COIN))
			if coins >= cost:
				coins -= cost
				fuel = MAX_FUEL
				hud.toast("Tangki penuh. -%d koin" % cost, 2.5)
			elif coins > 0:
				fuel += float(coins) * LITERS_PER_COIN
				hud.toast("Koin kurang, hanya terisi %d L." % int(coins * LITERS_PER_COIN), 2.5)
				coins = 0
			else:
				hud.toast("Koin tidak cukup untuk beli bensin!", 2.5)
		"repair":
			var ob: Obstacle = cand["obj"]
			ob.repair()
			hud.toast("Jalan berhasil diperbaiki.", 2.0)

func _on_car_moved(dist: float) -> void:
	if state != State.PLAYING:
		return
	fuel -= dist / MapData.PX_PER_KM / MapData.KM_PER_LITER
	if fuel <= 0.0:
		fuel = 0.0
		_finish(false, "Bensin habis di tengah jalan. Perjalanan gagal.")

func _on_car_crashed(strength: float) -> void:
	if state != State.PLAYING:
		return
	var dmg: float = clamp(strength / 130.0 * 12.0, 3.0, 15.0)
	food = max(0.0, food - dmg)
	hud.toast("Benturan! Kondisi MBG turun %d%%." % int(dmg), 2.0)
	if has_food and food <= 0.0:
		_finish(false, "Makanan MBG rusak total di perjalanan.")

func _on_obstacle_cleared(_ob: Obstacle) -> void:
	hud.toast("Massa membubarkan diri. Jalan terbuka!", 2.5)

func _finish(win: bool, msg: String) -> void:
	state = State.RESULT
	car.input_enabled = false
	hud.set_prompt("")
	var t := ""
	if win:
		var stars := 1
		if food >= 50.0:
			stars += 1
		if time_left >= float(level["time_limit"]) * 0.25:
			stars += 1
		t = "MISI BERHASIL\n\n%s\n\n" % msg
		t += "Sekolah selesai : %d / %d\n" % [delivered.size(), level["schools"].size()]
		t += "Sisa waktu      : %02d:%02d\n" % [int(time_left) / 60, int(time_left) % 60]
		t += "Kondisi MBG     : %d%%\n" % int(food)
		t += "Sisa bensin     : %.1f L\n" % fuel
		t += "Koin perak      : %d (+%d dari misi ini)\n" % [coins, coins - coins_at_start]
		t += "Rating          : %d / 3 bintang\n\n" % stars
		if level_idx + 1 < MapData.LEVELS.size():
			t += "ENTER: level berikutnya   R: ulang   M: menu"
		else:
			t += "ENTER / R: main lagi   M: menu"
	else:
		t = "MISI GAGAL\n\n%s\n\n" % msg
		t += "Sekolah selesai : %d / %d\n" % [delivered.size(), level["schools"].size()]
		t += "ENTER / R: coba lagi   M: menu"
	hud.show_panel(t)

# ------------------------------------------------------------ HUD & gambar dunia
func _current_objective() -> String:
	if not has_food:
		return "Ambil MBG di dapur SPPG Central Kitchen"
	var best := ""
	var best_d := INF
	for key in level["schools"]:
		if delivered.has(key):
			continue
		var s: Dictionary = MapData.SCHOOLS[key]
		var d := car.global_position.distance_to(s["pos"])
		if d < best_d:
			best_d = d
			best = s["name"]
	return "Antar MBG (%d/%d). Terdekat: %s" % [delivered.size(), level["schools"].size(), best]

func _push_hud() -> void:
	hud.set_status(level["title"], time_left, coins, fuel, MAX_FUEL, food, _current_objective(), has_food)
	var mm := hud.minimap
	mm.player = car.global_position
	mm.player_rot = car.heading
	mm.sppg = MapData.SPPG_PICKUP
	mm.has_food = has_food
	mm.gas = MapData.GAS_STATIONS
	var sc: Array = []
	var idx := 1
	for key in level["schools"]:
		sc.append({"pos": MapData.SCHOOLS[key]["pos"], "done": delivered.has(key), "label": idx})
		idx += 1
	mm.schools = sc
	var ob_list: Array = []
	for o in obstacles:
		if is_instance_valid(o):
			var ob: Obstacle = o
			if not (ob.kind == "pothole" and ob.repaired):
				ob_list.append({"pos": ob.global_position, "kind": ob.kind})
	mm.obstacles = ob_list
	mm.queue_redraw()

func _draw_label(text: String, center: Vector2, color: Color, size: int = 12) -> void:
	var font := ThemeDB.fallback_font
	var pos := center + Vector2(-110, 0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 220, size, 5, Color(0, 0, 0))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 220, size, color)

func _draw() -> void:
	if car == null:
		return
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0)

	# SPPG
	if not has_food:
		var c := Color(1.0, 0.25, 0.25, 0.6 + 0.4 * pulse)
		draw_arc(MapData.SPPG_PICKUP, 55.0 + 6.0 * pulse, 0, TAU, 48, c, 3.0)
		_draw_label("SPPG - Ambil MBG", MapData.SPPG_PICKUP + Vector2(0, -66), Color(1, 0.8, 0.8))

	# Sekolah tujuan
	var n := 1
	for key in level["schools"]:
		var s: Dictionary = MapData.SCHOOLS[key]
		if delivered.has(key):
			draw_arc(s["pos"], 40.0, 0, TAU, 32, Color(0.5, 0.5, 0.5, 0.5), 2.0)
		else:
			var alpha := 0.55 + 0.45 * pulse if has_food else 0.35
			draw_arc(s["pos"], 55.0 + 4.0 * pulse, 0, TAU, 48, Color(0.3, 1.0, 0.45, alpha), 3.0)
			_draw_label("%d. %s" % [n, s["name"]], s["pos"] + Vector2(0, -66), Color(0.8, 1, 0.85))
		n += 1

	# SPBU
	for g in MapData.GAS_STATIONS:
		var gp: Vector2 = g
		var a := 0.9 if fuel < MAX_FUEL * 0.5 else 0.35
		draw_arc(gp, 40.0, 0, TAU, 32, Color(1.0, 0.65, 0.1, a), 2.5)
		_draw_label("SPBU", gp + Vector2(0, -46), Color(1, 0.85, 0.5), 11)

	# Panah penunjuk objektif
	if state == State.PLAYING:
		var target := Vector2.ZERO
		var found := false
		if not has_food:
			target = MapData.SPPG_PICKUP
			found = true
		else:
			var best_d := INF
			for key in level["schools"]:
				if delivered.has(key):
					continue
				var sp: Vector2 = MapData.SCHOOLS[key]["pos"]
				var d := car.global_position.distance_to(sp)
				if d < best_d:
					best_d = d
					target = sp
					found = true
		if found and car.global_position.distance_to(target) > 90.0:
			var dir := (target - car.global_position).normalized()
			var base: Vector2 = car.global_position + dir * 46.0
			var perp := Vector2(-dir.y, dir.x)
			var pts := PackedVector2Array([base + dir * 12.0, base - dir * 6.0 + perp * 8.0, base - dir * 6.0 - perp * 8.0])
			draw_colored_polygon(pts, Color(1.0, 0.95, 0.2, 0.9))

	# Progress aksi di atas mobil
	if action_progress > 0.0:
		var bp: Vector2 = car.global_position + Vector2(-24, -34)
		draw_rect(Rect2(bp, Vector2(48, 7)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bp + Vector2(1, 1), Vector2(46.0 * action_progress, 5)), Color(0.4, 1.0, 0.5))

	# Debug: gambar kotak blocker
	if show_debug:
		for r in MapData.BLOCKERS:
			draw_rect(r, Color(1, 0, 0, 0.8), false, 3.0)
		_draw_label("DEBUG F3  pos=(%d, %d)" % [int(car.global_position.x), int(car.global_position.y)], car.global_position + Vector2(0, 40), Color(1, 1, 0.3))
