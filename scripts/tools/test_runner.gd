extends Node

func _ready() -> void:
	print("==================================================")
	print("AUTOMATED VERIFICATION: TENJO ISLAND REMODELING")
	print("==================================================")

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	if not main_scene:
		printerr("[FAIL] Could not load res://scenes/main.tscn")
		get_tree().quit(1)
		return
	print("[PASS] main.tscn loaded successfully")

	var root_node := main_scene.instantiate() as Node3D
	add_child(root_node)

	# Allow 1 frame for ready to propagate to all children
	await get_tree().process_frame

	# 1. Environment Verification
	var env := root_node.get_node_or_null("TenjoIslandEnvironment")
	assert(env != null, "TenjoIslandEnvironment node must exist")
	print("[PASS] TenjoIslandEnvironment exists and initializes")
	var road_network := root_node.get_node_or_null("RoadNetwork")
	assert(road_network != null, "RoadNetwork must exist")
	var dynamic_hazards := road_network.get_node_or_null("DynamicRoadHazards")
	assert(dynamic_hazards != null, "Level-scaled road hazards manager must exist")
	assert(road_network.get_node_or_null("LandMine1") != null, "Road mine scene must be placed on the road")
	assert(road_network.get_node_or_null("LandMine2") != null and road_network.get_node_or_null("LandMine3") != null, "Several road mines must be placed")
	assert(road_network.get_node("LandMine1").get_node_or_null("MineWarningSign") != null, "Each mine must show a warning sign")
	assert(dynamic_hazards.get_dynamic_hazard_counts() == {"mines": 0, "potholes": 0}, "Level 1 should keep the authored base hazard counts")
	assert(road_network.get_node_or_null("Pothole1") != null, "Pothole scene must be placed on the road")
	assert(road_network.get_node_or_null("Pothole4") != null, "Several potholes must be placed")
	assert(load("res://scenes/environment/asphalt_repair_tools.tscn") is PackedScene, "Asphalt repair visuals must load")
	assert(load("res://scenes/environment/tactical_shovel.tscn") is PackedScene, "Shovel visual must load")
	assert(not GameManager.tools_catalog.has("kit_perbaikan"), "The old complete repair kit must be removed")

	# Check Regional Landmarks
	var ocean := env.get_node_or_null("SurroundingOcean")
	assert(ocean != null, "SurroundingOcean must exist")
	print("[PASS] SurroundingOcean generated")

	var palace := env.get_node_or_null("PalaceMainKeep")
	assert(palace != null, "PalaceMainKeep in Northern Region must exist")
	assert(palace.position.z < -40.0, "Palace must be in North Region (z < -40)")
	print("[PASS] Region 1 (North) Royal Palace of King Ari verified at z = %0.1f" % palace.position.z)

	var lake := env.get_node_or_null("PalaceLakeWater")
	assert(lake != null, "PalaceLakeWater must exist")
	print("[PASS] Palace Lake verified")

	var sppg_kitchen := env.get_node_or_null("SPPG_CentralKitchenMain")
	assert(sppg_kitchen != null, "SPPG Central Kitchen in Western Region must exist")
	assert(sppg_kitchen.position.x < -35.0, "SPPG Kitchen must be in Western Region (x < -35)")
	print("[PASS] Region 2 (West) SPPG Central Kitchen verified at x = %0.1f" % sppg_kitchen.position.x)

	var station := env.get_node_or_null("StationBuildingMain")
	assert(station != null, "StationBuildingMain in Central Region must exist")
	print("[PASS] Region 3 (Central) Tenjo Station verified")

	# Check 5 Schools in Region 4
	for i in range(1, 6):
		var school_zone := root_node.get_node_or_null("School_%d" % i)
		assert(school_zone != null, "School_%d node must exist" % i)
		assert(school_zone.position.x > 15.0, "School_%d must be in Eastern Region (x > 15)" % i)
		print("[PASS] School_%d verified at %s" % [i, str(school_zone.position)])
	print("[PASS] Region 4 (East) 5 Dedicated Schools verified")

	# Region 5 Outskirts & Swamp
	var sawah := env.get_node_or_null("SawahField")
	assert(sawah != null, "SawahField in Southern Region must exist")
	var bridge := env.get_node_or_null("Bridge_CentralWetland")
	assert(bridge != null, "Swamp timber bridges must exist")
	print("[PASS] Region 5 (South) Sawah & Swamp Bridges verified")

	# 2. Road Network Collision Check
	var main_road := env.get_node_or_null("MainRoad_EW") as StaticBody3D
	assert(main_road != null, "MainRoad_EW must be a StaticBody3D with collision")
	print("[PASS] MainRoad_EW StaticBody3D with collision verified")
	var north_connector := env.get_node_or_null("NorthConnector_WestToLake") as StaticBody3D
	assert(north_connector != null, "Western ring road must connect to the northern lake loop")
	print("[PASS] North route connector verified")
	var south_access := env.get_node_or_null("SouthAccess_WestToEast") as StaticBody3D
	assert(south_access != null and south_access.is_in_group("drivable_surface"), "Southern asphalt access must connect the western ring and eastern grid")
	var hospital_access := env.get_node_or_null("HospitalAccess_MainRoad") as StaticBody3D
	assert(hospital_access != null and hospital_access.is_in_group("drivable_surface"), "Hospital must have asphalt access from the main road")
	var office_access := env.get_node_or_null("OfficeAccess_SouthAvenue") as StaticBody3D
	assert(office_access != null and office_access.is_in_group("drivable_surface"), "Office access must connect to the southern avenue")
	print("[PASS] Southern, hospital, and office asphalt access roads verified")
	for segment_idx in range(1, 7):
		var southern_road := env.get_node_or_null("SouthAsphaltRoad_Sec%d" % segment_idx) as StaticBody3D
		assert(
			southern_road != null and southern_road.is_in_group("drivable_surface"),
			"Southern asphalt segment %d must be drivable" % segment_idx
		)
	print("[PASS] Six southern scenic asphalt segments are registered as drivable")
	var hospital := root_node.get_node_or_null("CityBuildings/BuildingHospital")
	assert(hospital != null, "The existing hospital must remain in the city")
	var office := env.get_node_or_null("TenjoOfficeMain") as StaticBody3D
	assert(office != null, "Tenjo office must be built in the eastern city")
	assert(env.get_node_or_null("TenjoOfficeSign") != null, "Tenjo office must have a visible sign")
	print("[PASS] Hospital and Tenjo office landmarks verified")
	var traffic_signals := get_tree().get_nodes_in_group("traffic_signals")
	assert(traffic_signals.size() == 3, "Exactly three traffic signals must be installed at major intersections")
	var traffic_light := traffic_signals[0]
	assert(traffic_light.has_method("get_approach_speed_limit"), "Traffic light must enforce vehicle speed limits")
	assert(traffic_light.get_phase_name() in ["MERAH - BERHENTI", "KUNING - HATI-HATI", "HIJAU - JALAN"], "Traffic light must expose its current instruction")
	assert(is_equal_approx(traffic_light.get_phase_duration_seconds(), 10.0), "Traffic light phase must change every 10 seconds")
	assert(traffic_light.get_node_or_null("RedLight") != null, "Traffic light must have one red bulb")
	assert(traffic_light.get_node_or_null("YellowLight") != null, "Traffic light must have one yellow bulb")
	assert(traffic_light.get_node_or_null("GreenLight") != null, "Traffic light must have one green bulb")
	assert(traffic_light.get_child_count() == 6, "Traffic light must contain exactly three bulbs, housing, pole, and phase label")
	traffic_light.set("phase", 0)
	traffic_light._update_lights()
	var red_bulb := traffic_light.get_node("RedLight") as MeshInstance3D
	var yellow_bulb := traffic_light.get_node("YellowLight") as MeshInstance3D
	var green_bulb := traffic_light.get_node("GreenLight") as MeshInstance3D
	var yellow_material := yellow_bulb.material_override as StandardMaterial3D
	var green_material := green_bulb.material_override as StandardMaterial3D
	assert(yellow_material.albedo_color.is_equal_approx(Color(0.28, 0.29, 0.3)), "Inactive yellow lamp must be gray when red is active")
	assert(green_material.albedo_color.is_equal_approx(Color(0.28, 0.29, 0.3)), "Inactive green lamp must be gray when red is active")
	var red_limit: float = traffic_light.get_approach_speed_limit(
		traffic_light.get("intersection_position") + Vector3(-4.0, 0.0, 0.0),
		Vector3.RIGHT,
		15.0,
		48.0
	)
	assert(is_zero_approx(red_limit), "Red light must stop vehicles at the stop line")
	traffic_light.set("phase", 1)
	traffic_light._update_lights()
	var red_material := red_bulb.material_override as StandardMaterial3D
	assert(red_material.albedo_color.is_equal_approx(Color(0.28, 0.29, 0.3)), "Inactive red lamp must be gray when yellow is active")
	assert(green_material.albedo_color.is_equal_approx(Color(0.28, 0.29, 0.3)), "Inactive green lamp must be gray when yellow is active")
	var yellow_limit: float = traffic_light.get_approach_speed_limit(
		traffic_light.get("intersection_position") + Vector3(-4.0, 0.0, 0.0),
		Vector3.RIGHT,
		15.0,
		48.0
	)
	assert(is_zero_approx(yellow_limit), "Yellow light must stop vehicles at the stop line")
	traffic_light.set("phase", 2)
	traffic_light._update_lights()
	assert(red_material.albedo_color.is_equal_approx(Color(0.28, 0.29, 0.3)), "Inactive red lamp must be gray when green is active")
	assert(yellow_material.albedo_color.is_equal_approx(Color(0.28, 0.29, 0.3)), "Inactive yellow lamp must be gray when green is active")
	var green_limit: float = traffic_light.get_approach_speed_limit(
		traffic_light.get("intersection_position") + Vector3(-12.0, 0.0, 0.0),
		Vector3.RIGHT,
		15.0,
		48.0
	)
	assert(is_equal_approx(green_limit, 15.0), "Green light must allow normal road speed")
	print("[PASS] Traffic lights show one active color at a time and enforce stop-line rules")

	# 3. SPPG Depot & Player Car
	var car := root_node.get_node_or_null("PlayerCar")
	assert(car != null, "PlayerCar must exist")
	assert(car.position.x < -35.0, "PlayerCar must spawn in Western Region near SPPG")
	print("[PASS] PlayerCar verified at %s" % str(car.position))

	var sppg_depot := root_node.get_node_or_null("SPPG_Depot")
	assert(sppg_depot != null, "SPPG_Depot must exist")
	print("[PASS] SPPG_Depot verified at %s" % str(sppg_depot.position))

	# 4. GameManager Gameplay Cycle
	var gm = get_node_or_null("/root/GameManager")
	assert(gm != null, "GameManager autoload must exist")
	print("[PASS] GameManager autoload found")

	gm.start_new_campaign()
	assert(gm.current_state == gm.State.AT_SPPG, "Game should start AT_SPPG")
	assert(gm.food_condition == 100.0, "Initial food condition must be 100")
	assert(gm.current_fuel == 40.0, "Initial fuel must be 40L")
	assert(gm.current_level == 1 and gm.total_schools == 5, "A new campaign must start at level 1 with five schools")
	assert(gm.school_route_order.size() == gm.total_schools, "Route must include every school")
	var mission_starting_coins: int = gm.coins
	var unique_school_names := {}
	var unique_route_indices := {}
	for school in gm.schools_data:
		assert(gm.SCHOOL_NAME_POOL.has(school["name"]), "School names must come from the supplied pool")
		unique_school_names[school["name"]] = true
	assert(unique_school_names.size() == gm.total_schools, "Each mission must select unique school names")
	for school_idx in gm.school_route_order:
		assert(school_idx >= 0 and school_idx < gm.schools_data.size(), "Route indices must reference existing schools")
		unique_route_indices[school_idx] = true
	assert(unique_route_indices.size() == gm.total_schools, "Route order must visit each school exactly once")
	print("[PASS] Initial state: AT_SPPG, Food: 100%, Fuel: 40L")
	print("[PASS] Five distinct schools and route order randomized from the 50-name pool")

	# Test pickup MBG at SPPG
	sppg_depot.interact(car)
	assert(gm.current_state == gm.State.DELIVERING, "State should be DELIVERING after SPPG pickup")
	print("[PASS] SPPG Pickup succeeded, State: DELIVERING, Target: %s" % gm.get_active_target_name())

	# Deliver in the randomized order selected for this mission.
	var first_school_idx: int = gm.get_active_school_index()
	var s1 = root_node.get_node_or_null("School_%d" % (first_school_idx + 1))
	assert(s1 != null, "First randomized school zone must exist")
	s1.interact(car)
	assert(gm.schools_delivered_count == 1, "Delivered count should be 1")
	assert(gm.current_school_idx == 1, "Current school idx should advance to 1")
	print("[PASS] School 1 delivery succeeded, Next target: %s" % gm.get_active_target_name())

	# Test deliver remaining schools in the randomized route.
	while gm.current_state == gm.State.DELIVERING:
		var school_idx: int = gm.get_active_school_index()
		var s_node = root_node.get_node_or_null("School_%d" % (school_idx + 1))
		assert(s_node != null, "Randomized school zone must exist")
		s_node.interact(car)
	assert(gm.schools_delivered_count == gm.total_schools, "All schools should be delivered")
	assert(gm.current_state == gm.State.FINISHED, "Game state should be FINISHED after all deliveries")
	assert(gm.coins == mission_starting_coins + gm.total_schools * 4, "Mission completion must not pay the claimable bonus automatically")
	assert(gm.pending_reward_coins > 0, "Successful mission must offer claimable coins")
	assert(not gm.advance_to_next_level(), "Next level must require claiming the reward first")
	var coins_before_claim: int = gm.coins
	var claimed_reward: int = gm.pending_reward_coins
	assert(gm.claim_mission_reward(), "Reward should be claimable once")
	assert(gm.coins == coins_before_claim + claimed_reward, "Claim must add the reward to the player's coins")
	assert(not gm.claim_mission_reward(), "Reward must not be claimable twice")
	assert(gm.coins == coins_before_claim + claimed_reward, "A duplicate claim must not add more coins")
	gm.current_fuel = 23.5
	gm.owned_tools["sekop"] = 1
	gm.vehicle_upgrades["turbo"] = 2
	gm.owns_house = true
	var coins_before_level_up: int = gm.coins
	assert(gm.advance_to_next_level(), "Claimed mission should advance to the next level")
	assert(gm.current_level == 2 and gm.total_schools == 8, "Level 2 must add three schools")
	await get_tree().process_frame
	assert(dynamic_hazards.get_dynamic_hazard_counts() == {"mines": 1, "potholes": 1}, "Level 2 must add one mine and one pothole")
	assert(gm.coins == coins_before_level_up, "Coins must persist when advancing levels")
	assert(gm.current_fuel == 23.5, "Fuel must persist when advancing levels")
	assert(gm.owned_tools["sekop"] == 1, "Tool inventory must persist when advancing levels")
	assert(gm.vehicle_upgrades["turbo"] == 2, "Vehicle upgrades must persist when advancing levels")
	assert(gm.owns_house, "House ownership must persist when advancing levels")
	gm.start_delivery()
	assert(gm.current_fuel == 23.5, "Starting the next delivery must not refill fuel")
	var saved_level: int = gm.current_level
	var saved_coins: int = gm.coins
	gm.reset_game()
	assert(gm.current_level == saved_level, "Restarting a mission must preserve the current level")
	assert(gm.coins == saved_coins, "Restarting a mission must preserve coins")
	assert(gm.current_fuel == 23.5, "Restarting a mission must preserve remaining fuel")
	assert(gm.owned_tools["sekop"] == 1, "Restarting a mission must preserve tool inventory")
	assert(gm.vehicle_upgrades["turbo"] == 2, "Restarting a mission must preserve vehicle upgrades")
	assert(gm.owns_house, "Restarting a mission must preserve property ownership")
	assert(root_node.get_node_or_null("School_8") != null, "Level 2 must create delivery zones for added schools")
	assert(root_node.get_node_or_null("TenjoIslandEnvironment/Campus_07") != null, "Level 2 must create campuses for added schools")
	print("[PASS] One-time reward claim, coin preservation, and level 2 school expansion verified")

	# Test Fuel System
	gm.current_fuel = gm.max_fuel
	gm.reset_game()
	gm.start_delivery()
	gm.consume_fuel(5.0)
	assert(gm.current_fuel == 35.0, "Fuel should reduce to 35.0")
	var coins_before_fuel_purchase: int = gm.coins
	var fuel_purchased: float = gm.purchase_fuel()
	assert(fuel_purchased == 1.0, "One fuel purchase should add exactly one liter")
	assert(gm.current_fuel == 36.0, "One purchase should increase fuel by one liter")
	assert(
		gm.coins == coins_before_fuel_purchase - 10,
		"Each one-liter fuel purchase should cost exactly 10 coins"
	)
	assert(gm.purchase_fuel() == 1.0, "Fuel should be purchasable again on the next interaction")
	assert(gm.current_fuel == 37.0, "A second purchase should add another liter")
	assert(gm.coins == coins_before_fuel_purchase - 20, "Each interaction should charge separately")
	print("[PASS] One-liter fuel purchases and repeated purchase verified")

	# Test Season System
	gm.set_season(gm.Season.KEMARAU)
	assert(gm.current_season == gm.Season.KEMARAU, "Season should be KEMARAU")
	gm.toggle_season()
	assert(gm.current_season == gm.Season.HUJAN, "Season should toggle to HUJAN")
	print("[PASS] Season System (Kemarau & Hujan) verified")

	var saved_tool_test_coins: int = gm.coins
	var saved_engine_damage: int = gm.engine_damage
	var saved_engine_upgrade: int = gm.vehicle_upgrades["engine"]
	var saved_shovels: int = int(gm.owned_tools["sekop"])
	var saved_asphalt: int = int(gm.owned_tools["aspal"])
	gm.owned_tools["sekop"] = 0
	gm.owned_tools["aspal"] = 0
	gm.coins = 1000
	assert(gm.buy_tool("sekop") and gm.owned_tools["sekop"] == 1, "Buying a shovel should add one reusable tactical shovel")
	for mine_name in ["LandMine1", "LandMine2", "LandMine3"]:
		var mine := road_network.get_node(mine_name)
		assert(bool(mine.call("use_tool", "sekop")), "%s should be defusable with the same tactical shovel" % mine_name)
		assert(bool(mine.get("is_disarmed")), "%s should enter the disarmed state" % mine_name)
		assert(gm.owned_tools["sekop"] == 1, "Defusing a mine should not consume the reusable shovel")
	assert(gm.buy_tool("aspal") and gm.owned_tools["aspal"] == 1, "Buying asphalt should add exactly one use")
	assert(gm.consume_tool("aspal") and gm.owned_tools["aspal"] == 0, "Repairing a pothole should consume one asphalt bucket")
	assert(not gm.tools_catalog.has("kit_perbaikan"), "The complete repair kit must not be available")

	gm.engine_damage = 0
	gm.vehicle_upgrades["engine"] = 1
	gm.coins = 299
	gm.damage_engine()
	assert(gm.engine_damage == 1, "Each pothole collision should reduce engine condition by one level")
	assert(is_equal_approx(gm.get_engine_speed_multiplier(), 0.8), "Damaged engine condition should slow the vehicle")
	assert(not gm.upgrade_vehicle_part("engine"), "Engine restoration should require the normal upgrade cost")
	gm.coins = 300
	assert(gm.upgrade_vehicle_part("engine"), "The engine condition should be restorable using the normal workshop upgrade")
	assert(gm.engine_damage == 0 and gm.vehicle_upgrades["engine"] == 1, "Restoring condition should not change the purchased engine upgrade level")
	assert(gm.coins == 0, "Restoring one condition level should charge the normal engine upgrade cost")
	assert(is_equal_approx(gm.get_engine_speed_multiplier(), 1.0), "Restoring engine condition should restore normal speed")
	gm.coins = saved_tool_test_coins
	gm.engine_damage = saved_engine_damage
	gm.vehicle_upgrades["engine"] = saved_engine_upgrade
	gm.owned_tools["sekop"] = saved_shovels
	gm.owned_tools["aspal"] = saved_asphalt
	gm.coins_changed.emit(gm.coins)
	gm.engine_damage_changed.emit(gm.engine_damage)
	gm.tool_inventory_changed.emit()
	print("[PASS] Reusable shovel, single-use asphalt, pothole damage, and workshop restoration verified")

	# Test Minimap
	var minimap := root_node.get_node_or_null("HUD/Minimap")
	assert(minimap != null, "Minimap node must exist in HUD")
	print("[PASS] Minimap verified in HUD")

	print("==================================================")
	print("ALL VERIFICATION CHECKS PASSED WITH 100% SUCCESS!")
	print("==================================================")
	get_tree().quit(0)
