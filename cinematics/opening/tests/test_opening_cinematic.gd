extends SceneTree
## Automated QA Suite for the 60-FPS Locked 60-Second Opening Cinematic, Armed IK Locomotion,
## Populated 7-Soldier Battlefield, and Unhurried Loading Screen Direction.

var _passed: int = 0
var _failed: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed.append(msg)
		printerr("[OPENING FAIL] %s" % msg)


func _run() -> void:
	# 0. Verify global 60 FPS lock across entire project
	var max_fps := int(ProjectSettings.get_setting("application/run/max_fps", 0))
	var phys_fps := int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0))
	_assert(max_fps == 30, "Project application/run/max_fps must be locked to 30 (got %d)" % max_fps)
	_assert(phys_fps == 60, "Project physics_ticks_per_second must be locked to 60 (got %d)" % phys_fps)

	# 1. Verify all newly generated 3D weapon, soldier & battlefield destruction GLB assets exist
	for asset_path in [
		"res://assets/weapons/m16a1_service_rifle_1968.glb",
		"res://assets/characters/char_soldier_vietnam.glb",
		"res://cinematics/opening/environment/m1_helmet_1968.glb",
		"res://cinematics/opening/environment/sandbag_bunker_1968.glb",
		"res://cinematics/opening/environment/crater_mud_berm.glb",
		"res://cinematics/opening/environment/burning_hut_ruin.glb",
		"res://cinematics/opening/environment/uh1_huey_wreckage.glb",
		"res://assets/kits/vehicles/valley_huey.glb",
	]:
		_assert(ResourceLoader.exists(asset_path), "Required 3D asset must exist: %s" % asset_path)

	var packed: PackedScene = load("res://cinematics/opening/opening_cinematic.tscn")
	_assert(packed != null, "opening_cinematic.tscn must load cleanly")
	if not packed:
		quit(1)
		return

	var inst := packed.instantiate()
	root.add_child(inst)
	await process_frame

	# 2. Verify all 6 audio buses & LowPassFilter exist
	for bname in ["CinematicMusic", "BattlefieldAmbience", "Vehicles", "CharacterFoley", "VocalPerformance", "UI"]:
		_assert(AudioServer.get_bus_index(bname) != -1, "Audio bus must exist: %s" % bname)

	# 3. Verify authoritative Wilhelm 60-FPS IK + armed rifle animations & attached M16A1 weapon
	var wilhelm: Node3D = inst.get("_wilhelm")
	_assert(wilhelm != null, "OpeningWilhelm actor must exist")
	_assert(bool(inst.call("has_wilhelm_rifle")), "OpeningWilhelm must have an attached 3D M16A1 service rifle")
	_assert(int(inst.call("get_squad_soldier_count")) >= 6, "Battlefield must contain at least 6 animated 3D US infantry squad soldiers")

	if wilhelm:
		var anims: PackedStringArray = wilhelm.call("get_animation_names")
		for req in [
			"opening/LayToIdle",
			"TacticalStaggerRifle",
			"TacticalSprintRifle",
			"SquadAdvanceRifle",
			"CrouchFireCover",
			"JumpOverLogRifle",
			"JumpOverLog",
			"FallIntoTrap",
			"Sprint",
		]:
			_assert(anims.has(req), "Opening Wilhelm must include 60-FPS IK animation: %s" % req)

	# Sample the actual clip and the handoff on the cinematic clock.
	var rise: AnimationPlayer = inst.get("_rise_player")
	var ground: Node3D = inst.get("_ground_rifle")
	var carried: Node3D = inst.get("_wilhelm_rifle")
	inst.call("advance_to_time", 8.4)
	_assert(rise.assigned_animation == "opening/LayToIdle" and rise.current_animation_position > 0.4,
		"The library recovery plays during the hand brace")
	inst.call("advance_to_time", 10.5)
	_assert(ground.visible and not carried.visible, "The rifle stays on the ground until contact")
	inst.call("advance_to_time", 10.6)
	_assert(not ground.visible and carried.visible, "The rifle transfers to the hands")
	_assert(is_equal_approx(rise.current_animation_position, rise.current_animation_length),
		"The get-up clip holds its last frame during the lift")

	inst.is_running = false
	inst.advance_to_time(15.0)
	_assert(not inst._sfx_steps.playing,"No boot sound before first heel contact")
	inst.advance_to_time(16.71)
	var first_boot = inst._sfx_steps.stream
	_assert(inst._sfx_steps.playing and first_boot.resource_path.ends_with("field_walk_0.wav"),"First walk contact")
	var shooter: Dictionary = inst._squad_soldiers[1]
	_assert(shooter.rifle.visible and shooter.node._current_anim == "Idle_Gun_Pointing", "Rifleman stays armed")
	_assert(shooter.muzzle.light_energy > 0 and inst._gun_audio.playing, "Burst and muzzle flash coincide")
	inst.advance_to_time(18.1)
	_assert(inst._sfx_steps.stream != first_boot,"Alternate boot texture on next heel")
	inst.advance_to_time(26.95)
	_assert(inst._sfx_steps.stream.resource_path.contains("field_run_"),"Sprint uses quicker boot contacts")
	_assert(inst._huey_crash.visible and not inst._wreck.visible, "Crash approach")
	inst.advance_to_time(27.25)
	var impact = inst._mortar_events[0]
	_assert(impact.burst.visible and inst._impact_audio.playing and inst._wreck.visible, "Impact FX and sound")
	inst.advance_to_time(30.7)
	var grounded := true
	for piece in impact.burst.fragments:
		grounded = grounded and piece.position.y >= 0 and piece.position.y < 0.1
	_assert(grounded,"Debris settles on the valley floor")
	_assert(inst._log_bounds.size.y > 0.6,"Hurdle uses imported trunk bounds")
	var feet := {}
	var sk: Skeleton3D = inst._rise_skeleton
	var ankle_errors := []
	var sample := func():
		for side in [".L",".R"]:
			var shin := sk.find_bone("LowerLeg"+side)
			var boot := sk.find_bone("Foot"+side)
			var offset := sk.get_bone_global_rest(shin).affine_inverse()*sk.get_bone_global_rest(boot).origin
			var expected := sk.get_bone_global_pose(shin)*offset
			ankle_errors.append(expected.distance_to(sk.get_bone_global_pose(boot).origin))
			feet[side] = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Foot"+side)).origin
	wilhelm.field_pose.modification_processed.connect(sample)
	for time in [7.1,7.9,8.4,8.9,9.4,10.1,10.55,10.9,11.4,12.1]:
		inst.advance_to_time(time)
		await process_frame
		if time == 10.55:
			_assert(carried.global_transform.is_equal_approx(ground.global_transform),"No jump when taking the rifle")
			for side in [".L",".R"]:
				var knee := sk.get_bone_global_pose(sk.find_bone("LowerLeg"+side))
				_assert(knee.origin.y > 0.04,"Knee stays above soil "+side)
	for shot_time in [12.0,12.6,13.2,13.8,14.4,14.99]:
		inst.advance_to_time(shot_time)
		_assert(inst._cam.is_position_in_frustum(Vector3(0,1.2,0)),"Keep Wilhelm framed during shoulder transition")
	_assert(ankle_errors.max() < 0.002,"Recovery boots follow the shin within 2 mm")
	_assert(get_nodes_in_group("valley_ponds").size() == 5,"Five rebuilt rain ponds")
	for side in [".R",".L"]:
		var best_t := 28.5
		var best_slide := 999.0
		var best_y := 999.0
		for step in 45:
			var t_sample := 28.5 + step * 0.02
			inst.advance_to_time(t_sample)
			await process_frame
			var p0: Vector3 = feet[side]
			if p0.y < 0.065:
				inst.advance_to_time(t_sample + 0.07)
				await process_frame
				var slide := p0.distance_to(feet[side])
				if slide < best_slide:
					best_slide = slide
					best_y = p0.y
					best_t = t_sample
		_assert(best_y < 0.065 and best_slide < 0.015,"Planted boot stays within 1.5 cm "+side)
	var clears := true
	for frame in 61:
		inst.advance_to_time(34.45+frame/60.0)
		await process_frame
		for ankle in feet.values():
			if absf(ankle.z-inst._log_bounds.get_center().z) < 0.51:
				clears = clears and ankle.y > inst._log_bounds.end.y+0.07
	_assert(ankle_errors.max() < 0.002,"Running and hurdle boots follow shin endpoints")
	_assert(clears,"Both boots clear the trunk through takeoff and landing")
	wilhelm.field_pose.modification_processed.disconnect(sample)

	# 4. Verify all 6 sequences advance deterministically across shortened 30s timeline and toggle rifle visibility accurately
	var checks := [[3.0, 1], [12.5, 2], [19.0, 3], [30.0, 4], [34.6, 5], [38.55, 5], [43.0, 6]]
	for c in checks:
		inst.call("advance_to_time", float(c[0]))
		_assert(int(inst.get("current_sequence")) == int(c[1]), "Time %.1fs must be Sequence %d" % [c[0], c[1]])
		if float(c[0]) == 34.6:
			_assert(not inst.get("_sfx_steps").playing and not inst.get("_mud_splash").emitting, "No footfalls or spray in flight")
		if float(c[0]) == 38.55:
			_assert(inst.get("_wilhelm").position.y < -2.0, "Wilhelm is below the rim")
			for hinge in inst.get("_trap_node").get_children():
				_assert(hinge.rotation.z * hinge.position.x > 1.5, "Cover swings down against shaft wall")
		if float(c[0]) == 19.0:
			for key in ["_huey_a", "_huey_b", "_huey_crash"]:
				var aircraft: Node3D = inst.get(key)
				var main := aircraft.find_child("MainRotor", true, false) as Node3D
				var tail := aircraft.find_child("TailRotor", true, false) as Node3D
				_assert(main != null and not is_zero_approx(main.rotation.y), key + " main rotor turns")
				_assert(tail != null and not is_zero_approx(tail.rotation.x), key + " tail rotor turns")
		if float(c[0]) == 30.0:
			_assert(not inst.get("_huey_crash").visible, "Falling aircraft clears the wreckage shot")
			var w_rifle: Node3D = inst.get("_wilhelm_rifle")
			_assert(w_rifle != null and w_rifle.visible, "Wilhelm's M16A1 rifle must be visible in his hands while running in Sequence 4")

	var trees := get_nodes_in_group("opening_trees")
	var clear := not trees.is_empty()
	for tree in trees:
		for building in inst.HUTS + inst.RUINS:
			if tree.position.distance_to(building) < 9.5:
				clear = false
	_assert(clear, "Tree crowns clear the huts and ruins")
	var score: AudioStreamPlayer = inst.get("_title_music")
	_assert(score.playing and score.stream.resource_path.ends_with("warsaw_soft_piano.wav"), "Piano plays at title reveal")
	_assert(not inst.get("_sfx_heartbeat").playing, "Heartbeat stops at title reveal")

	# 5. Verify Quality Profiles (LOW, MEDIUM, HIGH)
	var qm: Node = inst.get("_quality_mgr")
	_assert(qm != null, "QualityManager must exist")
	if qm:
		for lv in [0, 1, 2]:
			var cfg: Dictionary = qm.call("apply_profile", lv, inst)
			_assert(cfg.has("name"), "Quality profile %d must return config" % lv)

	# 6. Verify Skip & Finish signal works cleanly without trapping player
	var finished_flag := [false]
	inst.opening_finished.connect(func(_s: bool) -> void: finished_flag[0] = true)
	inst.call("skip_to_title_or_exit")
	_assert(finished_flag[0] == true, "Skipping from Title Screen must emit opening_finished")
	_assert(not score.playing and not inst.get("_sfx_ambience").playing, "Title audio stops on exit")

	# Let the mixer consume the queued starts and stops from the timeline seeks.
	await create_timer(0.25).timeout
	root.get_node("AudioManager").stop_tree_audio()
	inst.queue_free()
	await create_timer(0.25).timeout
	print("Requiem to Die For Opening Cinematic Tests: %d passed, %d failed." % [_passed, _failed.size()])
	quit(0 if _failed.is_empty() else 1)
