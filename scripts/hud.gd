extends CanvasLayer

# Top Center Card (Timer & Navigasi)
@onready var timer_label: Label = get_node_or_null("TopCenterCard/TimerLabel")
@onready var nav_guide: Label = get_node_or_null("TopCenterCard/NavGuide")
var nav_route_text: String = "➔ Turun, ambil MBG di SPPG [ENTER], lalu kembali ke mobil [E]"
var nav_timer_text: String = "WAKTU: 05:00"

# Left Dashboard (Profil Pengawal Raja & Statistik Misi)
@onready var left_dashboard: Panel = get_node_or_null("LeftDashboard")
@onready var driver_avatar: TextureRect = get_node_or_null("LeftDashboard/Avatar")
@onready var driver_name: Label = get_node_or_null("LeftDashboard/NameLabel")
@onready var driver_status: Label = get_node_or_null("LeftDashboard/StatusBadge")
@onready var food_label: Label = get_node_or_null("LeftDashboard/FoodLabel")
@onready var food_bar: ProgressBar = get_node_or_null("LeftDashboard/FoodBar")
@onready var steer_slider: HSlider = get_node_or_null("LeftDashboard/SteerSlider")
@onready var steer_val_label: Label = get_node_or_null("LeftDashboard/SteerValLabel")
@onready var walk_toggle_btn: Button = get_node_or_null("LeftDashboard/WalkToggleButton")

# Elemen Tambahan Dashboard
@onready var fuel_label: Label = get_node_or_null("LeftDashboard/FuelLabel")
@onready var fuel_bar: ProgressBar = get_node_or_null("LeftDashboard/FuelBar")
var schools_label: Label
var coins_label: Label
var season_btn: Button
var map_toggle_btn: Button
var tool_inventory_label: Label

# Action Buttons
var bengkel_btn: Button
var perkakas_btn: Button
var panduan_btn: Button
var properti_btn: Button
var setting_btn: Button
var klakson_btn: Button
var pov_cam_btn: Button

# Floating Prompt Interaksi SPBU & Rumah
var prompt_panel: Panel
var prompt_label: Label

# Toast Notification Banner
@onready var toast_banner: Panel = get_node_or_null("ToastBanner")
@onready var toast_label: Label = get_node_or_null("ToastBanner/ToastLabel")
var toast_tween: Tween

# Mission Result Modal
@onready var mission_modal: Panel = get_node_or_null("MissionModal")
@onready var modal_title: Label = get_node_or_null("MissionModal/TitleLabel")
@onready var modal_stars: Label = get_node_or_null("MissionModal/StarsLabel")
@onready var modal_detail: Label = get_node_or_null("MissionModal/DetailLabel")
@onready var modal_quote: Label = get_node_or_null("MissionModal/QuoteBox/QuoteLabel")
@onready var restart_button: Button = get_node_or_null("MissionModal/ButtonContainer/RestartButton")
@onready var menu_button: Button = get_node_or_null("MissionModal/ButtonContainer/MenuButton")
@onready var claim_button: Button = get_node_or_null("MissionModal/ButtonContainer/ClaimButton")
@onready var next_level_button: Button = get_node_or_null("MissionModal/ButtonContainer/NextLevelButton")

# Dedicated Modals
var panduan_modal: Panel
var bengkel_modal: Panel
var perkakas_modal: Panel
var properti_modal: Panel
var setting_modal: Panel
var road_hazard_modal: Panel
var selected_hazard: Node
var hazard_action_button: Button

var player_car: CharacterBody3D
var player_pedestrian: CharacterBody3D
var mission_briefing: Panel
var briefing_backdrop: ColorRect
var interaction_prompt: Label
var next_level_video_overlay: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud")

	# Hubungkan sinyal dari GameManager
	GameManager.food_changed.connect(_on_food_changed)
	GameManager.time_changed.connect(_on_time_changed)
	GameManager.fuel_changed.connect(_on_fuel_changed)
	GameManager.school_delivered.connect(_on_school_delivered)
	GameManager.delivery_started.connect(_on_delivery_started)
	GameManager.mission_completed.connect(_on_mission_completed)
	GameManager.mission_failed.connect(_on_mission_failed)
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.season_changed.connect(_on_season_changed)
	GameManager.house_purchased.connect(_on_house_purchased)
	GameManager.vehicle_upgraded.connect(_on_vehicle_upgraded)
	GameManager.engine_damage_changed.connect(_on_engine_damage_changed)
	GameManager.tool_inventory_changed.connect(_on_tool_inventory_changed)

	player_car = get_tree().get_first_node_in_group("player") as CharacterBody3D
	player_pedestrian = get_tree().get_first_node_in_group("pedestrian") as CharacterBody3D
	if player_pedestrian and player_pedestrian.has_signal("mode_changed"):
		player_pedestrian.mode_changed.connect(_on_mode_changed)

	_setup_extra_dashboard_ui()
	_setup_prompt_ui()
	_setup_modals()
	_prepare_ui_tree(self)

	if walk_toggle_btn:
		walk_toggle_btn.pressed.connect(_on_walk_toggle_pressed)

	if steer_slider and player_car:
		steer_slider.value = player_car.steer_sensitivity
		steer_slider.value_changed.connect(_on_steer_slider_changed)
		_update_steer_label(player_car.steer_sensitivity)

	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)
	if menu_button:
		menu_button.pressed.connect(_on_menu_pressed)
	if claim_button:
		claim_button.pressed.connect(_on_claim_pressed)
	if next_level_button:
		next_level_button.pressed.connect(_on_next_level_pressed)

	if mission_modal:
		mission_modal.visible = false
	if toast_banner:
		toast_banner.visible = false
	if timer_label:
		timer_label.visible = false

	# Profil Driver aktif
	var drv = GameManager.get_active_driver()
	if driver_name and drv:
		driver_name.text = drv.get("name", "Pengawal Raja")
	if driver_status and drv:
		driver_status.text = "● " + drv.get("title", "Pengawal Kepercayaan")

	if driver_avatar and drv:
		var path = drv.get("portrait_path", "")
		if path != "" and ResourceLoader.exists(path):
			driver_avatar.texture = load(path) as Texture2D

	_on_food_changed(GameManager.food_condition)
	_on_time_changed(GameManager.time_left)
	_on_fuel_changed(GameManager.current_fuel, GameManager.max_fuel)
	_on_coins_changed(GameManager.coins)
	if schools_label:
		schools_label.text = "🏫 Target: %d/%d Sekolah" % [
			GameManager.schools_delivered_count,
			GameManager.total_schools
		]

	_create_interaction_prompt()
	_show_mission_briefing()

	if nav_guide:
		nav_guide.autowrap_mode = TextServer.AUTOWRAP_OFF
		nav_guide.add_theme_font_size_override("font_size", 15)
		nav_guide.add_theme_color_override("font_color", Color(1.0, 0.9, 0.25))
		var guide_style := StyleBoxFlat.new()
		guide_style.bg_color = Color(0.08, 0.36, 0.2, 0.98)
		guide_style.border_color = Color(0.25, 0.75, 0.4, 1.0)
		guide_style.set_border_width_all(1)
		guide_style.set_corner_radius_all(6)
		guide_style.content_margin_left = 10.0
		guide_style.content_margin_right = 10.0
		guide_style.content_margin_top = 3.0
		guide_style.content_margin_bottom = 3.0
		nav_guide.add_theme_stylebox_override("normal", guide_style)
		_refresh_navigation_guide()

	_on_time_changed(GameManager.time_left)
	_on_season_changed(int(GameManager.current_season))

	var cam = get_viewport().get_camera_3d()
	if cam and cam.has_signal("camera_mode_changed"):
		cam.camera_mode_changed.connect(_on_camera_mode_changed)

	# Mulai Countdown Animasi 3-2-1-GO!
	_start_race_countdown()

