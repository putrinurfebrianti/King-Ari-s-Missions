class_name Obstacle
extends Node2D
## Hambatan jalan (GDD 5.7): demo / pothole / jam

signal cleared(obstacle)

var kind := "pothole"
var size := Vector2(60, 100)
var life := 60.0
var repaired := false
var hit_cd := 0.0
var body: StaticBody2D

func setup(data: Dictionary) -> void:
	kind = data["type"]
	position = data["pos"]
	size = data.get("size", Vector2(40, 40))
	z_index = 3
	if kind == "demo":
		life = data.get("duration", 60.0)
		body = StaticBody2D.new()
		body.collision_layer = 1
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = size
		cs.shape = rs
		body.add_child(cs)
		add_child(body)

func repair() -> void:
	repaired = true
	queue_redraw()

func _process(delta: float) -> void:
	hit_cd = max(0.0, hit_cd - delta)
	if kind == "demo":
		life -= delta
		if life <= 0.0:
			cleared.emit(self)
			queue_free()
			return
		queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	match kind:
		"demo":
			var t := Time.get_ticks_msec() / 1000.0
			draw_rect(Rect2(-size / 2.0, size), Color(0.9, 0.2, 0.2, 0.18))
			draw_rect(Rect2(-size / 2.0, size), Color(0.95, 0.25, 0.2), false, 2.0)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(position.x * 7.0 + position.y)
			var shirts := [Color(0.9, 0.2, 0.2), Color(0.95, 0.85, 0.2), Color(0.2, 0.6, 0.9), Color(0.95, 0.95, 0.95)]
			for i in 16:
				var p := Vector2(rng.randf_range(-size.x / 2.0 + 6.0, size.x / 2.0 - 6.0), rng.randf_range(-size.y / 2.0 + 6.0, size.y / 2.0 - 6.0))
				p.y += sin(t * 6.0 + float(i)) * 1.5
				draw_circle(p, 4.5, shirts[i % shirts.size()])
				draw_circle(p + Vector2(0, -5), 2.8, Color(0.85, 0.65, 0.5))
			var txt := "DEMO - bubar %ds" % int(ceil(life))
			draw_string_outline(font, Vector2(-40, -size.y / 2.0 - 6), txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 11, 4, Color(0, 0, 0))
			draw_string(font, Vector2(-40, -size.y / 2.0 - 6), txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 0.85, 0.3))
		"pothole":
			if repaired:
				draw_circle(Vector2.ZERO, 13, Color(0.55, 0.55, 0.57))
				draw_arc(Vector2.ZERO, 13, 0, TAU, 20, Color(0.3, 0.3, 0.3), 1.5)
			else:
				draw_circle(Vector2.ZERO, 14, Color(0.25, 0.2, 0.15))
				draw_circle(Vector2.ZERO, 10, Color(0.06, 0.05, 0.04))
				draw_arc(Vector2.ZERO, 16, 0, TAU, 20, Color(1.0, 0.7, 0.1), 2.0)
		"jam":
			draw_rect(Rect2(-size / 2.0, size), Color(1.0, 0.6, 0.1, 0.15))
			draw_rect(Rect2(-size / 2.0, size), Color(1.0, 0.6, 0.1), false, 2.0)
			var cols := [Color(0.85, 0.2, 0.2), Color(0.2, 0.5, 0.85), Color(0.9, 0.9, 0.9), Color(0.25, 0.7, 0.35), Color(0.95, 0.75, 0.2)]
			var n := int(size.x / 34.0)
			for i in n:
				var cx := -size.x / 2.0 + 18.0 + float(i) * 34.0
				draw_rect(Rect2(cx - 13, -10, 26, 9), cols[i % cols.size()])
				draw_rect(Rect2(cx - 13, 2, 26, 9), cols[(i + 2) % cols.size()])
			draw_string_outline(font, Vector2(-40, -size.y / 2.0 - 4), "MACET", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, 4, Color(0, 0, 0))
			draw_string(font, Vector2(-40, -size.y / 2.0 - 4), "MACET", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(1, 0.75, 0.3))
