extends Node3D
class_name TrafficLightController

enum SignalState {
	RED,
	YELLOW,
	GREEN
}

const PHASE_DURATION_SECONDS: float = 10.0
const STOP_LINE_DISTANCE: float = 5.0
const APPROACH_DISTANCE: float = 18.0
const APPROACH_HALF_WIDTH: float = 4.5
const CAUTION_SPEED: float = 5.0
const PHASE_SEQUENCE: Array[SignalState] = [
	SignalState.RED,
	SignalState.YELLOW,
	SignalState.GREEN
]
const INACTIVE_BULB_COLOR := Color(0.28, 0.29, 0.3)

@export var intersection_position: Vector3
@export_range(0.0, 179.0, 1.0) var cycle_offset_seconds: float = 0.0

var phase: SignalState = SignalState.RED
var phase_elapsed: float = 0.0
var _bulbs: Array[MeshInstance3D] = []
var _bulb_materials: Array[StandardMaterial3D] = []
var _bulb_colors: Array[Color] = []
var _phase_label: Label3D

func _ready() -> void:
	add_to_group("traffic_signals")
	_build_signal_model()
	_update_phase()

func _process(delta: float) -> void:
	phase_elapsed += delta
	_update_phase()

func get_approach_speed_limit(
	vehicle_position: Vector3,
	travel_direction: Vector3,
	road_speed_limit: float,
	brake_force: float
) -> float:
	var direction := Vector3(travel_direction.x, 0.0, travel_direction.z)
	if direction.length_squared() < 0.01:
		return road_speed_limit
	direction = direction.normalized()

	var to_intersection := intersection_position - vehicle_position
	var along_approach := to_intersection.dot(direction)
	var lateral_offset := absf(direction.x * to_intersection.z - direction.z * to_intersection.x)
	if along_approach <= 0.0 or along_approach > APPROACH_DISTANCE or lateral_offset > APPROACH_HALF_WIDTH:
		return road_speed_limit

	var distance_to_stop_line := along_approach - STOP_LINE_DISTANCE
	match phase:
		SignalState.RED, SignalState.YELLOW:
			if distance_to_stop_line <= 0.0:
				return 0.0
			return minf(road_speed_limit, sqrt(2.0 * brake_force * maxf(distance_to_stop_line - 0.75, 0.0)))
	return road_speed_limit

func get_phase_name() -> String:
	match phase:
		SignalState.RED:
			return "MERAH - BERHENTI"
		SignalState.YELLOW:
			return "KUNING - HATI-HATI"
		SignalState.GREEN:
			return "HIJAU - JALAN"
	return "TIDAK DIKETAHUI"

func get_phase_duration_seconds() -> float:
	return PHASE_DURATION_SECONDS

func _update_phase() -> void:
	var elapsed_in_cycle := fposmod(phase_elapsed + cycle_offset_seconds, PHASE_DURATION_SECONDS * PHASE_SEQUENCE.size())
	var phase_index := int(floor(elapsed_in_cycle / PHASE_DURATION_SECONDS))
	phase = PHASE_SEQUENCE[phase_index]
	_update_lights()

func _build_signal_model() -> void:
	var pole := MeshInstance3D.new()
	pole.name = "Pole"
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.12
	pole_mesh.bottom_radius = 0.18
	pole_mesh.height = 3.4
	pole.mesh = pole_mesh
	pole.position = Vector3(0.0, 1.7, 0.0)
	pole.material_override = _make_material(Color(0.2, 0.22, 0.24))
	add_child(pole)

	var housing := MeshInstance3D.new()
	housing.name = "SignalHousing"
	var housing_mesh := BoxMesh.new()
	housing_mesh.size = Vector3(0.85, 2.1, 0.55)
	housing.mesh = housing_mesh
	housing.position = Vector3(0.0, 3.5, 0.0)
	housing.material_override = _make_material(Color(0.12, 0.13, 0.15))
	add_child(housing)

	var colors: Array[Color] = [
		Color(1.0, 0.04, 0.02),
		Color(1.0, 0.62, 0.02),
		Color(0.04, 1.0, 0.12)
	]
	for i in range(colors.size()):
		var bulb := MeshInstance3D.new()
		bulb.name = ["RedLight", "YellowLight", "GreenLight"][i]
		var bulb_mesh := SphereMesh.new()
		bulb_mesh.radius = 0.24
		bulb_mesh.height = 0.48
		bulb.mesh = bulb_mesh
		bulb.position = Vector3(0.0, 4.2 - float(i) * 0.7, 0.31)
		var material := _make_material(colors[i])
		bulb.material_override = material
		_bulbs.append(bulb)
		_bulb_materials.append(material)
		_bulb_colors.append(colors[i])
		add_child(bulb)

	_phase_label = Label3D.new()
	_phase_label.name = "PhaseLabel"
	_phase_label.font_size = 18
	_phase_label.outline_size = 4
	_phase_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_phase_label.position = Vector3(0.0, 5.05, 0.0)
	add_child(_phase_label)

func _update_lights() -> void:
	if _bulbs.size() != 3:
		return
	for i in range(_bulbs.size()):
		var is_active := i == int(phase)
		_bulb_materials[i].albedo_color = _bulb_colors[i] if is_active else INACTIVE_BULB_COLOR
		_bulb_materials[i].emission_enabled = is_active
		_bulb_materials[i].emission = _bulb_colors[i] if is_active else Color.BLACK
		_bulb_materials[i].emission_energy_multiplier = 1.4 if is_active else 0.0
	_phase_label.text = get_phase_name()
	match phase:
		SignalState.RED:
			_phase_label.modulate = Color(1.0, 0.25, 0.2)
		SignalState.YELLOW:
			_phase_label.modulate = Color(1.0, 0.78, 0.2)
		SignalState.GREEN:
			_phase_label.modulate = Color(0.3, 1.0, 0.4)

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	material.emission_enabled = true
	material.emission = Color.BLACK
	material.emission_energy_multiplier = 0.0
	return material
