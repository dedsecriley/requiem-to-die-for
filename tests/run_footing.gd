extends SceneTree
## Run with a disposable XDG_DATA_HOME and --fixed-fps 60.
var game
var player
var pose
var failures := 0
var samples := 0

func _init():
	call_deferred("run")

func frames(n):
	for i in n:
		await physics_frame

func box(pos,sz):
	return game._mission_scene._add_static_box(game,pos,sz,StandardMaterial3D.new())

func check(ok, label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func inspect(slope: bool):
	samples += 1
	var skeleton: Skeleton3D = pose.get_skeleton()
	var elevations := []
	for side in [".L",".R"]:
		var id := skeleton.find_bone("Foot"+side)
		var shoe := skeleton.get_bone_global_pose(id)
		elevations.append(skeleton.to_global(shoe.origin).y)
		if slope:
			var rest := skeleton.get_bone_global_rest(id)
			var up := skeleton.global_basis*(shoe.basis*rest.basis.inverse()*Vector3.UP)
			check(up.normalized().dot(Vector3.UP.rotated(Vector3.BACK,0.24))>0.995,"sole aligns to slope")
	var difference := absf(elevations[0]-elevations[1])
	print("Ankle height difference ",difference)
	check(difference>0.035 if slope else absf(difference-0.16)<0.012,"independent ankle heights")

func sample(slope: bool):
	await frames(35)
	pose.modification_processed.connect(inspect.bind(slope),CONNECT_ONE_SHOT)
	await frames(4)
	if "--capture" in OS.get_cmdline_user_args():
		var camera = game.cinematic_camera
		camera.global_position = player.global_position+Vector3(0.2,0.45,-1.65)
		camera.look_at(player.global_position+Vector3.UP*0.23)
		camera.current = true
		await frames(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/footing-%s.png"%slope)

func run():
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game = current_scene
	await frames(5)
	root.get_node("CinematicDirector").skip_sequence()
	game._enter("oil")
	player = game.player
	pose = player.rig.field_pose
	box(Vector3(80,2,60),Vector3(12,1,20))
	box(Vector3(80,2.58,57),Vector3(6,0.16,4))
	box(Vector3(80,3,54),Vector3(6,1,2))
	player.global_position = Vector3(80,2.6,61)
	player.face_destination(Vector3(80,2.5,50))
	await frames(20)
	Input.action_press("move_forward")
	await frames(150)
	Input.action_release("move_forward")
	await frames(10)
	check(absf(player.global_position.y-2.66)<0.02,"climb curb")
	check(absf(player.global_position.z-55.35)<0.05,"stop at wall")
	player.global_position = Vector3(80,2.8,64)
	player.rig.rotation = Vector3.ZERO
	box(Vector3(81,2.58,64),Vector3(2,0.16,2))
	await sample(false)
	box(Vector3(80,3,67),Vector3(4,0.2,2)).rotation.z = 0.24
	player.global_position = Vector3(80,3.2,67)
	await sample(true)
	var space = player.get_world_3d().direct_space_state
	for group in ["cafe_table", "cafe_bench"]:
		var props := get_nodes_in_group(group)
		check(props.size() == (2 if group == "cafe_table" else 1), group + " count")
		for prop_node: Node3D in props:
			var center := prop_node.global_position + Vector3.UP * 0.44
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP,center,1))
			check(not hit.is_empty() and prop_node.is_ancestor_of(hit.collider), group + " collision " + str(center))
	var prop := PhysicsRayQueryParameters3D.create(Vector3(14.8,2,32),Vector3(14.8,0,32),player.collision_mask)
	var result: Dictionary = space.intersect_ray(prop)
	check(not result.is_empty() and result.collider is RigidBody3D,"movable crate included in player mask")
	check(samples==2,"both poses evaluated")
	root.get_node("AudioManager").stop_tree_audio()
	game.queue_free()
	for i in 20:
		OS.delay_msec(10)
		await process_frame
	print("Footing failures ",failures)
	quit(1 if failures else 0)
