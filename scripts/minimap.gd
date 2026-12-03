extends Control

@export var player: Node3D
@export var sppg_pos: Vector3 = Vector3(-50.0, 0.15, -2.0)
@export var spbu_pos: Vector3 = Vector3(16.0, 0.15, 10.0)
@export var blockade_pos: Vector3 = Vector3(-14.0, 0.15, 8.0)

var world_min_x: float = -80.0
var world_max_x: float = 80.0
var world_min_z: float = -60.0
var world_max_z: float = 60.0

var pulse_time: float = 0.0
var is_fullscreen_map: bool = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			toggle_map_size()
			get_viewport().set_input_as_handled()

func toggle_map_size() -> void:
	is_fullscreen_map = not is_fullscreen_map
	if is_fullscreen_map:
		set_anchors_preset(Control.PRESET_CENTER)
		offset_left = -380
		offset_top = -260
		offset_right = 380
		offset_bottom = 260
	else:
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -250
		offset_top = 16
		offset_right = -20
		offset_bottom = 186
	queue_redraw()

func _process(delta: float) -> void:
	pulse_time += delta * 4.0
	queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var font := ThemeDB.fallback_font

	# 1. OCEAN BACKGROUND
	draw_rect(Rect2(0, 0, w, h), Color(0.035, 0.13, 0.25, 0.98), true)

	# 2. TENJO ISLAND COASTLINE & BEACH (Matching reference map 5-region geography)
	var island_beach_pts := PackedVector2Array()
	var raw_beach_coords: Array[Vector3] = [
		Vector3(-28, 0, -42), Vector3(-18, 0, -56), Vector3(0, 0, -58), Vector3(18, 0, -56), Vector3(28, 0, -42),
		Vector3(34, 0, -36), Vector3(72, 0, -35), Vector3(76, 0, -18), Vector3(76, 0, 16), Vector3(70, 0, 36),
		Vector3(34, 0, 36), Vector3(22, 0, 42), Vector3(10, 0, 52), Vector3(-15, 0, 54), Vector3(-35, 0, 50),
		Vector3(-45, 0, 36), Vector3(-58, 0, 28), Vector3(-74, 0, 24), Vector3(-76, 0, 6), Vector3(-74, 0, -16),
		Vector3(-55, 0, -20), Vector3(-36, 0, -35)
	]
	for pt in raw_beach_coords:
		island_beach_pts.append(world_to_map(pt))
	draw_colored_polygon(island_beach_pts, Color(0.79, 0.68, 0.45, 1.0))

	# 3. INTERIOR ISLAND LANDMASS
	var island_land_pts := PackedVector2Array()
	var raw_land_coords: Array[Vector3] = [
		Vector3(-26, 0, -40), Vector3(-16, 0, -53), Vector3(0, 0, -55), Vector3(16, 0, -53), Vector3(26, 0, -40),
		Vector3(32, 0, -34), Vector3(69, 0, -33), Vector3(73, 0, -16), Vector3(73, 0, 14), Vector3(67, 0, 33),
		Vector3(32, 0, 33), Vector3(20, 0, 39), Vector3(8, 0, 49), Vector3(-14, 0, 51), Vector3(-33, 0, 47),
		Vector3(-43, 0, 34), Vector3(-55, 0, 26), Vector3(-71, 0, 22), Vector3(-73, 0, 6), Vector3(-71, 0, -14),
		Vector3(-53, 0, -18), Vector3(-34, 0, -33)
	]
	for pt in raw_land_coords:
		island_land_pts.append(world_to_map(pt))
	draw_colored_polygon(island_land_pts, Color(0.25, 0.43, 0.24, 1.0))
	island_beach_pts.append(island_beach_pts[0])
	draw_polyline(island_beach_pts, Color(0.97, 0.82, 0.52, 1.0), 1.5, true)

	# 4. WATER BODIES (Palace Lake in North, Swamp Waterways in South)
	# Palace Lake (Danau Istana)
	var lake_pts := PackedVector2Array()
	for pt in [
		Vector3(-16, 0, -36), Vector3(0, 0, -38), Vector3(16, 0, -36),
		Vector3(14, 0, -30), Vector3(0, 0, -28), Vector3(-14, 0, -30)
	]:
		lake_pts.append(world_to_map(pt))
	draw_colored_polygon(lake_pts, Color(0.12, 0.48, 0.65, 0.95))

	# Southern Swamp Canals & Ponds
	var swamp_col := Color(0.1, 0.32, 0.25, 0.95)
	for sc in [
		Rect2(world_to_map(Vector3(-44, 0, 38)), world_to_map(Vector3(-26, 0, 46)) - world_to_map(Vector3(-44, 0, 38))),
		Rect2(world_to_map(Vector3(-22, 0, 44)), world_to_map(Vector3(-2, 0, 52)) - world_to_map(Vector3(-22, 0, 44))),
		Rect2(world_to_map(Vector3(6, 0, 38)), world_to_map(Vector3(22, 0, 46)) - world_to_map(Vector3(6, 0, 38)))
	]:
		draw_rect(sc.abs(), swamp_col, true)

	# Sawah Plots (Rice Paddies in South)
	var sawah_col := Color(0.38, 0.68, 0.25, 0.9)
	for sp in [Vector3(-24, 0, 34), Vector3(-12, 0, 34), Vector3(4, 0, 38)]:
		var m_sp = world_to_map(sp)
		draw_rect(Rect2(m_sp.x - 6, m_sp.y - 4, 12, 8), sawah_col, true)

	# 5. RAILWAY LINE & STASIUN TENJO (East-West across Central)
	var r_start = world_to_map(Vector3(-65, 0, -5))
	var r_end = world_to_map(Vector3(68, 0, -5))
	draw_line(r_start, r_end, Color(0.32, 0.35, 0.38, 1.0), 3.5)
	draw_line(r_start, r_end, Color(0.85, 0.85, 0.88, 0.8), 1.0)

	# Roads are read from the same registered surfaces the vehicle can drive on.
	_draw_drivable_surfaces()

	# 7. REGIONAL LANDMARKS & SIGNS
	# Region 1: Royal Palace of King Ari
	var palace_m = world_to_map(Vector3(0, 0, -50))
	draw_circle(palace_m, 5.0, Color(0.7, 0.5, 0.12, 0.95))
	draw_string(font, palace_m + Vector2(-3, 3), "K", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(1.0, 0.92, 0.55))
	draw_string(font, palace_m + Vector2(-22, -8), "Istana Raja Ari", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.88, 0.55))

	# Region 2: SPPG Central Kitchen & Logistics
	var sppg_m = world_to_map(sppg_pos)
	draw_circle(sppg_m, 6.0, Color(0.08, 0.15, 0.12, 0.9))
	draw_circle(sppg_m, 4.0, Color(0.18, 0.95, 0.53, 1.0))
	draw_string(font, sppg_m + Vector2(-16, -8), "SPPG", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.72, 1.0, 0.79))

	# Region 3: Tenjo Station & Trade Center
	var station_m = world_to_map(Vector3(-10, 0, -10))
	draw_string(font, station_m + Vector2(-6, 3), "T", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(0.84, 0.92, 1.0))
	draw_string(font, station_m + Vector2(-18, -8), "St. Tenjo", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.85, 0.9, 1.0))

	var market_m = world_to_map(Vector3(-8, 0, 8))
	draw_string(font, market_m + Vector2(-6, 3), "M", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color(1.0, 0.78, 0.42))

	# SPBU (Gas Station)
	var spbu_m = world_to_map(spbu_pos)
	draw_circle(spbu_m, 5.0, Color(0.12, 0.68, 0.96, 1.0))
	draw_string(font, spbu_m + Vector2(7, 3), "SPBU", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.55, 0.9, 1.0))

	# Road Blockade (Demonstran)
	var block_m = world_to_map(blockade_pos)
	draw_rect(Rect2(block_m.x - 7, block_m.y - 3, 14, 6), Color(0.92, 0.18, 0.18, 0.95), true)
	draw_string(font, block_m + Vector2(-14, -6), "Blokade", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.62, 0.52))

	# 8. THE 5 SCHOOLS (Region 4: Eastern Modern Housing & Schools)
	var gm = get_node_or_null("/root/GameManager")
	if gm and "schools_data" in gm:
		for i in range(gm.schools_data.size()):
			var s_data: Dictionary = gm.schools_data[i]
			var s_pos = world_to_map(s_data["pos"])
			var is_current: bool = (i == gm.get_active_school_index() and gm.current_state == gm.State.DELIVERING)
			var is_done: bool = s_data.get("delivered", false)
			_draw_school_marker(font, s_pos, gm.get_school_route_position(i) - 1, s_data["short_name"], is_current, is_done)

	# 9. DYNAMIC TRAFFIC CARS
	var npc_cars = get_tree().get_nodes_in_group("npc_traffic")
	for npc in npc_cars:
		if is_instance_valid(npc) and npc is Node3D:
			var npc_pos = world_to_map(npc.global_position)
			draw_circle(npc_pos, 3.0, Color(1.0, 0.72, 0.18, 0.95))

	# 10. PLAYER CAR POSITION & FORWARD HEADING ARROW
	if player and is_instance_valid(player):
		var p_pos = player.global_position
		if player.has_method("get_global_transform_interpolated"):
			p_pos = player.get_global_transform_interpolated().origin
		var car_pos = world_to_map(p_pos)
		var forward_angle = -player.global_rotation.y - PI / 2.0

		draw_circle(car_pos, 6.5, Color(0.08, 0.2, 0.3, 0.8))
		draw_circle(car_pos, 4.5, Color(0.9, 0.98, 1.0))
		var dir_vec = Vector2(cos(forward_angle), sin(forward_angle)) * 8.5
		draw_line(car_pos, car_pos + dir_vec, Color(0.1, 0.82, 1.0, 1.0), 2.5)

	_draw_map_panels(font, gm, w, h)

