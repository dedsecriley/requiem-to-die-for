extends SceneTree
## Fixed-step, flat-ground contact trace. Use --fixed-fps 60.
const MODEL := "res://assets/kits/cast/wilhelm.glb"
var frames := []
var last_tick := -1
var player
var failures := 0
var captures := OS.get_environment("REQUIEM_MOTION_OUT")

func _init():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func sample():
	if last_tick == Engine.get_physics_frames():
		return
	last_tick = Engine.get_physics_frames()
	var pose = player.rig.field_pose
	var skeleton: Skeleton3D = pose.get_skeleton()
	var contacts := {}
	for side in [".L", ".R"]:
		if not player.is_on_floor() or not pose.contacts.get(side, {}).has("plant"):
			continue
		var foot := skeleton.find_bone("Foot" + side)
		var point := skeleton.to_global(skeleton.get_bone_global_pose(foot).origin)
		contacts["ankle" + side] = {"position":[point.x, point.y, point.z]}
	frames.append({"time_s":frames.size()/60.0, "contacts":contacts,
		"height_m":player.position.y, "state":player.locomotion_state})

func run():
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(40, 1, 40)
	floor_shape.shape = slab
	floor_shape.position.y = -0.5
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	player = load("res://scripts/character/player_controller.gd").new()
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	collider.shape = capsule
	collider.position.y = 0.875
	player.add_child(collider)
	root.add_child(player)
	var rig = load("res://scripts/character/character_rig.gd").new()
	rig.model_path = MODEL
	player.attach_rig(rig)
	var game := root.get_node("GameState")
	game.set_mode(game.PlayerMode.ON_FOOT)
	player.set_process_unhandled_input(false)
	player.face_destination(Vector3.FORWARD)
	for i in 15: await physics_frame
	if not captures.is_empty():
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, -35, 0)
		root.add_child(sun)
		var floor_mesh := MeshInstance3D.new()
		floor_mesh.mesh = PlaneMesh.new()
		floor_mesh.scale = Vector3(20,1,20)
		root.add_child(floor_mesh)
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.current = true
		camera.fov = 42
	var front = load("res://scripts/world/interaction_anchor.gd").new()
	var behind = load("res://scripts/world/interaction_anchor.gd").new()
	root.add_child(front)
	root.add_child(behind)
	front.position.z = -1.1
	behind.position.z = 1.0
	player.register_interactable(behind)
	player.register_interactable(front)
	player.refresh_interaction_prompt()
	check(player._nearest_interactable == front, "camera favors forward seat")
	behind.position.z = -1.06
	player.refresh_interaction_prompt()
	check(player._nearest_interactable == front, "small distance changes retain seat")
	behind.set_meta("objective_station", true)
	player.refresh_interaction_prompt()
	check(player._nearest_interactable == behind, "objective wins")
	behind.remove_meta("objective_station")
	behind.position.z = 4.0
	front.set_meta("indoor", true)
	var reach := Marker3D.new()
	reach.name = "ReachPoint"
	front.add_child(reach)
	reach.position.y = 1.25
	var obstruction := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(2.0, 1.0, 0.05)
	col.shape = wall
	obstruction.add_child(col)
	obstruction.position = Vector3(0, 1.25, -0.6)
	root.add_child(obstruction)
	await physics_frame
	player.refresh_interaction_prompt()
	check(player._nearest_interactable == null, "wall occludes reach point")
	obstruction.position = Vector3(0, 2.3, 0)
	await physics_frame
	player.refresh_interaction_prompt()
	check(player._nearest_interactable == front, "reach point clear")
	var health := root.get_node("HealthSystem")
	var stamina: float = health.stamina
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	check(player.is_on_floor() and health.stamina == stamina, "low ceiling blocks launch without stamina cost")
	obstruction.queue_free()
	player._interactables.clear()
	front.queue_free()
	behind.queue_free()
	player.is_walk_toggled = true
	Input.action_press("move_forward")
	var apex := 0.0
	var airborne_ticks := 0
	rig.field_pose.modification_processed.connect(sample)
	for i in 240:
		match i:
			60: player.is_walk_toggled = false
			105: Input.action_press("sprint")
			138: Input.action_press("jump")
			140: Input.action_release("jump")
			178: Input.action_release("sprint")
			201: Input.action_release("move_forward")
		await physics_frame
		if not captures.is_empty():
			var cam := root.get_camera_3d()
			cam.global_position = player.position + Vector3(3.8, 1.2, -1.0)
			cam.look_at(player.position + Vector3.UP * 0.9)
			if i in [45, 86, 132, 145, 165, 187, 197, 232]:
				RenderingServer.frame_post_draw.connect(capture.bind(i), CONNECT_ONE_SHOT)
		apex = maxf(apex, player.position.y)
		if not player.is_on_floor(): airborne_ticks += 1
	rig.field_pose.modification_processed.disconnect(sample)
	check(frames.size() == 240, "one pose per frame")
	check(apex > 0.90 and apex < 1.12, "jump apex")
	check(airborne_ticks >= 50 and airborne_ticks <= 60 and player.is_on_floor(), "jump and landing")
	check(player.velocity.length() < 0.1, "braking")
	check(frames.any(func(frame): return not frame.contacts.is_empty()), "foot markers")
	var output := OS.get_environment("REQUIEM_CONTACT_TRACE")
	if not output.is_empty():
		var file := FileAccess.open(output, FileAccess.WRITE)
		file.store_string(JSON.stringify({"revision":OS.get_environment("REQUIEM_REVISION"),
			"source_sha256":FileAccess.get_sha256(MODEL), "camera":"third_person",
			"clip":"walk-jog-sprint-jump-stop", "frames":frames}))
		file.close()
	print("Motion contact failures ", failures, " apex ", apex, " airborne ticks ", airborne_ticks)
	root.get_node("AudioManager").stop_tree_audio()
	player.queue_free()
	for i in 12:
		OS.delay_msec(10)
		await process_frame
	quit(1 if failures else 0)

func capture(index: int):
	var image := root.get_texture().get_image()
	check(image.save_png(captures.path_join("pose-%03d.png" % index)) == OK, "pose capture")
