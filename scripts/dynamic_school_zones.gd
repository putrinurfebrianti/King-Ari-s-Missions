## dynamic_school_zones.gd
## Mengelola zona pengiriman sekolah secara dinamis sesuai level aktif.
## Menggantikan School_1..School_5 statis di scene dengan sistem yang bisa scale sesuai level.
extends Node3D

# Warna atap/dinding per index sekolah (pixel game palette)
const ROOF_COLORS: Array[Color] = [
	Color(0.8, 0.35, 0.2, 1),
	Color(0.2, 0.45, 0.75, 1),
	Color(0.25, 0.65, 0.3, 1),
	Color(0.75, 0.2, 0.55, 1),
	Color(0.85, 0.75, 0.15, 1),
	Color(0.6, 0.15, 0.15, 1),
	Color(0.15, 0.55, 0.65, 1),
	Color(0.5, 0.35, 0.1, 1),
	Color(0.3, 0.7, 0.6, 1),
	Color(0.7, 0.4, 0.2, 1),
]

const WALL_COLORS: Array[Color] = [
	Color(0.95, 0.9, 0.82, 1),
	Color(0.88, 0.94, 0.98, 1),
	Color(0.96, 0.92, 0.75, 1),
	Color(0.9, 0.85, 0.95, 1),
	Color(0.82, 0.95, 0.85, 1),
	Color(0.98, 0.88, 0.80, 1),
	Color(0.80, 0.90, 0.95, 1),
	Color(0.95, 0.80, 0.80, 1),
	Color(0.80, 0.95, 0.90, 1),
	Color(0.92, 0.88, 0.75, 1),
]

# Path resource - di-load secara programatik
const ZONE_SCRIPT_PATH    := "res://scripts/delivery_zone.gd"
const SCHOOL_SCENE_PATH   := "res://scenes/environment/building_school.tscn"

var _zone_script: Script
var _school_scene: PackedScene
var _spawned_zones: Array[Area3D] = []
var _spawned_buildings: Array[Node3D] = []

func _ready() -> void:
	# Load resource
	_zone_script   = load(ZONE_SCRIPT_PATH) as Script
	_school_scene  = load(SCHOOL_SCENE_PATH) as PackedScene

	if not _zone_script:
		push_error("[DynamicSchoolZones] Gagal load delivery_zone.gd!")
	if not _school_scene:
		push_error("[DynamicSchoolZones] Gagal load building_school.tscn!")

	# Hubungkan sinyal GameManager
	var gm = get_node_or_null("/root/GameManager")
	if gm and gm.has_signal("school_route_changed"):
		gm.school_route_changed.connect(_on_route_changed)

	# Sembunyikan zona statis warisan lama (School_1..School_5)
	_hide_static_zones()

	# Spawn awal
	call_deferred("rebuild_zones")

func _hide_static_zones() -> void:
	var parent_node := get_parent()
	if not parent_node:
		return
	for i in range(1, 25):
		var old_zone := parent_node.get_node_or_null("School_%d" % i)
		if old_zone:
			old_zone.process_mode = Node.PROCESS_MODE_DISABLED
			if old_zone is Node3D:
				(old_zone as Node3D).visible = false

func _on_route_changed() -> void:
	rebuild_zones()

func rebuild_zones() -> void:
	_clear_spawned()

	var gm = get_node_or_null("/root/GameManager")
	if not gm:
		return

	var schools: Array = gm.schools_data
	for i in range(schools.size()):
		_spawn_zone_and_building(i, schools[i])

	print("[DynamicSchoolZones] Spawned %d zona + gedung (Level %d)." % [schools.size(), gm.current_level])

func _clear_spawned() -> void:
	for z in _spawned_zones:
		if is_instance_valid(z):
			z.queue_free()
	_spawned_zones.clear()

	for b in _spawned_buildings:
		if is_instance_valid(b):
			b.queue_free()
	_spawned_buildings.clear()

func _spawn_zone_and_building(school_idx: int, school_data: Dictionary) -> void:
	var base_pos: Vector3 = school_data.get("pos", Vector3.ZERO)
	var school_name: String = school_data.get("name", "Sekolah %d" % (school_idx + 1))

	# --- Zona Pengiriman (Area3D + delivery_zone script) ---
	var zone := Area3D.new()
	zone.name = "DynSchool_%d" % school_idx
	zone.transform = Transform3D(Basis.IDENTITY, base_pos)

	if _zone_script:
		zone.set_script(_zone_script)

	add_child(zone)

	# Set properti setelah add_child
	zone.set("zone_type", 1)       # ZoneType.SCHOOL = 1
	zone.set("school_index", school_idx)

	# Collider
	var col_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(10, 2.5, 10)
	col_shape.shape = box_shape
	col_shape.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))
	zone.add_child(col_shape)

	# Visual zona (kotak semi-transparan)
	var zone_mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(10, 0.1, 10)
	var zone_mat := StandardMaterial3D.new()
	zone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zone_mat.albedo_color = Color(0.95, 0.55, 0.1, 0.4)
	box_mesh.surface_set_material(0, zone_mat)
	zone_mesh_inst.mesh = box_mesh
	zone.add_child(zone_mesh_inst)

	# Label mengambang di atas zona
	var zone_label := Label3D.new()
	zone_label.text = "🏫 %d. %s" % [school_idx + 1, school_name]
	zone_label.font_size = 26
	zone_label.outline_size = 6
	zone_label.outline_modulate = Color(0, 0, 0, 1)
	zone_label.modulate = Color(1.0, 0.95, 0.2, 1)
	zone_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	zone_label.position = Vector3(0, 3.5, 0)
	zone_label.no_depth_test = true
	zone.add_child(zone_label)

	_spawned_zones.append(zone)

	# --- Gedung Sekolah ---
	if _school_scene:
		var bldg := _school_scene.instantiate() as Node3D
		if bldg:
			add_child(bldg)
			# Gedung di belakang zona (offset -Z = ke arah Utara layar)
			bldg.global_position = Vector3(base_pos.x, 0.0, base_pos.z - 12.0)
			bldg.scale = Vector3(0.62, 0.62, 0.62)

			var ci := school_idx % ROOF_COLORS.size()
			_tint_building(bldg, ROOF_COLORS[ci], WALL_COLORS[ci])
			_set_building_sign(bldg, school_name, school_idx + 1)

			_spawned_buildings.append(bldg)

func _tint_building(bldg: Node3D, roof_color: Color, wall_color: Color) -> void:
	var roof := bldg.get_node_or_null("Roof") as MeshInstance3D
	if roof and roof.mesh:
		var m := roof.mesh.surface_get_material(0)
		if m is StandardMaterial3D:
			var nm := m.duplicate() as StandardMaterial3D
			nm.albedo_color = roof_color
			roof.set_surface_override_material(0, nm)

	var body := bldg.get_node_or_null("BuildingBody") as MeshInstance3D
	if body and body.mesh:
		var m := body.mesh.surface_get_material(0)
		if m is StandardMaterial3D:
			var nm := m.duplicate() as StandardMaterial3D
			nm.albedo_color = wall_color
			body.set_surface_override_material(0, nm)

func _set_building_sign(bldg: Node3D, school_name: String, number: int) -> void:
	var gate_sign := bldg.get_node_or_null("GateArch/GateSign") as Label3D
	if gate_sign:
		gate_sign.text = "%d. %s" % [number, school_name.to_upper()]
		gate_sign.font_size = 18
		gate_sign.outline_size = 4