func _setup_extra_dashboard_ui() -> void:
	if not left_dashboard:
		return

	left_dashboard.custom_minimum_size = Vector2(250, 480)
	left_dashboard.size = Vector2(250, 480)

	if fuel_label:
		fuel_label.position = Vector2(14, 114)
		fuel_label.size = Vector2(222, 18)
		fuel_label.visible = true
		fuel_label.clip_text = false
		fuel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fuel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fuel_label.add_theme_font_size_override("font_size", 12)
	if fuel_bar:
		fuel_bar.position = Vector2(14, 136)
		fuel_bar.size = Vector2(222, 10)
		fuel_bar.visible = true
		fuel_bar.show_percentage = false
		fuel_bar.add_theme_stylebox_override("background", _create_fuel_bar_style(Color(0.16, 0.19, 0.23, 1.0)))
		fuel_bar.add_theme_stylebox_override("fill", _create_fuel_bar_style(Color(0.2, 0.85, 0.45, 1.0)))

	# 2. Indikator Kemajuan Sekolah
	schools_label = Label.new()
	schools_label.text = "🏫 Target: %d/%d Sekolah" % [GameManager.schools_delivered_count, GameManager.total_schools]
	schools_label.set_position(Vector2(14, 150))
	schools_label.add_theme_font_size_override("font_size", 12)
	schools_label.add_theme_color_override("font_color", Color(1.0, 1.0, 0.2, 1))
	left_dashboard.add_child(schools_label)

	# 3. Koin Perak Kerajaan (+5 per sekolah, Pajak 11%)
	coins_label = Label.new()
	coins_label.text = "🪙 Kas: %d Koin" % GameManager.coins
	coins_label.set_position(Vector2(14, 168))
	coins_label.set_size(Vector2(222, 20))
	coins_label.add_theme_font_size_override("font_size", 12)
	coins_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1))
	left_dashboard.add_child(coins_label)

	tool_inventory_label = Label.new()
	tool_inventory_label.name = "ToolInventoryLabel"
	tool_inventory_label.set_position(Vector2(14, 190))
	tool_inventory_label.set_size(Vector2(222, 38))
	tool_inventory_label.add_theme_font_size_override("font_size", 10)
	tool_inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_dashboard.add_child(tool_inventory_label)
	_refresh_tool_inventory_label()

	# Posisi slider & tombol naik-turun mobil
	if steer_val_label:
		steer_val_label.set_position(Vector2(14, 230))
	if steer_slider:
		steer_slider.set_position(Vector2(14, 250))
	if walk_toggle_btn:
		walk_toggle_btn.set_position(Vector2(14, 292))
		walk_toggle_btn.set_size(Vector2(222, 38))

	# 4. Tombol Season (Kemarau / Hujan / Malam)
	season_btn = Button.new()
	season_btn.text = "☀️ Musim: Kemarau"
	season_btn.set_position(Vector2(14, 332))
	season_btn.set_size(Vector2(222, 30))
	season_btn.add_theme_font_size_override("font_size", 13)
	season_btn.pressed.connect(_on_season_toggle_pressed)
	left_dashboard.add_child(season_btn)

	# 5. Grid Tombol Menu 2 Kolom x 3 Baris (Bengkel, Perkakas, Panduan, Rumah, Setting, Klakson)
	var btn_grid = GridContainer.new()
	btn_grid.columns = 2
	btn_grid.set_position(Vector2(14, 368))
	btn_grid.set_size(Vector2(222, 105))
	btn_grid.add_theme_constant_override("h_separation", 6)
	btn_grid.add_theme_constant_override("v_separation", 6)
	left_dashboard.add_child(btn_grid)

	bengkel_btn = Button.new()
	bengkel_btn.text = "🔧 Bengkel"
	bengkel_btn.custom_minimum_size = Vector2(108, 30)
	bengkel_btn.add_theme_font_size_override("font_size", 11)
	bengkel_btn.pressed.connect(func(): _open_modal(bengkel_modal))
	btn_grid.add_child(bengkel_btn)

	perkakas_btn = Button.new()
	perkakas_btn.text = "🛠️ Perkakas"
	perkakas_btn.custom_minimum_size = Vector2(108, 30)
	perkakas_btn.add_theme_font_size_override("font_size", 11)
	perkakas_btn.pressed.connect(func(): _open_modal(perkakas_modal))
	btn_grid.add_child(perkakas_btn)

	panduan_btn = Button.new()
	panduan_btn.text = "📖 Panduan"
	panduan_btn.custom_minimum_size = Vector2(108, 30)
	panduan_btn.add_theme_font_size_override("font_size", 11)
	panduan_btn.pressed.connect(func(): _open_modal(panduan_modal))
	btn_grid.add_child(panduan_btn)

	properti_btn = Button.new()
	properti_btn.text = "🏠 Rumah"
	properti_btn.custom_minimum_size = Vector2(108, 30)
	properti_btn.add_theme_font_size_override("font_size", 11)
	properti_btn.pressed.connect(func(): _open_modal(properti_modal))
	btn_grid.add_child(properti_btn)

	setting_btn = Button.new()
	setting_btn.text = "⚙️ Setting"
	setting_btn.custom_minimum_size = Vector2(108, 30)
	setting_btn.add_theme_font_size_override("font_size", 11)
	setting_btn.pressed.connect(func(): _open_modal(setting_modal))
	btn_grid.add_child(setting_btn)

	klakson_btn = Button.new()
	klakson_btn.text = "📢 Klakson"
	klakson_btn.custom_minimum_size = Vector2(108, 30)
	klakson_btn.add_theme_font_size_override("font_size", 11)
	klakson_btn.pressed.connect(_on_honk_pressed)
	btn_grid.add_child(klakson_btn)

	# 6. Tombol Ganti POV Kamera (Awal / Dalam Mobil / Chase)
	pov_cam_btn = Button.new()
	pov_cam_btn.text = "🎥 POV: Tinjauan Kota [C]"
	pov_cam_btn.set_position(Vector2(14, 437))
	pov_cam_btn.set_size(Vector2(222, 32))
	pov_cam_btn.add_theme_font_size_override("font_size", 11)
	pov_cam_btn.pressed.connect(_on_pov_cam_pressed)
	left_dashboard.add_child(pov_cam_btn)

	# 7. Tombol Buka Peta Penuh di bawah minimap
	map_toggle_btn = Button.new()
	map_toggle_btn.text = "🗺️ Buka Peta Besar [M]"
	map_toggle_btn.focus_mode = Control.FOCUS_NONE
	map_toggle_btn.set_position(Vector2(1040, 184))
	map_toggle_btn.set_size(Vector2(220, 28))
	map_toggle_btn.add_theme_font_size_override("font_size", 11)
	map_toggle_btn.pressed.connect(_on_map_toggle_pressed)
	add_child(map_toggle_btn)

func _create_fuel_bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	return style

func _start_race_countdown() -> void:
	var cd_panel = Panel.new()
	cd_panel.name = "CountdownOverlay"
	cd_panel.set_anchors_preset(Control.PRESET_CENTER)
	cd_panel.offset_left = -260
	cd_panel.offset_top = -135
	cd_panel.offset_right = 260
	cd_panel.offset_bottom = 135
	cd_panel.add_theme_stylebox_override("panel", _create_panel_style(Color(0.04, 0.08, 0.14, 0.94), Color(1.0, 0.8, 0.2, 0.95)))
	add_child(cd_panel)

	var cd_title = Label.new()
	cd_title.text = "👑 TITAH PERDANA RAJA ARI"
	cd_title.set_position(Vector2(10, 16))
	cd_title.set_size(Vector2(500, 24))
	cd_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_title.add_theme_font_size_override("font_size", 15)
	cd_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	cd_panel.add_child(cd_title)

	var cd_sub = Label.new()
	cd_sub.text = "Level %d • Distribusi MBG ke %d sekolah dimulai dalam:" % [GameManager.current_level, GameManager.total_schools]
	cd_sub.set_position(Vector2(10, 42))
	cd_sub.set_size(Vector2(500, 20))
	cd_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_sub.add_theme_font_size_override("font_size", 12)
	cd_sub.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	cd_panel.add_child(cd_sub)

	var num_label = Label.new()
	num_label.text = "3"
	num_label.set_position(Vector2(10, 72))
	num_label.set_size(Vector2(500, 110))
	num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_label.add_theme_font_size_override("font_size", 76)
	num_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	cd_panel.add_child(num_label)

	var t = create_tween()
	t.tween_interval(1.0)
	t.tween_callback(func():
		num_label.text = "2"
		num_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.1))
	)
	t.tween_interval(1.0)
	t.tween_callback(func():
		num_label.text = "1"
		num_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.1))
	)
	t.tween_interval(1.0)
	t.tween_callback(func():
		num_label.text = "BERANGKAT! 🚀"
		num_label.add_theme_font_size_override("font_size", 42)
		num_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.5))
		show_toast("🚀 TITAH RAJA DIMULAI! Kawal makanan ke %d sekolah sebelum waktu habis (05:00)!" % GameManager.total_schools, 4.0)
	)
	t.tween_interval(0.8)
	t.tween_property(cd_panel, "modulate:a", 0.0, 0.4)
	t.tween_callback(cd_panel.queue_free)

func _setup_prompt_ui() -> void:
	prompt_panel = Panel.new()
	prompt_panel.visible = false
	prompt_panel.custom_minimum_size = Vector2(460, 48)
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -230
	prompt_panel.offset_top = -110
	prompt_panel.offset_right = 230
	prompt_panel.offset_bottom = -62
	prompt_panel.add_theme_stylebox_override("panel", _create_panel_style(Color(0.08, 0.12, 0.18, 0.95), Color(1.0, 0.8, 0.2, 0.9)))
	add_child(prompt_panel)

	prompt_label = Label.new()
	prompt_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 13)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	prompt_panel.add_child(prompt_label)

func _setup_modals() -> void:
	panduan_modal = _build_panduan_modal()
	bengkel_modal = _build_bengkel_modal()
	perkakas_modal = _build_perkakas_modal()
	properti_modal = _build_properti_modal()
	setting_modal = _build_setting_modal()
	road_hazard_modal = _build_road_hazard_modal()

	add_child(panduan_modal)
	add_child(bengkel_modal)
	add_child(perkakas_modal)
	add_child(properti_modal)
	add_child(setting_modal)
	add_child(road_hazard_modal)

