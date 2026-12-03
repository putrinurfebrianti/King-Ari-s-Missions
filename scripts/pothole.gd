extends Area3D

const REPAIR_EFFECT_SCENE := preload("res://scenes/environment/asphalt_repair_tools.tscn")

@export var damage_amount: float = 3.5
@export var speed_threshold: float = 14.0

var can_damage: bool = true
var is_repaired: bool = false
var is_repairing: bool = false
var prompt_label: Label3D
var hole_mesh_node: MeshInstance3D
var collision_shape: CollisionShape3D

func _ready() -> void:
	add_to_group("road_hazards")
	add_to_group("pothole")
	collision_layer = 32
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	hole_mesh_node = get_node_or_null("HoleMesh") as MeshInstance3D
	collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D

	prompt_label = Label3D.new()
	prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt_label.font_size = 20
	prompt_label.outline_size = 6
	prompt_label.outline_modulate = Color.BLACK
	prompt_label.position = Vector3(0, 1.8, 0)
	prompt_label.visible = false
	add_child(prompt_label)

func _physics_process(_delta: float) -> void:
	if is_repaired:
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
	if is_repairing:
		prompt_label.text = "🛠️ Aspal sedang diratakan..."
		prompt_label.modulate = Color(1.0, 0.85, 0.2)
	else:
		prompt_label.text = "⚠️ Lubang memperlambat mesin\nKlik untuk membuka pilihan perbaikan"
		prompt_label.modulate = Color(1.0, 0.4, 0.3)

func use_tool(tool_id: String) -> bool:
	if is_repaired or is_repairing or tool_id != "aspal":
		return false
	if int(GameManager.owned_tools.get("aspal", 0)) <= 0:
		return false
	if not GameManager.consume_tool("aspal"):
		return false
	_repair_road()
	return true

func _repair_road() -> void:
	is_repairing = true
	prompt_label.text = "🛠️ Menuangkan dan meratakan aspal..."
	var effect := REPAIR_EFFECT_SCENE.instantiate() as Node3D
	if not effect:
		is_repairing = false
		push_error("Gagal memuat visual ember aspal untuk memperbaiki lubang.")
		return
	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position + Vector3(0, 0.15, 0)
	await get_tree().create_timer(3.0).timeout

	is_repaired = true
	is_repairing = false
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hole_mesh_node:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.24, 0.27, 0.3, 1.0)
		mat.roughness = 0.5
		hole_mesh_node.material_override = mat
		GameManager._notify_pothole_repaired(global_position)
	effect.queue_free()

	var hud := get_node_or_null("/root/Main/HUD")
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Jalan selesai ditambal dan siap dilewati.", 3.0)

func _on_body_entered(body: Node3D) -> void:
	if is_repaired or not body.is_in_group("player"):
		return
	var speed := 0.0
	if "current_speed" in body:
		speed = absf(body.current_speed)
	if speed > 5.0 and body.has_method("trigger_pothole_bump"):
		body.trigger_pothole_bump()
		if body.has_method("play_collision_sound"):
			body.play_collision_sound()
	GameManager.damage_engine()
	var hud := get_node_or_null("/root/Main/HUD")
	if hud and hud.has_method("show_toast"):
		hud.show_toast("Mesin rusak! Level kondisi turun menjadi %d/3. Tingkatkan mesin di Bengkel untuk memulihkannya." % (3 - GameManager.engine_damage), 4.0)
	if speed > speed_threshold and can_damage:
		can_damage = false
		GameManager.food_condition = maxf(0.0, GameManager.food_condition - damage_amount)
		GameManager.food_changed.emit(GameManager.food_condition)
		if GameManager.food_condition <= 0.0:
			GameManager.fail_mission("Makanan hancur teraduk akibat melibas jalan berlubang!")
		await get_tree().create_timer(2.0).timeout
		can_damage = true
