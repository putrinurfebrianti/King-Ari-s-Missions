extends Area3D

const SHOVEL_EFFECT_SCENE := preload("res://scenes/environment/tactical_shovel.tscn")

var is_disarmed: bool = false
var is_detonating: bool = false
var safe_pass_consumed: bool = false
var prompt_label: Label3D
var collision_shape: CollisionShape3D
var warning_board_material: StandardMaterial3D
var warning_sign_text: Label3D

func _ready() -> void:
	add_to_group("road_hazards")
	add_to_group("land_mine")
	collision_layer = 16
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D

	prompt_label = Label3D.new()
	prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt_label.font_size = 20
	prompt_label.outline_size = 6
	prompt_label.outline_modulate = Color.BLACK
	prompt_label.position = Vector3(0, 1.8, 0)
	prompt_label.text = "⚠ AWAS ADA RANJAU ⚠"
	prompt_label.modulate = Color(1.0, 0.25, 0.15)
	prompt_label.visible = false
	add_child(prompt_label)
	_add_warning_sign()

func _add_warning_sign() -> void:
	var sign := Node3D.new()
	sign.name = "MineWarningSign"
	sign.position = Vector3(0, 2.4, 0)
	add_child(sign)

	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(5.6, 1.8, 0.2)
	board.mesh = board_mesh
	warning_board_material = StandardMaterial3D.new()
	warning_board_material.albedo_color = Color(0.82, 0.08, 0.04, 1.0)
	warning_board_material.emission_enabled = true
	warning_board_material.emission = Color(0.45, 0.02, 0.0, 1.0)
	board.material_override = warning_board_material
	sign.add_child(board)

	for post_x in [-2.25, 2.25]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.18, 2.5, 0.18)
		post.mesh = post_mesh
		post.position = Vector3(post_x, -1.2, 0)
		var post_material := StandardMaterial3D.new()
		post_material.albedo_color = Color(0.22, 0.2, 0.18, 1.0)
		post.material_override = post_material
		sign.add_child(post)

	warning_sign_text = Label3D.new()
	warning_sign_text.name = "WarningText"
	warning_sign_text.text = "AWAS ADA\nRANJAU"
	warning_sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warning_sign_text.font_size = 72
	warning_sign_text.pixel_size = 0.012
	warning_sign_text.outline_size = 12
	warning_sign_text.outline_modulate = Color.BLACK
	warning_sign_text.modulate = Color(1.0, 0.95, 0.35)
	warning_sign_text.no_depth_test = true
	warning_sign_text.position = Vector3(0, 0, 0.12)
	sign.add_child(warning_sign_text)

func _physics_process(_delta: float) -> void:
	if is_disarmed or is_detonating:
		prompt_label.visible = false
		return

	var ped := get_tree().get_first_node_in_group("pedestrian") as Node3D
	var car := get_tree().get_first_node_in_group("player") as Node3D
	var player_is_walking := ped != null and is_instance_valid(ped) and ped.visible
	var active_actor: Node3D = ped if player_is_walking else car
	if not active_actor or not is_instance_valid(active_actor):
		prompt_label.visible = false
		return

	if global_position.distance_to(active_actor.global_position) > 6.0:
		prompt_label.visible = false
		return

	prompt_label.visible = true
	prompt_label.text = "⚠ AWAS ADA RANJAU ⚠\nKlik ranjau untuk menyingkirkannya"
	prompt_label.modulate = Color(1.0, 0.25, 0.15)

func use_tool(tool_id: String) -> bool:
	if is_disarmed or is_detonating:
		return false
	if tool_id != "sekop" or int(GameManager.owned_tools.get("sekop", 0)) <= 0:
		return false
	var shovel_effect := SHOVEL_EFFECT_SCENE.instantiate() as Node3D
	var scene_root := get_tree().current_scene
	if not shovel_effect or not scene_root:
		push_error("Gagal memuat visual sekop taktis untuk menyingkirkan ranjau.")
		if shovel_effect:
			shovel_effect.queue_free()
		return false
	_disarm(shovel_effect, scene_root)
	return true

func _disarm(shovel_effect: Node3D, scene_root: Node) -> void:
	is_disarmed = true
	warning_sign_text.text = "RANJAU JINAK\nAMAN DILEWATI 1X"
	warning_sign_text.modulate = Color(0.55, 1.0, 0.6)
	warning_board_material.albedo_color = Color(0.08, 0.42, 0.18, 1.0)
	warning_board_material.emission = Color(0.02, 0.2, 0.05, 1.0)
	scene_root.add_child(shovel_effect)
	shovel_effect.global_position = global_position
	await get_tree().create_timer(1.1).timeout
	if is_instance_valid(shovel_effect):
		shovel_effect.queue_free()

func _on_body_entered(body: Node3D) -> void:
	if is_disarmed:
		if not safe_pass_consumed and body.is_in_group("player"):
			safe_pass_consumed = true
			set_deferred("monitoring", false)
			if collision_shape:
				collision_shape.set_deferred("disabled", true)
			var clear_tween := create_tween()
			clear_tween.tween_property(self, "scale", Vector3.ZERO, 0.25)
			clear_tween.tween_callback(queue_free)
		return
	if is_detonating or not body.is_in_group("player"):
		return
	is_detonating = true
	set_deferred("monitoring", false)
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	prompt_label.visible = false

	var explosion := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.35
	sphere.height = 0.7
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.38, 0.06, 0.9)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = Color(1.0, 0.18, 0.02)
	explosion.mesh = sphere
	explosion.material_override = material
	get_tree().current_scene.add_child(explosion)
	explosion.global_position = global_position + Vector3(0, 0.5, 0)
	var tween := create_tween()
	tween.tween_property(explosion, "scale", Vector3(6, 6, 6), 0.35)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.35)
	tween.tween_callback(explosion.queue_free)

	if body.has_method("trigger_pothole_bump"):
		body.trigger_pothole_bump()
	if body.has_method("play_collision_sound"):
		body.play_collision_sound()
	GameManager.fail_mission("Mobil melindas ranjau dan mengalami kerusakan parah!")
	await get_tree().create_timer(0.5).timeout
	queue_free()