func _prepare_ui_tree(root: Node) -> void:
	for child in root.get_children():
		if child is Panel:
			(child as Panel).clip_contents = true
		if child is Label:
			var label := child as Label
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.clip_text = true
		_prepare_ui_tree(child)

func _open_modal(modal: Panel) -> void:
	_close_all_modals()
	if modal:
		modal.visible = true
		_refresh_modal_data()

func _close_all_modals() -> void:
	if panduan_modal: panduan_modal.visible = false
	if bengkel_modal: bengkel_modal.visible = false
	if perkakas_modal: perkakas_modal.visible = false
	if properti_modal: properti_modal.visible = false
	if setting_modal: setting_modal.visible = false
	if road_hazard_modal: road_hazard_modal.visible = false

func _has_any_modal_open() -> bool:
	return (panduan_modal and panduan_modal.visible) or \
		   (bengkel_modal and bengkel_modal.visible) or \
		   (perkakas_modal and perkakas_modal.visible) or \
		   (properti_modal and properti_modal.visible) or \
		   (setting_modal and setting_modal.visible) or \
		   (road_hazard_modal and road_hazard_modal.visible)

func _build_panduan_modal() -> Panel:
	var p = Panel.new()
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -340
	p.offset_top = -240
	p.offset_right = 340
	p.offset_bottom = 240
	p.add_theme_stylebox_override("panel", _create_panel_style(Color(0.05, 0.08, 0.14, 0.96), Color(0.2, 0.6, 0.9, 0.9)))

	var title = Label.new()
	title.text = "📖 PANDUAN TITAH RAJA ARI: MISI MBG"
	title.set_position(Vector2(20, 16))
	title.set_size(Vector2(640, 28))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	p.add_child(title)

	var scroll = ScrollContainer.new()
	scroll.set_position(Vector2(24, 52))
	scroll.set_size(Vector2(632, 325))
	p.add_child(scroll)

	var content = Label.new()
	content.custom_minimum_size = Vector2(610, 0)
	content.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_theme_font_size_override("font_size", 12)
	content.text = """🎮 KONTROL LENGKAP:
• [W] / [↑]: Maju; [S] / [↓]: Rem lalu mundur; [A]/[D] atau [←]/[→]: Belok
• [Spasi]: Rem Tangan
• [E]: Masuk / Keluar Mobil (Beralih ke mode Pejalan Kaki)
• [C] / [V]: Ganti Sudut Pandang Kamera (Tinjauan Awal / Dalam Mobil Full / Chase)
• [H]: Bunyikan Klakson Resmi MBG (Mobil NPC akan merespons!)
• Klik ranjau atau lubang untuk membuka panduan tindakan. Sekop dan Ember Aspal masing-masing hanya dapat digunakan satu kali.
• [M]: Buka / Tutup Peta Besar Kota Tenjo Island
• Di SPBU, turun dari mobil dengan [E], dekati pompa, lalu tekan [ENTER] untuk membeli bensin (10 Koin/L).
• Rumah pribadi dapat dibeli dari menu Properti seharga 2.500 Koin.
• [TAB]: Ganti mode kendali mobil (mode layar langsung / simulator)
• [ESC] / [O]: Buka Menu Pengaturan (Volume Audio, Sensitivitas, Mode Setir, Fullscreen)
• [R]: Mulai Ulang Misi dari Awal

🍱 ATURAN TITAH DISTRIBUSI MBG:
1. Ransum MBG siap dimuat. Timer 5 MENIT (05:00) aktif menghitung mundur!
2. Antar ransum ke 5 SEKOLAH berurutan (SDN 01, SDN 02, SMPN 01, SDN 03, Madrasah).
3. Batas Waktu 5 MENIT (05:00)! Jangan sampai bel istirahat berbunyi.
4. Jaga Kondisi Ransum > 80% untuk meraih bintang 3 ★★★ kehormatan istana!

🪙 UPAH & POTONGAN PAJAK OTOMATIS 11%:
• Setiap pengantaran sekolah menghasilkan upah kotor 5 Koin Perak.
• Potongan Pajak Kas Kerajaan sebesar 11% (-1 Koin) disetorkan otomatis untuk kas istana.
• Pengawal menerima bersih +4 Koin Perak ke dompet pribadi!

⛽ BAHAN BAKAR & FASILITAS KOTA:
• Kapasitas tangki kendaraan: 40 Liter.
• Jika bensin menipis, kunjungi Pom Bensin Tenjo dan beli bensin seharga 10 Koin/Liter.
• Kunjungi Bengkel untuk upgrade Mesin, Turbo, Handling, dan Armor.
• Jika kondisi mesin turun setelah melindas lubang, pulihkan melalui peningkatan mesin di Bengkel dengan biaya normal.
• Beli Rumah Mewah Tenjo seharga 2.500 Koin sebagai simbol keberhasilan pengawal!
• Season Malam: Lampu jalanan menyala, lampu sorot mobil aktif, dan Kuburan Keramat bercahaya gaib."""
	scroll.add_child(content)

	var close_btn = Button.new()
	close_btn.text = "Tutup Panduan [ESC]"
	close_btn.set_position(Vector2(240, 390))
	close_btn.set_size(Vector2(200, 36))
	close_btn.pressed.connect(_close_all_modals)
	p.add_child(close_btn)

	return p

func _build_road_hazard_modal() -> Panel:
	var panel := Panel.new()
	panel.name = "RoadHazardModal"
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -210
	panel.offset_top = -105
	panel.offset_right = 210
	panel.offset_bottom = 105
	panel.add_theme_stylebox_override("panel", _create_panel_style(Color(0.04, 0.08, 0.12, 0.98), Color(1.0, 0.72, 0.12, 1.0)))

	var title := Label.new()
	title.name = "HazardTitle"
	title.set_position(Vector2(16, 14))
	title.set_size(Vector2(388, 30))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	panel.add_child(title)

	var guide := Label.new()
	guide.name = "HazardGuide"
	guide.set_position(Vector2(20, 50))
	guide.set_size(Vector2(380, 48))
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.add_theme_font_size_override("font_size", 12)
	panel.add_child(guide)

	var action_button := Button.new()
	action_button.name = "HazardActionButton"
	action_button.set_position(Vector2(30, 112))
	action_button.set_size(Vector2(230, 34))
	action_button.pressed.connect(_on_hazard_action_pressed)
	panel.add_child(action_button)
	hazard_action_button = action_button

	var close_button := Button.new()
	close_button.text = "Tutup"
	close_button.set_position(Vector2(274, 112))
	close_button.set_size(Vector2(106, 34))
	close_button.pressed.connect(_close_road_hazard_modal)
	panel.add_child(close_button)
	return panel

