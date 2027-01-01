extends SceneTree
## Run at --fixed-fps 60. Record world-space samples after skeleton modifiers.
const MODEL := "res://assets/kits/cast/wilhelm.glb"
var player
var car
var frames := []
var stage := ""
var last_tick := -1
var failures := 0
var output := OS.get_environment("REQUIEM_MOTION_OUT")

func _init(): call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func xyz(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func palm(sk: Skeleton3D, side: String) -> Array:
	var center := Vector3.ZERO
	for digit in ["Index4", "Middle4", "Ring4", "Pinky4"]:
		center += sk.get_bone_global_pose(sk.find_bone(digit + side)).origin * .25
	return xyz(sk.to_global(center))

func sample():
	if stage.is_empty() or last_tick == Engine.get_physics_frames():
		return
	last_tick = Engine.get_physics_frames()
	var sk: Skeleton3D = player.rig._skeleton
	var pose = player.rig.field_pose
	var contacts := {}
	var bones := {}
	for name in ["Wrist.L","Wrist.R","Foot.L","Foot.R","Hips"]:
		var p := sk.to_global(sk.get_bone_global_pose(sk.find_bone(name)).origin)
		bones[name] = xyz(p)
		check(p.is_finite(), "finite bone " + name)
	if pose.gesture == "door" and is_instance_valid(pose.door_handle) and pose.amount >= .75:
		contacts[stage + "_handle"] = {"position":palm(sk, pose.door_hand),"target":xyz(pose.door_handle.global_position)}
	if stage == "seated":
		for side in [".L",".R"]:
			var grip: Vector3 = car._steering_wheel.to_global(Vector3(-.155 if side==".L" else .155,.064,0))
			contacts["wheel"+side] = {"position":palm(sk,side), "target":xyz(grip)}
		contacts["seat_root"] = {"position":xyz(player.rig.global_position),"target":xyz(car.to_global(car.DRIVER_SEAT))}
	if stage == "restored":
		for side in [".L",".R"]:
			var foot: Array = bones["Foot"+side]
			contacts["ankle"+side] = {"position":foot, "target":[foot[0],0,foot[2]]}
	frames.append({"time_s":frames.size()/60.0, "stage":stage, "bones":bones, "contacts":contacts})

func run():
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30,1,30)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	world.add_child(floor_body)
	player = load("res://scripts/character/player_controller.gd").new()
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.height = 1.75
	shape.shape.radius = .35
	shape.position.y = .875
	player.add_child(shape)
	player.position = Vector3(-2.1,.01,.4)
	world.add_child(player)
	player.set_process_unhandled_input(false)
	var rig = load("res://scripts/character/character_rig.gd").new()
	rig.model_path = MODEL
	player.attach_rig(rig)
	var game := root.get_node("GameState")
	game.set_mode(game.PlayerMode.ON_FOOT)
	var fleet = load("res://scripts/world/training_fleet.gd")
	rig._skeleton.skeleton_updated.connect(sample)
	var passenger_side := "--passenger" in OS.get_cmdline_user_args()
	for id in ["Cop","NormalCar1","NormalCar2","SUV","SportsCar","SportsCar2","Taxi"]:
		car = fleet.car(world, player, id, Vector3(0,.55,0))
		player.position = Vector3(2.1 if passenger_side else -2.1,.01,.4)
		var blocker := StaticBody3D.new()
		if passenger_side:
			var block := CollisionShape3D.new()
			block.shape = BoxShape3D.new()
			block.shape.size = Vector3(.3, 2, 4)
			blocker.add_child(block)
			blocker.position = Vector3(-1.4,1,0)
			world.add_child(blocker)
		else:
			blocker.free()
		player.velocity = Vector3.ZERO
		for i in 90: await physics_frame
		frames.clear()
		stage = "enter"
		car.board(player)
		for i in 300:
			await physics_frame
			if not car.transitioning and not player.boarding: break
		check(car.is_occupied and player.active_vehicle == car, id + " entered")
		stage = "seated"
		for i in 30: await physics_frame
		stage = "exit"
		car.disembark()
		for i in 300:
			await physics_frame
			if not car.transitioning and not player.boarding: break
		stage = "restored"
		for i in 25: await physics_frame
		stage = ""
		check(not car.is_occupied and player.is_on_floor() and player.collision_layer == 2 and rig.get_parent() == player, id + " restored")
		for marker in ["enter_handle","exit_handle","wheel.L","wheel.R","seat_root","ankle.L","ankle.R"]:
			check(frames.any(func(f): return f.contacts.has(marker)), id + " " + marker)
		print(id, " frames ",frames.size())
		if not output.is_empty():
			var file := FileAccess.open(output.path_join(id + ".json"), FileAccess.WRITE)
			file.store_string(JSON.stringify({"revision":OS.get_environment("REQUIEM_REVISION"),
				"source_sha256":FileAccess.get_sha256(MODEL),"exit_side":"right" if passenger_side else "left","camera":"skeleton","clip":id,"frames":frames}))
			file.close()
		if passenger_side:
			check(player.position.x > 0, "blocked left door exits right")
			blocker.queue_free()
		car.queue_free()
		await process_frame
	root.get_node("AudioManager").stop_tree_audio()
	world.queue_free()
	for i in 20:
		OS.delay_msec(10)
		await process_frame
	print("Vehicle contact failures ", failures)
	quit(1 if failures else 0)
