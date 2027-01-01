extends SceneTree
## Drive the real scene, using a dedicated slot even outside CI.

var failures := 0
var checks := 0


func _init() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", message)


func check_landscape(coast: Node3D) -> void:
	var markings: MultiMesh = coast.get_node("HighwayPaint").multimesh
	check(markings.instance_count == 30, "highway centerline length")
	var end_z: float = coast.PAINT_START + markings.instance_count * markings.mesh.get_aabb().size.x
	check(end_z > 210 and end_z < 216, "paint ends before scenic overlook")
	var trees: MultiMesh = coast.get_node("Windbreaks").multimesh
	check(trees.mesh.get_surface_count() == 3, "foliage surfaces grouped by material")
	var clear := true
	# The headless dummy renderer returns identity transforms for MultiMesh reads.
	check(coast.grove_origins.size() == trees.instance_count and trees.instance_count > 0, "tree placement count")
	for pos in coast.grove_origins:
		if absf(pos.x) < 9 or (pos.z >= 134 and pos.z <= 156 and pos.x < 28):
			clear = false
	check(clear, "groves leave the driving lanes and workshop apron clear")
	var trunks := coast.get_node("GroveTrunks")
	check(trunks.get_child_count() == trees.instance_count * 3, "one collider per grove trunk")
	var road_clear := true
	for trunk in trunks.get_children():
		var center: Vector3 = trunk.position
		var radius: float = trunk.shape.radius
		if absf(center.x) - radius < 6.0 or (center.z >= 134 and center.z <= 156 and center.x - radius < 25):
			road_clear = false
	check(road_clear, "trunk colliders leave the highway and workshop apron clear")


func _run() -> void:
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	main.save_slot = "campaign_test_" + str(OS.get_process_id())
	root.add_child(main)
	var director := root.get_node("CinematicDirector")
	var mission := root.get_node("MissionManager")
	var state := root.get_node("GameState")
	var saves := root.get_node("SaveManager")
	var world: Node = main._mission_scene
	var details: Node = world.details
	check_landscape(details.get_node("Coast"))
	for model in ["Building_Small_1", "Building_Medium_2_001", "Prop_Planter_Single", "Prop_ManholeCover", "Prop_Drain", "Floor_Jack_Stands_Creeper", "Rolling_Tool_Chest", "Exterior_Lot_Props_Set"]:
		check(details.has_node(model), "installed model " + model)
	check(not details.has_node("Fuel_Pump_Dispenser"), "no dispenser at Warsaw")
	check(not details.has_node("Prop_Bollard"), "no orphan dispenser bollards")
	var clips := 0
	for animator in details.find_children("*", "AnimationPlayer", true, false):
		clips += animator.get_animation_list().size()
	check(clips == 5, "three chest, one jack and one dumpster clip without nozzle clips")
	var path: String = saves.get_slot_path(main.save_slot)
	main._on_start_mission_01()
	check(director.current_sequence_id == "m01_opening_memory", "opening memory")
	director.skip_sequence()
	check(director.current_sequence_id == "m01_prologue", "opening leads to prologue")
	director.skip_sequence()
	main._on_continue_saved()
	check(mission.current_checkpoint == "gameplay_neighborhood", "neighborhood restore")
	main._begin_epilogue()
	director.skip_sequence()
	check(mission.completed_missions.has("mission_01"), "first chapter complete")
	main.hud._completion.next.pressed.emit()
	check(not main.hud._mission_complete_panel.visible, "next button closes completion")
	check(director.current_sequence_id == "m02_prologue", "workshop prologue")
	director.skip_sequence()
	# Exercise the older checkpoint-only payload before loading full snapshots.
	saves.save_game(main.save_slot, {"checkpoint": "m02_inspect_truck"})
	world.player.position = Vector3.ZERO
	main._on_continue_saved()
	check(world.player.position.is_equal_approx(Vector3(10.8, 0.05, 144.2)), "legacy workshop spawn")
	main._save_checkpoint()
	for step in ["m02_inspect_truck", "m02_collect_parts", "m02_install_parts"]:
		var car_position: Vector3 = world.mateo_car.position
		world.mateo_car.position = Vector3.ZERO
		var expected: Vector3 = world.player.global_position
		world.player.position = Vector3.ZERO
		mission.set_checkpoint("stale")
		main._on_continue_saved()
		check((details.chest.current_animation_position > 0) == (step != "m02_inspect_truck"), "tool lid restored " + step)
		check(mission.current_checkpoint == step, "checkpoint " + step)
		check(world.mateo_car.position.is_equal_approx(car_position), "sedan position " + step)
		check(world.player.global_position.is_equal_approx(expected), "position " + step)
		check(world._parts_station.active == (step == "m02_collect_parts"), "parts availability " + step)
		check(world._truck_station.active == (step != "m02_collect_parts"), "truck availability " + step)
		world.player.position.x += 1
		var station: Node = world._parts_station if world._parts_station.active else world._truck_station
		station.interact(world.player)
	check(director.current_sequence_id == "m02_epilogue", "repair leads to epilogue")
	director.skip_sequence()
	main._on_continue_saved()
	check(main.hud._mission_complete_panel.visible and not main.hud._completion.next.visible, "complete slot shows correct actions")
	var before := FileAccess.get_file_as_string(path)
	var campaign: Dictionary = mission.serialize()
	var game: Dictionary = state.serialize()
	for part in ["prologue", "epilogue"]:
		main._replay(part)
		check(director.current_sequence_id == "m02_" + part, "chapter-aware replay")
		if part == "prologue":
			director.skip_sequence()
		else:
			for i in range(32):
				if not director.is_playing:
					break
				director._process(120.0)
			check(not director.is_playing, "natural replay completion")
		check(before == FileAccess.get_file_as_string(path), "replay preserves file")
		check(campaign == mission.serialize() and game == state.serialize(), "replay preserves campaign")
	mission.set_phase(mission.Phase.COMPLETE)
	check(game == state.serialize(), "no duplicate rewards")
	DirAccess.remove_absolute(path)
	main.queue_free()
	root.get_node("AudioManager").stop_all()
	await create_timer(0.35).timeout
	print("Campaign Tests: %d passed, %d failed" % [checks - failures, failures])
	quit(1 if failures else 0)