func _build_setting_modal() -> Panel:
	var p = Panel.new()
	p.name = "SettingModal"
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -310
	p.offset_top = -230
	p.offset_right = 310
	p.offset_bottom = 230
	p.add_theme_stylebox_override("panel", _create_panel_style(Color(0.06, 0.1, 0.16, 0.97), Color(0.3, 0.7, 1.0, 0.9)))

	var title = Label.new()
	title.text = "⚙️ PENGATURAN PERMAINAN (SETTINGS)"
	title.set_position(Vector2(20, 14))
	title.set_size(Vector2(580, 26))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	p.add_child(title)

	# 1. Audio
	var audio_sec = Label.new()
	audio_sec.text = "🔊 PENGATURAN AUDIO & SUARA"
	audio_sec.set_position(Vector2(30, 48))
	audio_sec.add_theme_font_size_override("font_size", 13)
	audio_sec.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	p.add_child(audio_sec)

	var master_lbl = Label.new()
	master_lbl.text = "Volume Master: %d%%" % int(AudioManager.master_volume * 100)
	master_lbl.set_position(Vector2(30, 72))
	master_lbl.add_theme_font_size_override("font_size", 11)
	p.add_child(master_lbl)

	var master_slider = HSlider.new()
	master_slider.set_position(Vector2(210, 72))
	master_slider.set_size(Vector2(240, 20))
	master_slider.min_value = 0.0
	master_slider.max_value = 1.0
	master_slider.step = 0.05
	master_slider.value = AudioManager.master_volume
	master_slider.value_changed.connect(func(v):
		AudioManager.set_master_volume(v)
		master_lbl.text = "Volume Master: %d%%" % int(v * 100)
	)
	p.add_child(master_slider)

	var sfx_lbl = Label.new()
	sfx_lbl.text = "Volume efek suara: %d%%" % int(AudioManager.sfx_volume * 100)
	sfx_lbl.set_position(Vector2(30, 102))
	sfx_lbl.add_theme_font_size_override("font_size", 11)
	p.add_child(sfx_lbl)

	var sfx_slider = HSlider.new()
	sfx_slider.set_position(Vector2(210, 102))
	sfx_slider.set_size(Vector2(240, 20))
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.value = AudioManager.sfx_volume
	sfx_slider.value_changed.connect(func(v):
		AudioManager.set_sfx_volume(v)
		sfx_lbl.text = "Volume efek suara: %d%%" % int(v * 100)
	)
	p.add_child(sfx_slider)

	var mute_btn = Button.new()
	mute_btn.text = "🔊 Mute: OFF" if not AudioManager.is_muted else "🔇 Mute: ON"
	mute_btn.set_position(Vector2(465, 74))
	mute_btn.set_size(Vector2(130, 36))
	mute_btn.add_theme_font_size_override("font_size", 10)
	mute_btn.pressed.connect(func():
		AudioManager.set_muted(!AudioManager.is_muted)
		mute_btn.text = "🔊 Mute: OFF" if not AudioManager.is_muted else "🔇 Mute: ON"
	)
	p.add_child(mute_btn)

	# 2. Kemudi
	var ctrl_sec = Label.new()
	ctrl_sec.text = "🏎️ PENGATURAN KEMUDI & KENDALI"
	ctrl_sec.set_position(Vector2(30, 172))
	ctrl_sec.add_theme_font_size_override("font_size", 13)
	ctrl_sec.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	p.add_child(ctrl_sec)

	var steer_lbl = Label.new()
	var cur_steer = 1.0
	if player_car: cur_steer = player_car.steer_sensitivity
	steer_lbl.text = "Sensitivitas Setir: %.1fx" % cur_steer
	steer_lbl.set_position(Vector2(30, 198))
	steer_lbl.add_theme_font_size_override("font_size", 11)
	p.add_child(steer_lbl)

	var steer_sld = HSlider.new()
	steer_sld.set_position(Vector2(210, 198))
	steer_sld.set_size(Vector2(240, 20))
	steer_sld.min_value = 0.4
	steer_sld.max_value = 2.2
	steer_sld.step = 0.1
	steer_sld.value = cur_steer
	steer_sld.value_changed.connect(func(v):
		if player_car:
			player_car.steer_sensitivity = v
		steer_lbl.text = "Sensitivitas Setir: %.1fx" % v
	)
	p.add_child(steer_sld)

	var mode_btn = Button.new()
	mode_btn.text = "🏎️ Ganti Mode Setir (TAB)"
	mode_btn.set_position(Vector2(465, 190))
	mode_btn.set_size(Vector2(130, 36))
	mode_btn.add_theme_font_size_override("font_size", 10)
	mode_btn.pressed.connect(func():
		if player_car and player_car.has_method("toggle_control_mode"):
			player_car.toggle_control_mode()
	)
	p.add_child(mode_btn)

	# 3. Tampilan Layar
	var disp_sec = Label.new()
	disp_sec.text = "🖥️ TAMPILAN & GRAFIS"
	disp_sec.set_position(Vector2(30, 240))
	disp_sec.add_theme_font_size_override("font_size", 13)
	disp_sec.add_theme_color_override("font_color", Color(0.3, 0.9, 1.0))
	p.add_child(disp_sec)

	var fs_btn = Button.new()
	var is_fs = (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	fs_btn.text = "🖥️ Layar Penuh (Fullscreen)" if not is_fs else "🪟 Mode Jendela (Windowed)"
	fs_btn.set_position(Vector2(30, 266))
	fs_btn.set_size(Vector2(250, 34))
	fs_btn.add_theme_font_size_override("font_size", 11)
	fs_btn.pressed.connect(func():
		var cur_mode = DisplayServer.window_get_mode()
		if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			fs_btn.text = "🖥️ Layar Penuh (Fullscreen)"
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			fs_btn.text = "🪟 Mode Jendela (Windowed)"
	)
	p.add_child(fs_btn)

	var close_btn = Button.new()
	close_btn.text = "✓ Simpan & Tutup [ESC]"
	close_btn.set_position(Vector2(210, 375))
	close_btn.set_size(Vector2(200, 36))
	close_btn.pressed.connect(_close_all_modals)
	p.add_child(close_btn)

	return p

func _build_bengkel_modal() -> Panel:
	var p = Panel.new()
	p.name = "BengkelModal"
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -300
	p.offset_top = -220
	p.offset_right = 300
	p.offset_bottom = 220
	p.add_theme_stylebox_override("panel", _create_panel_style(Color(0.06, 0.10, 0.16, 0.96), Color(1.0, 0.65, 0.1, 0.9)))

	var title = Label.new()
	title.text = "🔧 BENGKEL ARMADA MBG KERAJAAN"
	title.set_position(Vector2(20, 14))
	title.set_size(Vector2(560, 26))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	p.add_child(title)

	var sub = Label.new()
	sub.name = "BengkelSub"
	sub.text = "Kas Pengawal: %d Koin | Tingkatkan Performa Kendaraan" % GameManager.coins
	sub.set_position(Vector2(20, 40))
	sub.set_size(Vector2(560, 20))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))
	p.add_child(sub)

	var parts = [
		{"id": "engine", "name": "🚀 Mesin Utama", "desc": "Top Speed +10% / Level", "cost": 300, "y": 70},
		{"id": "turbo", "name": "⚡ Modul Turbo", "desc": "Akselerasi +15% / Level", "cost": 350, "y": 130},
		{"id": "handling", "name": "🧭 Kemudi & Rem", "desc": "Sensitivitas & Grip +15% / Level", "cost": 250, "y": 190},
		{"id": "armor", "name": "🛡️ Pelindung Ransum", "desc": "Ketahanan Makanan +20% / Level", "cost": 400, "y": 250}
	]

	for item in parts:
		var lbl = Label.new()
		lbl.name = "Lbl_" + item["id"]
		lbl.set_position(Vector2(30, item["y"]))
		lbl.set_size(Vector2(360, 48))
		lbl.add_theme_font_size_override("font_size", 12)
		p.add_child(lbl)

		var up_btn = Button.new()
		up_btn.name = "BtnUp_" + item["id"]
		up_btn.set_position(Vector2(410, item["y"] + 6))
		up_btn.set_size(Vector2(160, 32))
		up_btn.add_theme_font_size_override("font_size", 11)
		var part_id = item["id"]
		up_btn.pressed.connect(func(): _on_upgrade_part_pressed(part_id))
		p.add_child(up_btn)

	var close_btn = Button.new()
	close_btn.text = "Tutup Bengkel"
	close_btn.set_position(Vector2(210, 365))
	close_btn.set_size(Vector2(180, 34))
	close_btn.pressed.connect(_close_all_modals)
	p.add_child(close_btn)

	return p

func _build_perkakas_modal() -> Panel:
	var p = Panel.new()
	p.name = "PerkakasModal"
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -290
	p.offset_top = -200
	p.offset_right = 290
	p.offset_bottom = 200
	p.add_theme_stylebox_override("panel", _create_panel_style(Color(0.06, 0.11, 0.16, 0.96), Color(0.2, 0.8, 0.6, 0.9)))

	var title = Label.new()
	title.text = "🛠️ TOKO PERKAKAS JALANAN TENJO"
	title.set_position(Vector2(20, 14))
	title.set_size(Vector2(540, 26))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(0.3, 1.0, 0.6))
	p.add_child(title)

	var sub = Label.new()
	sub.name = "PerkakasSub"
	sub.text = "Kas: %d Koin | Perkakas sekali pakai; klik ranjau atau lubang untuk melihat tindakan" % GameManager.coins
	sub.set_position(Vector2(20, 40))
	sub.set_size(Vector2(540, 20))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.8, 0.95, 1.0))
	p.add_child(sub)

	var tools = [
		{"id": "sekop", "y": 75},
		{"id": "aspal", "y": 165}
	]

	for t in tools:
		var lbl = Label.new()
		lbl.name = "LblTool_" + t["id"]
		lbl.set_position(Vector2(28, t["y"]))
		lbl.set_size(Vector2(350, 60))
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(lbl)

		var buy_btn = Button.new()
		buy_btn.name = "BtnBuyTool_" + t["id"]
		buy_btn.set_position(Vector2(395, t["y"] + 10))
		buy_btn.set_size(Vector2(160, 34))
		buy_btn.add_theme_font_size_override("font_size", 11)
		var tool_id = t["id"]
		buy_btn.pressed.connect(func(): _on_tool_button_pressed(tool_id))
		p.add_child(buy_btn)

	var close_btn = Button.new()
	close_btn.text = "Tutup Toko"
	close_btn.set_position(Vector2(200, 340))
	close_btn.set_size(Vector2(180, 34))
	close_btn.pressed.connect(_close_all_modals)
	p.add_child(close_btn)

	return p

