## school_spawner.gd
## Meng-spawn gedung sekolah secara dinamis sesuai jumlah sekolah pada level aktif.
## Node ini harus ditambahkan ke scene Main sebagai child dari Node3D.
extends Node3D

@export var school_scene: PackedScene

# Warna atap sekolah yang bervariasi agar terlihat berbeda-beda (pixel style)
const ROOF_COLORS: Array[Color] = [
	Color(0.8, 0.35, 0.2, 1),   # Oranye-merah (default)
	Color(0.2, 0.45, 0.75, 1),  # Biru tua
	Color(0.25, 0.65, 0.3, 1),  # Hijau
	Color(0.75, 0.2, 0.55, 1),  # Ungu
	Color(0.85, 0.75, 0.15, 1), # Kuning
	Color(0.6, 0.15, 0.15, 1),  # Merah tua
	Color(0.15, 0.55, 0.65, 1), # Cyan tua
	Color(0.5, 0.35, 0.1, 1),   # Coklat
]

const WALL_COLORS: Array[Color] = [
	Color(0.95, 0.9, 0.82, 1),  # Krem (default)
	Color(0.88, 0.94, 0.98, 1), # Putih kebiru-biruan
	Color(0.96, 0.92, 0.75, 1), # Kuning gading
	Color(0.9, 0.85, 0.95, 1),  # Lavender muda
	Color(0.82, 0.95, 0.85, 1), # Hijau mint
	Color(0.98, 0.88, 0.80, 1), # Peach
	Color(0.80, 0.90, 0.95, 1), # Biru muda
	Color(0.95, 0.80, 0.80, 1), # Pink muda
]

# Reference ke semua gedung sekolah yang sudah di-spawn
var _spawned_buildings: Array[Node3D] = []

func _ready() -> void:
	# Hubungkan ke signal GameManager agar bisa spawn ulang saat level naik
	var gm = get_node_or_null("/root/GameManager")
	if gm and gm.has_signal("school_route_changed"):
		gm.school_route_changed.connect(_on_school_route_changed)
	# Spawn awal berdasarkan level saat ini
	call_deferred("spawn_school_buildings")

func _on_school_route_changed() -> void:
	# Ketika level naik dan sekolah dikonfigurasi ulang, respawn gedung
	spawn_school_buildings()

func spawn_school_buildings() -> void:
	if not school_scene:
		push_warning("[SchoolSpawner] school_scene belum di-set! Assign building_school.tscn di Inspector.")
		return

	# Hapus semua gedung sekolah lama
	_clear_old_buildings()

	var gm = get_node_or_null("/root/GameManager")
	if not gm:
		return

	var schools: Array = gm.schools_data
	for i in range(schools.size()):
		var school_data: Dictionary = schools[i]
		_spawn_one_school(i, school_data)

	print("[SchoolSpawner] Spawned %d gedung sekolah untuk Level %d." % [schools.size(), gm.current_level])

func _clear_old_buildings() -> void:
	for bldg in _spawned_buildings:
		if is_instance_valid(bldg):
			bldg.queue_free()
	_spawned_buildings.clear()

func _spawn_one_school(index: int, school_data: Dictionary) -> void:
	var instance: Node3D = school_scene.instantiate() as Node3D
	if not instance:
		return

	# Posisi gedung: sedikit di belakang/atas zona pengiriman agar tidak tumpang tindih
	var base_pos: Vector3 = school_data.get("pos", Vector3.ZERO)
	# Gedung berdiri di belakang zona (offset -Z = ke arah Utara layar)
	instance.global_position = Vector3(base_pos.x, 0.0, base_pos.z - 12.0)

	# Warna bervariasi berdasarkan index
	var color_idx: int = index % ROOF_COLORS.size()
	_apply_school_colors(instance, color_idx)

	# Update nama sekolah di papan gerbang (GateSign / Label3D)
	var school_name: String = school_data.get("name", "Sekolah")
	_update_school_sign(instance, school_name, index + 1)

	add_child(instance)
	_spawned_buildings.append(instance)

func _apply_school_colors(instance: Node3D, color_idx: int) -> void:
	# Cari MeshInstance3D bertipe atap dan dinding, ubah warnanya
	var roof_color := ROOF_COLORS[color_idx]
	var wall_color := WALL_COLORS[color_idx]

	var roof_node := instance.get_node_or_null("Roof") as MeshInstance3D
	if roof_node and roof_node.mesh:
		var mat := roof_node.mesh.surface_get_material(0)
		if mat is StandardMaterial3D:
			var new_mat := mat.duplicate() as StandardMaterial3D
			new_mat.albedo_color = roof_color
			roof_node.set_surface_override_material(0, new_mat)

	var body_node := instance.get_node_or_null("BuildingBody") as MeshInstance3D
	if body_node and body_node.mesh:
		var mat := body_node.mesh.surface_get_material(0)
		if mat is StandardMaterial3D:
			var new_mat := mat.duplicate() as StandardMaterial3D
			new_mat.albedo_color = wall_color
			body_node.set_surface_override_material(0, new_mat)

func _update_school_sign(instance: Node3D, school_name: String, number: int) -> void:
	# Cari Label3D di node GateArch/GateSign (sesuai building_school.tscn)
	var gate_sign := instance.get_node_or_null("GateArch/GateSign") as Label3D
	if gate_sign:
		# Format: "1. SD Negeri Harapan Bangsa"
		gate_sign.text = "%d. %s" % [number, school_name.to_upper()]
		gate_sign.font_size = 20
		gate_sign.outline_size = 5
		gate_sign.modulate = Color(1, 1, 1, 1)

	# Juga tambahkan Label3D mengambang di atas gedung (agar mudah dilihat dari jauh)
	var floating_label := Label3D.new()
	floating_label.text = "🏫 %d. %s" % [number, school_name]
	floating_label.font_size = 28
	floating_label.outline_size = 6
	floating_label.outline_modulate = Color(0, 0, 0, 1)
	floating_label.modulate = Color(1, 0.9, 0.2, 1)
	floating_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	floating_label.position = Vector3(0, 10.0, 0)
	floating_label.no_depth_test = true
	instance.add_child(floating_label)
