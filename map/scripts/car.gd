class_name Car
extends CharacterBody2D
const Terrain = preload("res://map/scripts/terrain.gd")
## Mobil pengantar MBG - kontrol arcade top-down.

signal crashed(strength: float)
signal moved(distance: float)

var terrain: Terrain
var heading := 0.0
var speed := 0.0
var body_color := Color(0.91, 0.77, 0.28)
var rain := false
var speed_mod_external := 1.0
var input_enabled := false

var max_speed := 130.0
var accel := 150.0
var brake_force := 260.0
var drag := 70.0
var steer_rate := 2.4
var crash_cd := 0.0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	z_index = 5
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 14)
	shape.shape = rect
	add_child(shape)

func _physics_process(delta: float) -> void:
	crash_cd = max(0.0, crash_cd - delta)

	var throttle := 0.0
	var steer := 0.0
	var handbrake := false
	if input_enabled:
		throttle = Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
		steer = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
		handbrake = Input.is_action_pressed("handbrake")

	# --- Terrain di bawah mobil ---
	var terrain_mod := 1.0
	if terrain != null and terrain.kind_at(global_position) == Terrain.Kind.GRASS:
		terrain_mod = 0.5
	var cap := max_speed * terrain_mod * speed_mod_external
	var grip := 0.7 if rain else 1.0

	# --- Gas / rem / mundur ---
	if throttle > 0.0:
		if speed < 0.0:
			speed += brake_force * delta
		else:
			speed += accel * throttle * delta
	elif throttle < 0.0:
		if speed > 5.0:
			speed -= brake_force * delta
		else:
			speed += throttle * accel * 0.6 * delta
	else:
		var d := drag * (0.7 if rain else 1.0)
		speed = move_toward(speed, 0.0, d * delta)
	if handbrake:
		speed = move_toward(speed, 0.0, brake_force * 1.2 * delta)

	if speed > cap:
		speed = move_toward(speed, cap, 220.0 * delta)
	speed = max(speed, -cap * 0.4)

	# --- Setir (makin cepat makin responsif, mundur dibalik) ---
	var dir_sign := 1.0 if speed >= 0.0 else -1.0
	var steer_factor: float = clamp(abs(speed) / 45.0, 0.0, 1.0)
	heading += steer * steer_rate * grip * steer_factor * dir_sign * delta
	rotation = heading

	# --- Gerak ---
	var prev := global_position
	velocity = Vector2.RIGHT.rotated(heading) * speed
	move_and_slide()

	if get_slide_collision_count() > 0:
		var impact: float = abs(speed)
		if impact > 30.0 and crash_cd <= 0.0:
			crash_cd = 0.5
			crashed.emit(impact)
		speed *= 0.2

	# --- Air = tembok ---
	if terrain != null:
		var front := global_position + Vector2.RIGHT.rotated(heading) * (12.0 * signf(speed))
		if terrain.kind_at(front) == Terrain.Kind.WATER or terrain.kind_at(global_position) == Terrain.Kind.WATER:
			global_position = prev
			speed = -speed * 0.3

	var d_moved := global_position.distance_to(prev)
	if d_moved > 0.0:
		moved.emit(d_moved)

func _draw() -> void:
	# roda
	var wheel := Color(0.08, 0.08, 0.08)
	draw_rect(Rect2(-12, -10, 8, 3), wheel)
	draw_rect(Rect2(-12, 7, 8, 3), wheel)
	draw_rect(Rect2(6, -10, 8, 3), wheel)
	draw_rect(Rect2(6, 7, 8, 3), wheel)
	# bodi
	draw_rect(Rect2(-16, -8, 32, 16), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(-15, -7, 30, 14), body_color)
	# boks MBG di belakang
	draw_rect(Rect2(-14, -6, 13, 12), Color(0.95, 0.95, 0.9))
	draw_rect(Rect2(-14, -6, 13, 12), Color(0.2, 0.5, 0.25), false, 1.5)
	# kaca depan & lampu
	draw_rect(Rect2(3, -5, 6, 10), Color(0.6, 0.85, 1.0))
	draw_rect(Rect2(13, -6, 2, 3), Color(1.0, 0.95, 0.5))
	draw_rect(Rect2(13, 3, 2, 3), Color(1.0, 0.95, 0.5))