func _build_properti_modal() -> Panel:
	var p = Panel.new()
	p.name = "PropertiModal"
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -260
	p.offset_top = -170
	p.offset_right = 260
	p.offset_bottom = 170
	p.add_theme_stylebox_override("panel", _create_panel_style(Color(0.06, 0.12, 0.18, 0.96), Color(0.85, 0.7, 0.2, 0.9)))

	var title = Label.new()
	title.text = "🏠 PROPERTI RUMAH PRIBADI PENGAWAL"
	title.set_position(Vector2(20, 16))
	title.set_size(Vector2(480, 26))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.2))
	p.add_child(title)

	var desc = Label.new()
	desc.name = "HouseDesc"
	desc.set_position(Vector2(24, 52))
	desc.set_size(Vector2(472, 160))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 12)
	p.add_child(desc)

	var action_btn = Button.new()
	action_btn.name = "BtnBuyHouse"
	action_btn.set_position(Vector2(140, 230))
	action_btn.set_size(Vector2(240, 38))
	action_btn.pressed.connect(_on_buy_house_modal_pressed)
	p.add_child(action_btn)

	var close_btn = Button.new()
	close_btn.text = "Tutup"
	close_btn.set_position(Vector2(170, 280))
	close_btn.set_size(Vector2(180, 30))
	close_btn.pressed.connect(_close_all_modals)
	p.add_child(close_btn)

	return p

func _create_panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 10
	return sb

func _refresh_modal_data() -> void:
	# Refresh Bengkel
	if bengkel_modal:
		var sub = bengkel_modal.get_node_or_null("BengkelSub") as Label
		if sub:
			sub.text = "Kas: %d Koin | Tabrakan mengurangi kondisi mesin; pulihkan melalui upgrade" % GameManager.coins

		for part_id in GameManager.vehicle_upgrades.keys():
			var lvl = GameManager.vehicle_upgrades[part_id]
			var cost = GameManager.upgrade_costs.get(part_id, 300)
			var lbl = bengkel_modal.get_node_or_null("Lbl_" + part_id) as Label
			var btn = bengkel_modal.get_node_or_null("BtnUp_" + part_id) as Button

			if lbl:
				var part_name = "Mesin" if part_id == "engine" else ("Turbo" if part_id == "turbo" else ("Handling" if part_id == "handling" else "Armor"))
				if part_id == "engine":
					lbl.text = "%s (Upgrade %d/3, kondisi %d/3)\nEfek: +%d%% kecepatan" % [part_name, lvl, 3 - GameManager.engine_damage, lvl * 10]
				else:
					lbl.text = "%s (Level %d/3)\nEfek: +%d%% performa armada" % [part_name, lvl, lvl * 15]
			if btn:
				if part_id == "engine" and GameManager.engine_damage > 0:
					btn.disabled = GameManager.coins < cost
					btn.text = "Pulihkan Mesin (%d Koin)" % cost
					btn.modulate = Color(1.0, 0.85, 0.2) if GameManager.coins >= cost else Color(1.0, 0.4, 0.4)
				elif lvl >= 3:
					btn.text = "✓ MAKSIMAL"
					btn.disabled = true
					btn.modulate = Color(0.3, 1.0, 0.4)
				else:
					btn.disabled = false
					btn.text = "Tingkatkan (%d Koin)" % cost
					btn.modulate = Color(1.0, 0.85, 0.2) if GameManager.coins >= cost else Color(1.0, 0.4, 0.4)

	# Refresh Toko Perkakas
	if perkakas_modal:
		var sub = perkakas_modal.get_node_or_null("PerkakasSub") as Label
		if sub:
			sub.text = "Kas: %d Koin | Perkakas habis setelah satu kali penggunaan" % GameManager.coins

		for tool_id in GameManager.tools_catalog.keys():
			var data = GameManager.tools_catalog[tool_id]
			var quantity: int = int(GameManager.owned_tools.get(tool_id, 0))
			var lbl = perkakas_modal.get_node_or_null("LblTool_" + tool_id) as Label
			var btn = perkakas_modal.get_node_or_null("BtnBuyTool_" + tool_id) as Button

			if lbl:
				var tool_icon: String = "🪓" if tool_id == "sekop" else "🪣"
				var item_desc: String = "Aspal" if tool_id == "aspal" else data["name"]
				lbl.text = "%s %s — %dx (%d Koin)\n%s" % [tool_icon, item_desc, quantity, data["price"], data["desc"]]
			if btn:
				btn.disabled = GameManager.coins < data["price"]
				btn.text = "Beli 1x (%d Koin)" % data["price"]
				btn.modulate = Color(1.0, 0.85, 0.2) if GameManager.coins >= data["price"] else Color(1.0, 0.4, 0.4)

	# Refresh Properti Rumah
	if properti_modal:
		var desc = properti_modal.get_node_or_null("HouseDesc") as Label
		var btn = properti_modal.get_node_or_null("BtnBuyHouse") as Button
		if desc:
			if GameManager.owns_house:
				desc.text = "👑 STATUS: LUNAS & HAK MILIK RESMI!\n\nSelamat Pengawal Raja Ari! Rumah pribadi asri berhalaman luas di Tenjo Island telah resmi menjadi tempat peristirahatan dan garasi armada MBG Anda."
				desc.modulate = Color(0.3, 1.0, 0.5)
			else:
				desc.text = "🏡 Vila Mewah Tenjo Island\nLokasi: Jalan Lingkar Selatan (Dekat SPBU)\nHarga: 2.500 Koin Perak\n\nHunian prestisius dengan halaman asri dan tiang bendera merah putih khusus pengawal kepercayaan istana."
				desc.modulate = Color(1.0, 0.9, 0.4)
		if btn:
			if GameManager.owns_house:
				btn.text = "✓ RUMAH SUDAH DIMILIKI"
				btn.disabled = true
				btn.modulate = Color(0.3, 1.0, 0.4)
			else:
				btn.disabled = false
				btn.text = "💰 Beli Rumah (2.500 Koin)"
				btn.modulate = Color(1.0, 0.85, 0.2) if GameManager.coins >= 2500 else Color(1.0, 0.4, 0.4)

func _on_tool_button_pressed(tool_id: String) -> void:
	if GameManager.buy_tool(tool_id):
		_refresh_modal_data()
		_refresh_tool_inventory_label()
		show_toast("Berhasil membeli %s 1x. Klik bahaya jalan untuk menggunakannya." % GameManager.tools_catalog[tool_id]["name"], 3.5)
	else:
		show_toast("Koin tidak cukup untuk membeli perkakas ini.", 3.0)

func _on_engine_damage_changed(_damage: int) -> void:
	_refresh_modal_data()

func _use_nearest_road_tool() -> void:
	var nearest_hazard: Node
	var nearest_distance := 6.0
	for node in get_tree().get_nodes_in_group("road_hazards"):
		if not (node is Node3D) or not node.has_method("use_tool"):
			continue
		var hazard := node as Node3D
		var actor: Node3D = player_pedestrian if player_pedestrian and player_pedestrian.is_active else player_car
		if not actor:
			return
		var distance := actor.global_position.distance_to(hazard.global_position)
		if distance < nearest_distance:
			nearest_hazard = node
			nearest_distance = distance
	if nearest_hazard:
		_show_road_hazard_modal(nearest_hazard)
	else:
		show_toast("Tidak ada ranjau atau lubang di dekat Anda.", 2.5)

func _on_upgrade_part_pressed(part_id: String) -> void:
	var success = GameManager.upgrade_vehicle_part(part_id)
	if success:
		show_toast("🔧 Upgrade %s berhasil ditingkatkan!" % part_id.capitalize(), 3.0)
		_refresh_modal_data()
	else:
		show_toast("💰 Koin kurang atau upgrade sudah maksimal!", 3.0)

func _on_buy_tool_pressed(tool_id: String) -> void:
	var success = GameManager.buy_tool(tool_id)
	if success:
		show_toast("🛠️ %s 1x berhasil dibeli." % GameManager.tools_catalog[tool_id]["name"], 3.5)
		_refresh_tool_inventory_label()
		_refresh_modal_data()
	else:
		show_toast("💰 Koin kurang untuk membeli perkakas ini!", 3.0)

func _on_tool_inventory_changed() -> void:
	_refresh_tool_inventory_label()
	_refresh_modal_data()

func _refresh_tool_inventory_label() -> void:
	if not tool_inventory_label:
		return
	tool_inventory_label.text = "🧰 Perkakas: 🪓 Sekop %dx  |  🪣 Aspal %dx" % [
		int(GameManager.owned_tools.get("sekop", 0)),
		int(GameManager.owned_tools.get("aspal", 0))
	]

func _show_road_hazard_modal(hazard: Node) -> void:
	if not road_hazard_modal or not is_instance_valid(hazard):
		return
	selected_hazard = hazard
	var is_mine: bool = hazard.is_in_group("land_mine")
	var tool_id: String = "sekop" if is_mine else "aspal"
	var tool_name: String = "Sekop Taktis" if is_mine else "Ember Aspal"
	var icon: String = "🪓" if is_mine else "🪣"
	var quantity: int = int(GameManager.owned_tools.get(tool_id, 0))
	var title := road_hazard_modal.get_node("HazardTitle") as Label
	var guide := road_hazard_modal.get_node("HazardGuide") as Label
	title.text = "⚠ Ranjau terdeteksi" if is_mine else "⚠ Jalan berlubang"
	if is_mine:
		guide.text = "Gunakan Sekop Taktis untuk menjinakkan ranjau. Setelah dijinakkan, ranjau aman dilewati 1 kali."
		hazard_action_button.text = "🪓 Jinakkan ranjau (%dx)" % quantity if quantity > 0 else "Beli Sekop Taktis"
	else:
		guide.text = "Aspal menambal lubang selama 3 detik. Benturan menurunkan kondisi mesin."
		hazard_action_button.text = "%s Gunakan (%dx)" % [icon, quantity] if quantity > 0 else "Beli %s" % tool_name
	hazard_action_button.set_meta("tool_id", tool_id)
	road_hazard_modal.visible = true

