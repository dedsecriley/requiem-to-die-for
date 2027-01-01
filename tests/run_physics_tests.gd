extends SceneTree
## Dedicated Physics, Locomotion, Vehicle, Cockpit, Health, Stamina & Sandbox Verification Suite.
## Run via: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/run_physics_tests.gd

var _passed: int = 0
var _failed: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed.append(msg)
		printerr("[PHYSICS FAIL] %s" % msg)


func _run_all() -> void:
	var actor = load("res://scripts/character/player_controller.gd").new()
	_assert(not actor._jump_ready(0.01, true, false, false), "No midair jump")
	_assert(actor._jump_ready(0.08, false, true, false), "Buffered landing")
	_assert(not actor._jump_ready(0.01, false, true, false), "Jump consumed once")
	actor._jump_ready(0.01, true, false, false)
	_assert(not actor._jump_ready(0.15, false, true, false), "Jump expired")
	actor._jump_ready(0.01, true, false, false)
	actor._jump_ready(0.01, false, false, true)
	_assert(not actor._jump_ready(0.01, false, true, false), "Blocked action flushes input")
	actor._jump_ready(0.01, false, true, false)
	_assert(actor._jump_ready(0.06, true, false, false), "Ledge grace")
	_assert(not actor._jump_ready(0.01, true, false, false), "Grace consumed once")
	actor._clear_jump()
	actor._jump_ready(0.01, false, true, false)
	_assert(not actor._jump_ready(0.08, true, false, false), "Ledge grace expires")
	actor.free()
	_test_physics_project_settings()
	_test_surface_registry_and_weather()
	_test_health_regen_stamina_and_canon()
	_test_frame_rate_independence()
	_test_vehicle_body_damage_and_cockpit()
	await _test_vehicle_drives_toward_model_front()
	_test_doors_and_movable_props()
	_test_save_load_health_persistence()
	_test_reconstructed_characters_and_anchors()

	print("Requiem to Die For Physics Tests: %d passed, %d failed." % [_passed, _failed.size()])
	root.get_node("AudioManager").stop_all()
	# Fixed-FPS frames advance faster than the audio mixer. Let it release stopped streams.
	for _step in 20:
		OS.delay_msec(10)
		await process_frame
	quit(0 if _failed.is_empty() else 1)


func _test_physics_project_settings() -> void:
	var g := float(ProjectSettings.get_setting("physics/3d/default_gravity", 0.0))
	_assert(is_equal_approx(g, 9.81), "Gravity must be 9.81 m/s^2")
	var tps := int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0))
	_assert(tps == 60, "Fixed physics tick must be 60 Hz")
	var interp := bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false))
	_assert(interp == true, "Physics interpolation must be enabled")


func _test_surface_registry_and_weather() -> void:
	var sr := root.get_node("SurfaceRegistry")
	var tw := root.get_node("TimeWeatherManager")
	_assert(sr.get_surface_names().size() == 8, "SurfaceRegistry must define all 8 road surfaces")
	tw.set_weather(tw.Weather.CLEAR)
	var dry_grip := float(sr.get_surface("dry_asphalt")["grip"])
	tw.set_weather(tw.Weather.RAIN)
	var wet_grip := float(sr.get_surface("dry_asphalt")["grip"])
	_assert(wet_grip < dry_grip, "Rainy weather must reduce asphalt grip")
	var sand_grip := float(sr.get_surface("sand")["grip"])
	_assert(sand_grip < dry_grip, "Sand grip must be lower than dry asphalt")
	tw.set_weather(tw.Weather.CLEAR)


func _test_health_regen_stamina_and_canon() -> void:
	var hs := root.get_node("HealthSystem")
	hs.rest_and_recover("test_reset")
	_assert(is_equal_approx(hs.health, 100.0), "Reset health must be 100")

	# Canonical rule: nightmares never inflict physical damage
	_assert(hs.apply_damage(25.0, "nightmare", Vector3.ZERO, 10.0) == false, "Nightmares must never cause physical damage")

	# Apply major injury (55 dmg -> 45 HP)
	_assert(hs.apply_damage(55.0, "fall", Vector3.DOWN, 20.0) == true, "Fall damage should apply")
	_assert(is_equal_approx(hs.health, 45.0), "Health after 55 dmg must be 45")

	# Impact cooldown prevents repeated ticks from same sustained collision
	_assert(hs.apply_damage(10.0, "fall", Vector3.DOWN, 20.2) == false, "Sustained collision within cooldown must be blocked")

	# No regeneration during the first 15 seconds
	for _i in range(14):
		hs.step_simulation(1.0)
	_assert(is_equal_approx(hs.health, 45.0), "No passive regen allowed before 15s delay")

	# After 15s delay, passive regen runs at ~0.4 HP/s and caps at 60 HP for major injuries
	for _i in range(60):
		hs.step_simulation(1.0)
	_assert(is_equal_approx(hs.health, 60.0), "Major injury passive regen must cap at 60 HP")

	# New damage interrupts recovery & resets delay timer
	_assert(hs.apply_damage(10.0, "impact", Vector3.FORWARD, 100.0) == true, "New damage after cooldown should apply")
	_assert(hs.time_since_damage == 0.0, "New damage must reset regen delay timer")

	# Canonical home rest restores 100% health & stamina
	hs.rest_and_recover("home_rest")
	_assert(is_equal_approx(hs.health, 100.0), "Canonical rest must restore full health")

	# Stamina consumption & gradual recovery
	hs.consume_stamina(40.0)
	_assert(is_equal_approx(hs.stamina, 60.0), "Stamina drain must reduce stamina to 60")
	hs.recover_stamina(10.0, 2.0)
	_assert(hs.stamina > 70.0, "Stamina must recover gradually when resting/walking")