func _draw_drivable_surfaces() -> void:
	var surfaces := get_tree().get_nodes_in_group("drivable_surface")
	for surface in surfaces:
		if not surface is Node3D:
			continue
		var surface_size: Variant = surface.get_meta("drivable_surface_size", Vector3.ZERO)
		if not surface_size is Vector3:
			continue

		var surface_name: String = surface.name
		var is_bridge := surface_name.begins_with("Bridge_")
		var has_markings := (
			surface_name.begins_with("MainRoad_")
			or surface_name.begins_with("CentralRoad_")
			or surface_name.begins_with("WestRingRoad_")
			or surface_name.begins_with("NorthLakeRoad_")
			or surface_name.begins_with("NorthConnector_")
			or surface_name.begins_with("EastGrid_")
			or surface_name.begins_with("SouthAccess_")
			or surface_name.begins_with("SouthAsphaltRoad_")
			or surface_name.begins_with("HospitalAccess_")
			or surface_name.begins_with("OfficeAccess_")
		)
		var road_color := Color(0.19, 0.22, 0.29, 1.0)
		if is_bridge:
			road_color = Color(0.62, 0.43, 0.25, 1.0)

		var half_width: float = surface_size.x * 0.5
		var half_length: float = surface_size.z * 0.5
		var corners := PackedVector2Array()
		for local_point in [
			Vector3(-half_width, 0.0, -half_length),
			Vector3(half_width, 0.0, -half_length),
			Vector3(half_width, 0.0, half_length),
			Vector3(-half_width, 0.0, half_length)
		]:
			corners.append(world_to_map(surface.to_global(local_point)))

		draw_colored_polygon(corners, road_color)
		var outline := corners.duplicate()
		outline.append(outline[0])
		draw_polyline(outline, Color(0.75, 0.78, 0.73, 0.72), 0.8, true)

		if has_markings:
			_draw_road_markings(surface, surface_size)