func _on_hazard_action_pressed() -> void:
	if not is_instance_valid(selected_hazard):
		_close_road_hazard_modal()
		return
	var tool_id: String = str(hazard_action_button.get_meta("tool_id", ""))
	if int(GameManager.owned_tools.get(tool_id, 0)) <= 0:
		_close_road_hazard_modal()
		_open_modal(perkakas_modal)
		show_toast("Beli %s di menu Perkakas untuk menyelesaikan masalah ini." % GameManager.tools_catalog[tool_id]["name"], 3.0)
		return
	if selected_hazard.has_method("use_tool") and bool(selected_hazard.call("use_tool", tool_id)):
		_close_road_hazard_modal()
	else:
		show_toast("Perkakas tidak dapat digunakan pada bahaya ini.", 2.5)

func _close_road_hazard_modal() -> void:
	if road_hazard_modal:
		road_hazard_modal.visible = false
	selected_hazard = null

func _try_open_hazard_popup(screen_position: Vector2) -> void:
	if _has_any_modal_open():
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var ray_start := camera.project_ray_origin(screen_position)
	var ray_end := ray_start + camera.project_ray_normal(screen_position) * 250.0
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collide_with_areas = true
	query.collision_mask = 16 | 32
	var hit := get_viewport().get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider := hit.get("collider") as Node
	if collider and collider.is_in_group("road_hazards"):
		_show_road_hazard_modal(collider)
		get_viewport().set_input_as_handled()

func _on_buy_house_modal_pressed() -> void:
	var success = GameManager.buy_house()
	if success:
		show_toast("🏠 SELAMAT! Anda resmi menjadi pemilik Rumah Mewah Tenjo Island!", 4.0)
		_refresh_modal_data()
	else:
		show_toast("💰 Koin kurang! Butuh 2.500 koin untuk membeli rumah ini.", 3.0)

func _on_house_purchased() -> void:
	_refresh_modal_data()
	if properti_btn:
		properti_btn.text = "🏠 Rumah (Milik)"
		properti_btn.modulate = Color(0.3, 1.0, 0.4)

func _on_vehicle_upgraded(_part_name: String, _new_lvl: int) -> void:
	_refresh_modal_data()

func _on_honk_pressed() -> void:
	if player_car and player_car.has_method("trigger_horn"):
		player_car.trigger_horn()
	else:
		show_toast("Pengemudi belum berada di dalam mobil.", 1.5)

func _on_map_toggle_pressed() -> void:
	var minimap = get_node_or_null("Minimap")
	if minimap and minimap.has_method("toggle_map_size"):
		minimap.toggle_map_size()

func _on_pov_cam_pressed() -> void:
	var cam = get_viewport().get_camera_3d()
	if cam and cam.has_method("toggle_camera_mode"):
		cam.toggle_camera_mode()

func _on_camera_mode_changed(mode_name: String) -> void:
	if pov_cam_btn:
		pov_cam_btn.text = "🎥 " + mode_name + " [C]"

func _on_season_toggle_pressed() -> void:
	GameManager.toggle_season()

func _on_season_changed(season_int: int) -> void:
	if season_btn:
		if season_int == GameManager.Season.HUJAN:
			season_btn.text = "🌧️ Musim: Hujan"
			show_toast("🌧️ Cuaca: Musim Hujan! Jalanan basah dan licin, rem lebih hati-hati.", 3.5)
		elif season_int == GameManager.Season.MALAM:
			season_btn.text = "🌙 Musim: Malam"
			show_toast("🌙 Cuaca: Musim Malam! Lampu sorot mobil aktif, area Kuburan Keramat bercahaya gaib.", 3.5)
		else:
			season_btn.text = "☀️ Musim: Kemarau"
			show_toast("☀️ Cuaca: Musim Kemarau! Jalanan kering dan cerah.", 3.0)

func _process(_delta: float) -> void:
	if player_car and steer_slider and steer_slider.value != player_car.steer_sensitivity:
		steer_slider.value = player_car.steer_sensitivity
		_update_steer_label(player_car.steer_sensitivity)
	_update_interaction_prompt()

func _create_interaction_prompt() -> void:
	interaction_prompt = Label.new()
	interaction_prompt.name = "InteractionPrompt"
	interaction_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interaction_prompt.offset_left = -300.0
	interaction_prompt.offset_top = -76.0
	interaction_prompt.offset_right = 300.0
	interaction_prompt.offset_bottom = -28.0
	interaction_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interaction_prompt.add_theme_font_size_override("font_size", 18)
	interaction_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interaction_prompt.clip_text = true
	interaction_prompt.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	interaction_prompt.add_theme_color_override("font_shadow_color", Color(0.04, 0.04, 0.08, 1.0))
	interaction_prompt.add_theme_constant_override("shadow_offset_x", 2)
	interaction_prompt.add_theme_constant_override("shadow_offset_y", 2)
	var prompt_style := StyleBoxFlat.new()
	prompt_style.bg_color = Color(0.08, 0.36, 0.2, 0.96)
	prompt_style.set_corner_radius_all(8)
	prompt_style.content_margin_left = 12.0
	prompt_style.content_margin_right = 12.0
	interaction_prompt.add_theme_stylebox_override("normal", prompt_style)
	interaction_prompt.visible = false
	add_child(interaction_prompt)

func _update_interaction_prompt() -> void:
	if not interaction_prompt:
		return

	var actor: Node3D = player_car
	if player_pedestrian and player_pedestrian.is_active:
		actor = player_pedestrian
	if not actor:
		interaction_prompt.visible = false
		return

	for zone in get_tree().get_nodes_in_group("delivery_zone"):
		if not (zone is Area3D) or not zone.overlaps_body(actor):
			continue
		if zone.zone_type == zone.ZoneType.SPBU:
			if not (player_pedestrian and player_pedestrian.is_active):
				interaction_prompt.text = "Untuk membeli bensin, turun dari mobil [E]"
			elif GameManager.current_fuel >= GameManager.max_fuel:
				interaction_prompt.text = "Tangki penuh — bensin tidak perlu dibeli"
			else:
				interaction_prompt.text = "Tekan ENTER untuk beli 1 L bensin (10 Koin)"
			interaction_prompt.visible = true
			return
		if zone.can_interact(actor):
			if zone.zone_type == zone.ZoneType.SPPG:
				interaction_prompt.text = "Tekan ENTER untuk ambil MBG"
			else:
				var school_name: String = GameManager.schools_data[zone.school_index]["name"]
				interaction_prompt.text = "Tekan ENTER untuk antar MBG ke %s" % school_name
			interaction_prompt.visible = true
			return
	interaction_prompt.visible = false

func _show_mission_briefing() -> void:
	briefing_backdrop = ColorRect.new()
	briefing_backdrop.name = "MissionBriefingBackdrop"
	briefing_backdrop.color = Color(0.02, 0.04, 0.08, 0.78)
	briefing_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	briefing_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(briefing_backdrop)

	mission_briefing = Panel.new()
	mission_briefing.name = "MissionBriefing"
	mission_briefing.set_anchors_preset(Control.PRESET_CENTER)
	mission_briefing.offset_left = -350.0
	mission_briefing.offset_top = -300.0
	mission_briefing.offset_right = 350.0
	mission_briefing.offset_bottom = 300.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.06, 0.12, 1.0)
	panel_style.border_color = Color(1.0, 0.82, 0.2, 1.0)
	panel_style.set_border_width_all(4)
	panel_style.set_corner_radius_all(0)
	mission_briefing.add_theme_stylebox_override("panel", panel_style)
	add_child(mission_briefing)

	var title := Label.new()
	title.text = "TITAH RAJA ARI: RUTE PENGIRIMAN"
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = 24.0
	title.offset_top = 18.0
	title.offset_right = -24.0
	title.offset_bottom = 58.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
	mission_briefing.add_child(title)

	var route := RichTextLabel.new()
	route.bbcode_enabled = true
	route.text = (
		"[b]Lima sekolah tujuan (antar sesuai urutan):[/b]\n%s"
		+ "\n\n[b]Cara bermain:[/b]"
		+ "\n• Turun dari mobil, berjalan ke SPPG, lalu tekan "
		+ "[color=yellow]ENTER[/color] untuk mengambil MBG."
		+ "\n• Tekan [color=yellow]E[/color] di dekat mobil untuk masuk kembali."
		+ "\n• Ikuti panah dan minimap menuju sekolah berikutnya."
		+ "\n• Masuk ke zona sekolah lalu tekan [color=yellow]ENTER[/color] untuk menyerahkan MBG."
		+ "\n• Kendali mobil: WASD / tombol panah. Rem tangan: Spasi."
	) % GameManager.get_school_route_text()
	route.set_anchors_preset(Control.PRESET_FULL_RECT)
	route.offset_left = 34.0
	route.offset_top = 78.0
	route.offset_right = -34.0
	route.offset_bottom = -82.0
	route.add_theme_font_size_override("normal_font_size", 19)
	route.add_theme_color_override("default_color", Color(0.92, 0.95, 1.0))
	mission_briefing.add_child(route)

	var start_button := Button.new()
	start_button.text = "MENGERTI, MULAI MISI"
	start_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	start_button.offset_left = -150.0
	start_button.offset_top = -66.0
	start_button.offset_right = 150.0
	start_button.offset_bottom = -20.0
	start_button.add_theme_font_size_override("font_size", 20)
	start_button.pressed.connect(_on_briefing_confirmed)
	mission_briefing.add_child(start_button)
	start_button.grab_focus()

	get_tree().paused = true

