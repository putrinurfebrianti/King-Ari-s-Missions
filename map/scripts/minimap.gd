class_name Minimap
extends Control
const MapData = preload("res://map/scripts/map_data.gd")
## Mini-map (GDD 5.5): posisi pemain, SPPG, sekolah, SPBU, hambatan.

var map_tex: Texture2D
var player := Vector2.ZERO
var player_rot := 0.0
var sppg := Vector2.ZERO
var has_food := false
var schools: Array = []     # [{pos, done, label}]
var gas: Array = []
var obstacles: Array = []   # [{pos, kind}]

func _ready() -> void:
	custom_minimum_size = Vector2(280, 156)
	size = Vector2(280, 156)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _to_mini(p: Vector2) -> Vector2:
	return Vector2(p.x / MapData.MAP_SIZE.x * size.x, p.y / MapData.MAP_SIZE.y * size.y)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), Color(0.05, 0.08, 0.15, 0.85))
	if map_tex != null:
		draw_texture_rect(map_tex, Rect2(Vector2.ZERO, size), false)
	# SPPG
	var sp := _to_mini(sppg)
	var sppg_col := Color(0.95, 0.2, 0.2) if not has_food else Color(0.5, 0.2, 0.2)
	draw_rect(Rect2(sp - Vector2(4, 4), Vector2(8, 8)), sppg_col)
	# SPBU
	for g in gas:
		draw_circle(_to_mini(g), 3.0, Color(1.0, 0.6, 0.1))
	# hambatan
	for o in obstacles:
		var op := _to_mini(o["pos"])
		match o["kind"]:
			"demo": draw_circle(op, 3.5, Color(1, 0.1, 0.1))
			"pothole": draw_circle(op, 2.0, Color(0.15, 0.1, 0.05))
			"jam": draw_rect(Rect2(op - Vector2(5, 2), Vector2(10, 4)), Color(1, 0.6, 0.1))
	# sekolah
	for s in schools:
		var p := _to_mini(s["pos"])
		var col := Color(0.4, 0.4, 0.4) if s["done"] else Color(0.25, 0.95, 0.4)
		draw_circle(p, 5.0, col)
		draw_string(font, p + Vector2(-3, 4), str(s["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0, 0, 0))
	# pemain
	var pp := _to_mini(player)
	var pts := PackedVector2Array([
		pp + Vector2(7, 0).rotated(player_rot),
		pp + Vector2(-5, 4.5).rotated(player_rot),
		pp + Vector2(-5, -4.5).rotated(player_rot),
	])
	draw_colored_polygon(pts, Color(1, 1, 0.2))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.8), false, 2.0)