func _draw_road_markings(surface: Node3D, surface_size: Vector3) -> void:
	var horizontal := surface_size.x >= surface_size.z
	var road_length: float = surface_size.x if horizontal else surface_size.z
	for dash_index in range(int(road_length / 4.0)):
		var along := -road_length * 0.5 + 2.0 + dash_index * 4.0
		var start_local := Vector3(along - 0.9, 0.0, 0.0) if horizontal else Vector3(0.0, 0.0, along - 0.9)
		var end_local := Vector3(along + 0.9, 0.0, 0.0) if horizontal else Vector3(0.0, 0.0, along + 0.9)
		draw_line(
			world_to_map(surface.to_global(start_local)),
			world_to_map(surface.to_global(end_local)),
			Color(0.9, 0.86, 0.67, 0.75),
			0.8,
			true
		)

func _draw_school_marker(
	font: Font,
	marker_position: Vector2,
	school_index: int,
	school_name: String,
	is_current: bool,
	is_done: bool
) -> void:
	var marker_color := Color(0.58, 0.7, 0.76, 1.0)
	if is_done:
		marker_color = Color(0.24, 0.82, 0.48, 1.0)
	elif is_current:
		marker_color = Color(1.0, 0.69, 0.18, 1.0)

	var marker_radius := 6.0
	if is_current:
		marker_radius += sin(pulse_time) * 1.0
		draw_circle(marker_position, marker_radius + 4.0, Color(1.0, 0.7, 0.12, 0.22))
	draw_circle(marker_position + Vector2(0.0, 1.5), marker_radius + 1.0, Color(0.02, 0.08, 0.12, 0.85))
	draw_circle(marker_position, marker_radius, marker_color)

	var roof := PackedVector2Array([
		marker_position + Vector2(-4.2, -1.0),
		marker_position + Vector2(0.0, -4.6),
		marker_position + Vector2(4.2, -1.0)
	])
	draw_colored_polygon(roof, Color(0.98, 0.98, 0.91, 1.0))
	draw_rect(Rect2(marker_position + Vector2(-3.2, -1.0), Vector2(6.4, 4.4)), Color(0.98, 0.98, 0.91, 1.0))
	draw_rect(Rect2(marker_position + Vector2(-1.0, 0.6), Vector2(2.0, 2.8)), marker_color.darkened(0.35))
	draw_rect(Rect2(marker_position + Vector2(-2.5, -0.2), Vector2(1.0, 1.1)), Color(0.18, 0.54, 0.73, 1.0))
	draw_rect(Rect2(marker_position + Vector2(1.5, -0.2), Vector2(1.0, 1.1)), Color(0.18, 0.54, 0.73, 1.0))
	draw_string(font, marker_position + Vector2(7.0, 3.0), str(school_index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)

	if is_fullscreen_map or is_current:
		var label_color := Color(1.0, 0.9, 0.62) if is_current else Color(0.91, 0.95, 0.91)
		var label_x := marker_position.x + 10.0
		var label_width := size.x - label_x - 4.0
		if label_width < 40.0:
			label_x = max(4.0, marker_position.x - 76.0)
			label_width = marker_position.x - label_x - 8.0
		draw_string(font, Vector2(label_x, marker_position.y + 4.0), school_name, HORIZONTAL_ALIGNMENT_LEFT, label_width, 8, label_color)

func _draw_map_panels(font: Font, game_manager: Node, map_width: float, map_height: float) -> void:
	draw_rect(Rect2(0.0, 0.0, map_width, 21.0), Color(0.025, 0.07, 0.12, 0.88), true)
	draw_string(font, Vector2(8.0, 15.0), "TENJO  /  RUTE MBG", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.93, 0.97, 0.93))

	draw_rect(Rect2(0.0, map_height - 22.0, map_width, 22.0), Color(0.025, 0.07, 0.12, 0.9), true)
	var goal_text := "MENUNGGU MISI"
	if game_manager and game_manager.current_state == game_manager.State.AT_SPPG:
		goal_text = "AMBIL RANSUM DI SPPG"
	elif game_manager and game_manager.current_state == game_manager.State.DELIVERING:
		var school_index: int = game_manager.get_active_school_index()
		if school_index >= 0 and school_index < game_manager.schools_data.size():
			var school: Dictionary = game_manager.schools_data[school_index]
			var distance := player.global_position.distance_to(game_manager.get_active_target_pos()) if player and is_instance_valid(player) else 0.0
			goal_text = "%d/%d  %s  %dm" % [
				school_index + 1,
				game_manager.total_schools,
				school["short_name"],
				int(distance)
			]
	elif game_manager and game_manager.current_state == game_manager.State.FINISHED:
		goal_text = "SEMUA RANSUM TERKIRIM"
	elif game_manager and game_manager.current_state == game_manager.State.FAILED:
		goal_text = "MISI GAGAL"
	draw_string(font, Vector2(8.0, map_height - 7.0), goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.87, 0.44))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.72, 0.86, 0.82, 0.95), false, 1.5)

func world_to_map(world_pos: Vector3) -> Vector2:
	var pad = 12.0
	var nx = inverse_lerp(world_min_x, world_max_x, world_pos.x)
	var nz = inverse_lerp(world_min_z, world_max_z, world_pos.z)
	var mx = lerp(pad, size.x - pad, nx)
	var my = lerp(pad, size.y - pad, nz)
	return Vector2(mx, my)