func _on_briefing_confirmed() -> void:
	get_tree().paused = false
	if player_car and player_car.has_method("play_engine_start_sound"):
		player_car.play_engine_start_sound()
	if mission_briefing:
		mission_briefing.queue_free()
	if briefing_backdrop:
		briefing_backdrop.queue_free()

	_check_proximity_prompts()

func _check_proximity_prompts() -> void:
	if not prompt_panel or not prompt_label:
		return

	var active_body = player_pedestrian if (player_pedestrian and player_pedestrian.visible) else player_car
	if not active_body:
		prompt_panel.visible = false
		return

	var p_pos = active_body.global_position

	# Cek kedekatan Pom Bensin Tenjo.
	var spbu_dist = p_pos.distance_to(Vector3(16.0, 0.15, 10.0))
	if spbu_dist <= 14.0:
		prompt_panel.visible = true
		if GameManager.current_fuel < GameManager.max_fuel:
			prompt_label.text = "⛽ POM BENSIN TENJO | Turun [E], tekan [ENTER] untuk beli 1 L (10 Koin)"
		else:
			prompt_label.text = "⛽ POM BENSIN TENJO: Tangki sudah penuh."
		return

	# Cek kedekatan Rumah Pribadi (Vector3(26.0, 0.15, 42.0))
	var house_dist = p_pos.distance_to(Vector3(26.0, 0.15, 42.0))
	if house_dist <= 12.0:
		prompt_panel.visible = true
		if GameManager.owns_house:
			prompt_label.text = "🏠 RUMAH PRIBADI PENGAWAL RAJA ARI [HAK MILIK LUNAS]"
		else:
			prompt_label.text = "🏡 RUMAH MEWAH DIJUAL (2.500 Koin) | Tekan [B] untuk Beli Sekarang!"
			if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_B):
				_on_buy_house_modal_pressed()
		return

	# Cek kedekatan Kuburan Keramat (Vector3(-16.0, 0.15, -26.0))
	var grave_dist = p_pos.distance_to(Vector3(-16.0, 0.15, -26.0))
	if grave_dist <= 14.0:
		prompt_panel.visible = true
		if GameManager.current_season == GameManager.Season.MALAM:
			prompt_label.text = "🪦 KUBURAN LELUHUR TENJO: Lentera hijau menyala misterius di malam hari..."
		else:
			prompt_label.text = "🪦 KUBURAN LELUHUR TENJO: Makam bersejarah para pejuang pulau."
		return

	prompt_panel.visible = false

func _on_steer_slider_changed(val: float) -> void:
	if player_car:
		player_car.steer_sensitivity = val
	_update_steer_label(val)

func _update_steer_label(val: float) -> void:
	if steer_val_label:
		steer_val_label.text = "Sensitivitas Setir: %.1fx" % val

func show_toast(msg: String, duration: float = 3.5) -> void:
	if not toast_banner or not toast_label:
		return
	toast_label.text = msg
	toast_banner.visible = true
	toast_banner.modulate.a = 1.0

	if toast_tween and toast_tween.is_running():
		toast_tween.kill()

	toast_tween = create_tween()
	toast_tween.tween_interval(duration)
	toast_tween.tween_property(toast_banner, "modulate:a", 0.0, 0.6)
	toast_tween.tween_callback(func(): toast_banner.visible = false)

func _on_delivery_started() -> void:
	var school_idx := GameManager.get_active_school_index()
	if school_idx < 0:
		return
	if driver_status:
		driver_status.text = "● Mengantar Ransum (Sekolah %d/%d)" % [GameManager.current_school_idx + 1, GameManager.total_schools]
		driver_status.modulate = Color(0.25, 0.85, 1.0)
	_set_navigation_route("➔ Rute: Menuju Sekolah %d/%d: %s" % [
		GameManager.current_school_idx + 1,
		GameManager.total_schools,
		GameManager.schools_data[school_idx]["name"]
	])
	if nav_guide:
		nav_guide.add_theme_font_size_override("font_size", 15)

func _on_school_delivered(_school_idx: int, school_name: String, delivered_count: int, total_count: int, earned_coins: int) -> void:
	if player_car and player_car.has_method("play_reward_sound"):
		player_car.play_reward_sound()
	if schools_label:
		schools_label.text = "🏫 Target: %d/%d Sekolah" % [delivered_count, total_count]
		schools_label.modulate = Color(0.3, 1.0, 0.5)
	if coins_label:
		coins_label.text = "🪙 Kas: %d Koin" % GameManager.coins

	var gross_earned = 5
	var tax_amount = 1
	var net_earned = earned_coins

	if delivered_count < total_count:
		var next_school_idx := GameManager.get_active_school_index()
		if next_school_idx < 0:
			return
		var next_name = GameManager.schools_data[next_school_idx]["name"]
		_set_navigation_route("➔ Rute: Menuju Sekolah %d/%d: %s" % [GameManager.current_school_idx + 1, total_count, next_name])
		if nav_guide:
			nav_guide.add_theme_font_size_override("font_size", 15)
		if driver_status:
			driver_status.text = "● Mengantar ke Sekolah %d/%d" % [GameManager.current_school_idx + 1, total_count]
		show_toast("🎉 %s Berhasil!\n💵 Upah: +%d | 👑 Pajak Istana (11%%): -%d | 🪙 Bersih: +%d Koin!\n➔ Lanjut ke %s" % [school_name, gross_earned, tax_amount, net_earned, next_name], 4.5)
	else:
		_set_navigation_route("🎉 SELURUH 5 SEKOLAH SELESAI!")
		if nav_guide:
			nav_guide.add_theme_font_size_override("font_size", 15)
		show_toast("🏆 SELURUH 5 SEKOLAH SUKSES MENERIMA MBG!\n💵 Upah: +%d Koin | 👑 Pajak Kerajaan: -%d Koin | 🪙 Kas Bertambah: +%d Koin!" % [gross_earned, tax_amount, net_earned], 5.0)

func _on_food_changed(val: float) -> void:
	if food_label:
		food_label.text = "🍱 Kondisi Ransum: %d%%" % int(val)
		if val < 40.0:
			food_label.modulate = Color(1.0, 0.3, 0.3)
		elif val < 75.0:
			food_label.modulate = Color(1.0, 0.85, 0.2)
		else:
			food_label.modulate = Color(0.2, 0.95, 0.4)

	if food_bar:
		food_bar.value = val

func _on_fuel_changed(cur_fuel: float, max_f: float) -> void:
	var fuel_ratio: float = cur_fuel / max_f if max_f > 0.0 else 0.0
	var status: String
	var status_color: Color
	if fuel_ratio >= 0.999:
		status = "PENUH"
		status_color = Color(0.25, 1.0, 0.55)
	elif fuel_ratio >= 0.4:
		status = "CUKUP"
		status_color = Color(0.3, 0.9, 1.0)
	elif fuel_ratio >= 0.2:
		status = "RENDAH"
		status_color = Color(1.0, 0.78, 0.2)
	else:
		status = "KRITIS"
		status_color = Color(1.0, 0.3, 0.3)

	if fuel_label:
		fuel_label.text = "Bensin: %.1f / %.1f L  |  %s" % [cur_fuel, max_f, status]
		fuel_label.add_theme_color_override("font_color", status_color)
		fuel_label.visible = true
	if fuel_bar:
		fuel_bar.max_value = max_f
		fuel_bar.value = cur_fuel
		fuel_bar.visible = true
		fuel_bar.add_theme_stylebox_override("fill", _create_fuel_bar_style(status_color))

func _on_coins_changed(new_coins: int) -> void:
	if coins_label:
		coins_label.text = "🪙 Kas: %d Koin" % new_coins
	_refresh_modal_data()

