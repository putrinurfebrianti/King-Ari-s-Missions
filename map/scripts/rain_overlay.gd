class_name RainOverlay
extends Control
## Efek hujan sederhana (Season Musim Hujan).

var drops: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 170:
		drops.append(Vector2(randf() * 1400.0, randf() * 760.0))

func _process(delta: float) -> void:
	if not visible:
		return
	var s := get_viewport_rect().size
	for i in drops.size():
		var d: Vector2 = drops[i]
		d += Vector2(-140.0, 900.0) * delta
		if d.y > s.y:
			d = Vector2(randf() * (s.x + 200.0), -10.0)
		drops[i] = d
	queue_redraw()

func _draw() -> void:
	for d in drops:
		draw_line(d, d + Vector2(-4, 14), Color(0.8, 0.88, 1.0, 0.45), 1.5)
