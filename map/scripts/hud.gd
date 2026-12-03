class_name Hud
extends CanvasLayer
const Minimap = preload("res://map/scripts/minimap.gd")
const RainOverlay = preload("res://map/scripts/rain_overlay.gd")
## Seluruh tampilan UI dibuat lewat kode supaya mudah dibaca & diubah.

var lbl_level: Label
var lbl_time: Label
var lbl_coins: Label
var lbl_obj: Label
var lbl_fuel: Label
var lbl_food: Label
var bar_fuel: ProgressBar
var bar_food: ProgressBar
var panel: PanelContainer
var panel_label: Label
var toast_label: Label
var prompt_label: Label
var hint_label: Label
var minimap: Minimap
var rain: RainOverlay
var toast_t := 0.0
var action_bar: ProgressBar

func _ready() -> void:
	layer = 10

	rain = RainOverlay.new()
	rain.visible = false
	add_child(rain)

	# ---------- Panel status kiri-atas ----------
	var status := PanelContainer.new()
	status.position = Vector2(12, 12)
	status.add_theme_stylebox_override("panel", _style(0.72))
	add_child(status)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	status.add_child(vb)

	lbl_level = _label(vb, 14, Color(1, 0.85, 0.4))
	lbl_time = _label(vb, 34, Color(1, 1, 1))
	lbl_coins = _label(vb, 16, Color(0.85, 0.9, 1))
	lbl_fuel = _label(vb, 13, Color(1, 0.8, 0.4))
	bar_fuel = _bar(vb, Color(1.0, 0.65, 0.15))
	lbl_food = _label(vb, 13, Color(0.6, 1, 0.6))
	bar_food = _bar(vb, Color(0.3, 0.85, 0.35))
	lbl_obj = _label(vb, 14, Color(1, 1, 0.7))
	lbl_obj.custom_minimum_size = Vector2(270, 0)
	lbl_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# ---------- Minimap kanan-atas ----------
	minimap = Minimap.new()
	add_child(minimap)

	# ---------- Hint kontrol kiri-bawah ----------
	hint_label = Label.new()
	hint_label.text = "WASD/Panah: kemudi   Spasi: rem tangan   Tahan E: aksi   P: jeda   R: ulang   F3: debug"
	hint_label.add_theme_font_size_override("font_size", 12)
	hint_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hint_label.add_theme_constant_override("outline_size", 4)
	add_child(hint_label)

	# ---------- Prompt aksi & toast ----------
	prompt_label = _floating_label(18, Color(1, 1, 0.6))
	toast_label = _floating_label(20, Color(1, 1, 1))

	# ---------- Panel tengah (menu/briefing/hasil) ----------
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(0.9))
	panel.custom_minimum_size = Vector2(680, 0)
	cc.add_child(panel)
	panel_label = Label.new()
	panel_label.add_theme_font_size_override("font_size", 18)
	panel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_label.custom_minimum_size = Vector2(640, 0)
	panel.add_child(panel_label)
	panel.visible = false

func _style(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.16, alpha)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	sb.border_color = Color(1, 1, 1, 0.25)
	sb.set_border_width_all(1)
	return sb

func _label(parent: Node, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _bar(parent: Node, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(270, 14)
	b.show_percentage = false
	b.min_value = 0
	b.max_value = 100
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(4)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(4)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	parent.add_child(b)
	return b

func _floating_label(font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(800, 0)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l

func _process(delta: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	minimap.position = Vector2(vp.x - minimap.size.x - 14.0, 14.0)
	hint_label.position = Vector2(12, vp.y - 26)
	prompt_label.position = Vector2((vp.x - 800.0) / 2.0, vp.y - 150.0)
	toast_label.position = Vector2((vp.x - 800.0) / 2.0, vp.y - 100.0)
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast_label.text = ""

# ---------- API untuk main.gd ----------
func set_status(level_title: String, time_left: float, coins: int, fuel: float, max_fuel: float, food: float, objective: String, has_food: bool) -> void:
	lbl_level.text = level_title
	lbl_time.text = "%02d:%02d" % [int(time_left) / 60, int(time_left) % 60]
	lbl_time.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if time_left < 30.0 else Color(1, 1, 1))
	lbl_coins.text = "Koin perak: %d" % coins
	lbl_fuel.text = "Bensin: %.1f / %.0f L" % [fuel, max_fuel]
	bar_fuel.value = fuel / max_fuel * 100.0
	if has_food:
		var cond := "baik" if food >= 80.0 else ("menurun" if food >= 50.0 else "buruk")
		lbl_food.text = "Kondisi MBG: %d%% (%s)" % [int(food), cond]
		bar_food.value = food
	else:
		lbl_food.text = "Kondisi MBG: belum dimuat"
		bar_food.value = 0
	lbl_obj.text = objective

func show_panel(text: String) -> void:
	panel_label.text = text
	panel.visible = true

func hide_panel() -> void:
	panel.visible = false

func toast(text: String, secs: float = 2.5) -> void:
	toast_label.text = text
	toast_t = secs

func set_prompt(text: String) -> void:
	prompt_label.text = text

func set_rain(on: bool) -> void:
	rain.visible = on