# Visual countdown dengan efek urgensi saat waktu < 60 detik
func _on_time_changed(val: float) -> void:
	var mins := int(val / 60.0)
	var secs := int(val) % 60
	nav_timer_text = "%s: %02d:%02d" % ["KRITIS" if val < 60.0 else "WAKTU", mins, secs]
	_refresh_navigation_guide()
	if timer_label:
		timer_label.text = nav_timer_text

func _set_navigation_route(route_text: String) -> void:
	nav_route_text = route_text
	_refresh_navigation_guide()

func _refresh_navigation_guide() -> void:
	if nav_guide:
		nav_guide.text = "%s\n%s" % [nav_timer_text, nav_route_text]
		nav_guide.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_open_hazard_popup(event.position)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if next_level_video_overlay:
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_finish_next_level_video()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_R:
			_on_restart_pressed()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_interact_with_delivery_zone()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F:
			_use_nearest_road_tool()
		elif event.keycode == KEY_F1 or event.keycode == KEY_P:
			if panduan_modal and panduan_modal.visible:
				_close_all_modals()
			else:
				_open_modal(panduan_modal)
		elif event.keycode == KEY_ESCAPE or event.keycode == KEY_O:
			if _has_any_modal_open():
				_close_all_modals()
			else:
				_open_modal(setting_modal)
		elif event.keycode == KEY_H:
			_on_honk_pressed()

func _interact_with_delivery_zone() -> void:
	var actor: Node3D = player_car
	if player_pedestrian and player_pedestrian.is_active:
		actor = player_pedestrian
	if not actor:
		return

	for zone in get_tree().get_nodes_in_group("delivery_zone"):
		if zone is Area3D and zone.can_interact(actor) and zone.overlaps_body(actor):
			zone.interact(actor)
			return

func _on_mission_completed(stars: int, score: int, _earned_coins: int = 0) -> void:
	if player_car and player_car.has_method("play_mission_complete_sound"):
		player_car.play_mission_complete_sound()
	if driver_status:
		driver_status.text = "● Titah Raja Selesai Sempurna!"
		driver_status.modulate = Color(0.3, 1.0, 0.4)

	var drv = GameManager.get_active_driver()
	var drv_name: String = drv.get("name", "Pengawal")
	var school_count: int = GameManager.total_schools
	var level_number: int = GameManager.current_level
	var king_quote = ""
	if stars == 3:
		king_quote = "👑 Raja Ari: 'Luar biasa, Pengawal %s! Seluruh %d sekolah menerima makanan dengan kualitas sempurna! Generasi Emas Tenjo Island bangga padamu!'" % [drv_name, school_count]
	elif stars == 2:
		king_quote = "👑 Raja Ari: 'Kerja bagus, Pengawal %s. Seluruh %d sekolah telah menerima MBG tepat waktu sebelum bel berbunyi.'" % [drv_name, school_count]
	else:
		king_quote = "👑 Raja Ari: 'Misi selesai, namun makanan agak terguncang di jalan berlubang. Terus tingkatkan kehati-hatianmu, Pengawal!'"

	if modal_title:
		modal_title.text = "👑 TITAH RAJA ARI TUNTAS!"
		modal_title.modulate = Color.GOLD
	if modal_stars:
		modal_stars.text = "★".repeat(stars)
	if modal_detail:
		modal_detail.add_theme_font_size_override("font_size", 13)
		modal_detail.text = "Level %d | %d Sekolah | Skor: %d | Hadiah: %d Koin | Saldo: %d" % [
			level_number,
			school_count,
			score,
			GameManager.pending_reward_coins,
			GameManager.coins
		]
	if modal_quote:
		modal_quote.text = king_quote
	if claim_button:
		claim_button.visible = true
		claim_button.disabled = GameManager.pending_reward_coins <= 0
		claim_button.text = "🪙 Claim +%d" % GameManager.pending_reward_coins
	if next_level_button:
		next_level_button.visible = true
		next_level_button.disabled = true
		next_level_button.text = "Level Maksimum" if level_number >= GameManager.MAX_LEVEL else "Next Level ▶"
	if mission_modal:
		mission_modal.visible = true

func _on_claim_pressed() -> void:
	if not claim_button:
		return
	claim_button.disabled = true
	if not GameManager.claim_mission_reward():
		claim_button.disabled = false
		push_error("Hadiah misi tidak dapat diklaim; status hadiah GameManager tidak valid.")
		return

	if next_level_button:
		next_level_button.disabled = GameManager.current_level >= GameManager.MAX_LEVEL
	_play_coin_claim_effect()
	show_toast("Hadiah %d koin berhasil diklaim!" % GameManager.pending_reward_coins)

func _play_coin_claim_effect() -> void:
	var start_position := claim_button.get_global_rect().get_center() if claim_button else Vector2.ZERO
	var target_position := coins_label.get_global_rect().get_center() if coins_label else start_position
	for i in range(10):
		var coin := Label.new()
		coin.text = "🪙"
		coin.add_theme_font_size_override("font_size", 22)
		coin.position = start_position + Vector2(randf_range(-18.0, 18.0), randf_range(-8.0, 8.0))
		add_child(coin)

		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(coin, "position", target_position + Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0)), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(coin, "scale", Vector2(0.45, 0.45), 0.75)
		tween.chain().tween_callback(coin.queue_free)

func _on_next_level_pressed() -> void:
	if next_level_video_overlay:
		return
	if GameManager.current_state != GameManager.State.FINISHED or not GameManager.mission_reward_claimed or GameManager.current_level >= GameManager.MAX_LEVEL:
		push_error("Level berikutnya tidak dapat dimulai; klaim hadiah dahulu atau level maksimum telah tercapai.")
		return

	var video_stream := load("res://assets/videos/misiselesai.ogv") as VideoStream
	if not video_stream:
		push_error("Video transisi level tidak dapat dimuat: res://assets/videos/misiselesai.ogv")
		return

	if mission_modal:
		mission_modal.visible = false

	var overlay := ColorRect.new()
	overlay.name = "NextLevelVideoOverlay"
	overlay.color = Color.BLACK
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	next_level_video_overlay = overlay

	var video_player := VideoStreamPlayer.new()
	video_player.name = "NextLevelVideo"
	video_player.stream = video_stream
	video_player.expand = true
	video_player.process_mode = Node.PROCESS_MODE_ALWAYS
	video_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video_player.finished.connect(_finish_next_level_video)
	overlay.add_child(video_player)

	var skip_button := Button.new()
	skip_button.text = "Lewati Video (Esc)"
	skip_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_button.offset_left = -204.0
	skip_button.offset_top = 24.0
	skip_button.offset_right = -24.0
	skip_button.offset_bottom = 72.0
	skip_button.pressed.connect(_finish_next_level_video)
	overlay.add_child(skip_button)

	get_tree().paused = true
	video_player.play()

func _finish_next_level_video() -> void:
	if not next_level_video_overlay:
		return
	next_level_video_overlay.queue_free()
	next_level_video_overlay = null
	get_tree().paused = false

	if not GameManager.advance_to_next_level():
		push_error("GameManager gagal memajukan level setelah video transisi.")
		if mission_modal:
			mission_modal.visible = true
		if next_level_button:
			next_level_button.disabled = GameManager.current_level >= GameManager.MAX_LEVEL
		return
	get_tree().reload_current_scene()

func _on_mission_failed(reason: String) -> void:
	if driver_status:
		driver_status.text = "● Misi Kerajaan Gagal"
		driver_status.modulate = Color(1.0, 0.35, 0.35)
	if modal_title:
		modal_title.text = "❌ MISI GAGAL"
		modal_title.modulate = Color(1.0, 0.35, 0.35)
	if modal_stars:
		modal_stars.text = "☆☆☆"
	if modal_detail:
		modal_detail.text = reason
	if modal_quote:
		modal_quote.text = "👑 Raja Ari: 'Anak-anak sekolah tidak menerima ransum gizi hari ini. Ulangi misi dari SPPG dan lakukan yang terbaik!'"
	if claim_button:
		claim_button.visible = false
	if next_level_button:
		next_level_button.visible = false
	if mission_modal:
		mission_modal.visible = true

func _on_restart_pressed() -> void:
	GameManager.reset_game()
	get_tree().reload_current_scene()

func _on_menu_pressed() -> void:
	GameManager.reset_game()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_walk_toggle_pressed() -> void:
	if player_pedestrian:
		if player_pedestrian.is_active:
			player_pedestrian.enter_car(true)
		else:
			player_pedestrian.exit_car()

func _on_mode_changed(is_on_foot: bool) -> void:
	if driver_status:
		if is_on_foot:
			driver_status.text = "● Mode: Pejalan Kaki (On-Foot)"
			driver_status.modulate = Color(1.0, 0.85, 0.2)
		else:
			driver_status.text = "● Mode: Mengemudi Van MBG"
			driver_status.modulate = Color(0.3, 0.95, 0.5)
	if walk_toggle_btn:
		walk_toggle_btn.text = "🚗 Naik Mobil (E)" if is_on_foot else "🚶 Turun Mobil (E)"