func _test_frame_rate_independence() -> void:
	# Verify 30 Hz, 60 Hz, and 120 Hz step totals produce identical passive regen
	var hs := root.get_node("HealthSystem")
	var results: Array[float] = []
	for hz in [30, 60, 120]:
		hs.rest_and_recover("test")
		hs.apply_damage(20.0, "fall", Vector3.DOWN, float(hz) * 10.0)
		var dt := 1.0 / float(hz)
		for _s in range(hz * 25): # 25 simulated seconds (15s delay + 10s regen)
			hs.step_simulation(dt)
		results.append(hs.health)
	_assert(absf(results[0] - results[1]) < 0.25 and absf(results[1] - results[2]) < 0.25, "Simulation must remain consistent across 30/60/120 FPS")


func _test_vehicle_body_damage_and_cockpit() -> void:
	var car := VehicleBody3D.new()
	car.set_script(load("res://scripts/vehicle/classic_vehicle.gd"))
	root.add_child(car)
	_assert(is_equal_approx(car.mass, 1380.0), "1974 Sedan mass must be 1380 kg")
	_assert(car.continuous_cd == true, "Vehicle must enable CCD")
	car.apply_vehicle_damage(40.0)
	_assert(is_equal_approx(car.damage_pct, 40.0), "Staged vehicle damage must record 40%")
	car.repair_vehicle()
	_assert(is_equal_approx(car.damage_pct, 0.0), "Workshop repair must restore vehicle damage to 0%")
	car.free()


func _test_vehicle_drives_toward_model_front() -> void:
	# Simulates W then S on flat ground: the sedan must accelerate toward its modelled
	# front (local -Z), report a forward gear, then brake rather than reverse.
	var arena := Node3D.new()
	arena.position = Vector3(0.0, 500.0, 0.0)
	root.add_child(arena)
	var ground := StaticBody3D.new()
	var gc := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(400.0, 1.0, 400.0)
	gc.shape = gb
	gc.position = Vector3(0.0, -0.5, 0.0)
	ground.add_child(gc)
	arena.add_child(ground)
	var car := VehicleBody3D.new()
	car.set_script(load("res://scripts/vehicle/classic_vehicle.gd"))
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.86, 1.12, 4.55)
	col.shape = box
	col.position = Vector3(0.0, 0.88, 0.0)
	car.add_child(col)
	car.position = Vector3(0.0, 0.45, 0.0)
	car.rotation_degrees.y = 180.0
	arena.add_child(car)
	var gs := root.get_node("GameState")
	for i in 30:
		await physics_frame
	gs.set_mode(gs.PlayerMode.IN_VEHICLE)
	car.is_occupied = true
	Input.action_press("move_forward")
	for i in 120:
		await physics_frame
	Input.action_release("move_forward")
	var front := -car.global_transform.basis.z
	var fwd_speed := car.linear_velocity.dot(front)
	_assert(fwd_speed > 3.0, "W must drive the sedan toward its modelled front (got %.2f m/s)" % fwd_speed)
	_assert(car.current_gear == "1" or car.current_gear == "2", "Gear readout must be forward while accelerating (got %s)" % car.current_gear)
	Input.action_press("move_backward")
	for i in 3:
		await physics_frame
	_assert(car.brake > 0.0 and is_zero_approx(car.engine_force), "S while rolling forward must brake, not apply reverse drive")
	Input.action_release("move_backward")
	car.is_occupied = false
	gs.set_mode(gs.PlayerMode.ON_FOOT)
	arena.free()


func _test_doors_and_movable_props() -> void:
	var door := Node3D.new()
	door.set_script(load("res://scripts/world/hinged_door.gd"))
	root.add_child(door)
	_assert(door.is_open == false, "Hinged door starts closed")
	door.interact(null)
	_assert(door.is_open == true, "Hinged door opens on interact")
	door.free()

	var prop := RigidBody3D.new()
	prop.set_script(load("res://scripts/world/movable_prop.gd"))
	root.add_child(prop)
	_assert(prop.can_sleep == true, "Dynamic props must support sleeping for performance")
	_assert(prop.mass > 1.0, "Dynamic props must have realistic mass")
	prop.free()


