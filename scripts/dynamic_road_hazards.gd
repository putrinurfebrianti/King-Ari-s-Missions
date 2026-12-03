extends Node3D

const LAND_MINE_SCENE := preload("res://scenes/environment/land_mine.tscn")
const POTHOLE_SCENE := preload("res://scenes/environment/pothole.tscn")

const ADDITIONAL_MINE_POSITIONS: Array[Vector3] = [
	Vector3(-10, 0.16, -40),
	Vector3(10, 0.16, -40),
	Vector3(-52, 0.16, -20),
	Vector3(52, 0.16, 0),
	Vector3(-45, 0.16, 40),
	Vector3(20, 0.16, 40),
	Vector3(-52, 0.16, 30),
	Vector3(52, 0.16, -30),
	Vector3(-30, 0.16, -40),
	Vector3(0, 0.16, 40),
	Vector3(45, 0.16, -40),
	Vector3(-52, 0.16, 0),
	Vector3(52, 0.16, 40),
	Vector3(40, 0.16, 40),
	Vector3(52, 0.16, 10)
]

const ADDITIONAL_POTHOLE_POSITIONS: Array[Vector3] = [
	Vector3(-48, 0.16, -40),
	Vector3(-20, 0.16, -40),
	Vector3(0, 0.16, -40),
	Vector3(30, 0.16, -40),
	Vector3(60, 0.16, -40),
	Vector3(-52, 0.16, -30),
	Vector3(-52, 0.16, -10),
	Vector3(-52, 0.16, 20),
	Vector3(-60, 0.16, 40),
	Vector3(52, 0.16, -40),
	Vector3(52, 0.16, -20),
	Vector3(52, 0.16, -10),
	Vector3(52, 0.16, 25),
	Vector3(30, 0.16, 40),
	Vector3(-10, 0.16, 40)
]

var _spawned_hazards: Array[Node3D] = []
var _rebuild_queued := false

func _ready() -> void:
	var game_manager := get_node_or_null("/root/GameManager")
	if game_manager == null:
		push_error("DynamicRoadHazards membutuhkan autoload GameManager.")
		return
	if not game_manager.school_route_changed.is_connected(_on_level_changed):
		game_manager.school_route_changed.connect(_on_level_changed)
	call_deferred("_rebuild_hazards")

func _on_level_changed() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	call_deferred("_rebuild_hazards")

func _rebuild_hazards() -> void:
	_rebuild_queued = false
	for hazard in _spawned_hazards:
		if is_instance_valid(hazard):
			hazard.queue_free()
	_spawned_hazards.clear()

	var game_manager := get_node_or_null("/root/GameManager")
	if game_manager == null:
		push_error("Tidak dapat menambah hambatan: GameManager tidak ditemukan.")
		return

	var extra_count: int = mini(maxi(int(game_manager.current_level) - 1, 0), ADDITIONAL_MINE_POSITIONS.size())
	_spawn_hazards(LAND_MINE_SCENE, "LandMine", ADDITIONAL_MINE_POSITIONS, extra_count)
	_spawn_hazards(POTHOLE_SCENE, "Pothole", ADDITIONAL_POTHOLE_POSITIONS, extra_count)

func _spawn_hazards(scene: PackedScene, prefix: String, positions: Array[Vector3], count: int) -> void:
	for index in range(count):
		var hazard := scene.instantiate() as Node3D
		if hazard == null:
			push_error("Gagal membuat hambatan jalan dari scene: " + scene.resource_path)
			continue
		hazard.name = "%sLevelExtra_%02d" % [prefix, index + 1]
		hazard.add_to_group("level_scaled_hazard")
		add_child(hazard)
		hazard.global_position = positions[index]
		_spawned_hazards.append(hazard)

func get_dynamic_hazard_counts() -> Dictionary:
	var mine_count := 0
	var pothole_count := 0
	for hazard in _spawned_hazards:
		if not is_instance_valid(hazard):
			continue
		if hazard.is_in_group("land_mine"):
			mine_count += 1
		elif hazard.is_in_group("pothole"):
			pothole_count += 1
	return {"mines": mine_count, "potholes": pothole_count}