func _test_save_load_health_persistence() -> void:
	var hs := root.get_node("HealthSystem")
	var sm := root.get_node("SaveManager")
	hs.rest_and_recover("test")
	hs.apply_damage(30.0, "impact", Vector3.ZERO, 500.0)
	_assert(sm.save_game("physics_test_slot", {}), "Save game with health state must succeed")
	hs.rest_and_recover("test")
	sm.load_game("physics_test_slot")
	_assert(is_equal_approx(hs.health, 70.0), "Load game must restore exact health state (70 HP)")


func _test_reconstructed_characters_and_anchors() -> void:
	# 1. Verify Wilhelm's reconstructed multi-mesh PBR rig has full biomechanical animation library
	var rig_script: Script = load("res://scripts/character/character_rig.gd")
	var rig := Node3D.new()
	rig.set_script(rig_script)
	root.add_child(rig)
	rig.call("load_model", "res://assets/characters/char_wilhelm.glb")
	var anims: PackedStringArray = rig.call("get_animation_names")
	for req in ["Idle", "Walk", "Jog", "Sprint", "WalkBackward", "StrafeLeft", "StrafeRight", "JumpTakeoff", "JumpAir", "Land", "Sit", "SitEnter", "SitExit", "Sleep", "Drive", "Converse", "Awaken", "OpenPalmExplain", "ReachHelp", "NodListen"]:
		_assert(anims.has(req), "Wilhelm rig must include biomechanical animation: %s" % req)
	_assert(int(rig.call("get_bone_count")) >= 27, "Wilhelm anatomical skeleton must have >= 27 bones (got %d)" % int(rig.call("get_bone_count")))
	var bs_names: PackedStringArray = rig.call("get_blend_shape_names")
	for bs in ["Blink_L", "Blink_R", "BrowUp", "BrowFurrow", "CheekRaise", "Viseme_AA", "Viseme_EE", "Viseme_OO", "Viseme_FV", "Viseme_Closed", "JawOpen"]:
		_assert(bs_names.has(bs), "Wilhelm must include FACS/Viseme blend shape: %s" % bs)
	rig.call("begin_speech", "Just the room. I'm home.", 2.0)
	rig.queue_free()

	# 1B. Verify DestructibleWall sleeps prior to trigger and collapses into 12 bounded RigidBody3D chunks
	var wall_script: Script = load("res://scripts/world/destructible_wall.gd")
	var wall := Node3D.new()
	wall.set_script(wall_script)
	root.add_child(wall)
	_assert(int(wall.call("get_chunk_count")) == 12, "DestructibleWall must pre-fracture into 12 bounded chunks")
	_assert(wall.get("is_collapsed") == false, "DestructibleWall must sleep before trigger")
	wall.call("trigger_collapse")
	_assert(wall.get("is_collapsed") == true, "DestructibleWall must collapse when triggered")
	wall.call("reset_wall")
	_assert(wall.get("is_collapsed") == false, "DestructibleWall must reset cleanly")
	wall.queue_free()

	_assert(ResourceLoader.exists("res://assets/memory/wartime_apc_1970s.glb"), "wartime_apc_1970s.glb must exist")
	_assert(ResourceLoader.exists("res://assets/characters/char_wilhelm_memory.glb"), "char_wilhelm_memory.glb must exist")

	# 2. Verify InteractionAnchor prevents double-occupancy and aligns cleanly
	var anc_script: Script = load("res://scripts/world/interaction_anchor.gd")
	var anc := Node3D.new()
	anc.set_script(anc_script)
	anc.position = Vector3(10.0, 0.0, 10.0)
	root.add_child(anc)
	_assert(anc.call("can_interact") == true, "Empty InteractionAnchor must be interactable")
	var dummy := Node3D.new()
	root.add_child(dummy)
	anc.set("occupant", dummy)
	_assert(anc.call("can_interact") == false, "Occupied InteractionAnchor must block second character")
	anc.call("release", dummy)
	_assert(anc.call("can_interact") == true, "Released InteractionAnchor must become available again")
	dummy.queue_free()
	anc.queue_free()

	# 3. Verify all 7 reconstructed 1976 Puerto Solis architecture & street prop GLBs exist
	for glb in [
		"res://assets/architecture/bldg_cafe_solis.glb",
		"res://assets/architecture/bldg_clinic_ruiz.glb",
		"res://assets/architecture/bldg_market_rosa.glb",
		"res://assets/architecture/bldg_warsaw_garage.glb",
		"res://assets/architecture/prop_palm_realistic.glb",
		"res://assets/architecture/prop_streetlamp_1976.glb",
		"res://assets/architecture/prop_bench_1976.glb",
	]:
		_assert(ResourceLoader.exists(glb), "Reconstructed 1976 architecture asset must exist: %s" % glb)
