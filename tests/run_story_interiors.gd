extends SceneTree
## Run in a fresh XDG_DATA_HOME. --capture writes review images under /tmp.
var game
var p
var rooms
var failed := 0
var checks := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, info: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",info)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func warp(x: float,z: float) -> void:
	p.global_position = Vector3(x,0.12,z)
	p.velocity = Vector3.ZERO
	await frames(5)

func press() -> void:
	for down in [true,false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await frames(2)

func walk(x: float,z: float) -> void:
	var goal := Vector3(x,0.1,z)
	p.face_destination(goal)
	Input.action_press("move_forward")
	for i in 180:
		if i%6==0:
			p.face_destination(goal)
		if p.global_position.distance_to(goal)<0.31:
			break
		await physics_frame
	Input.action_release("move_forward")
	await frames(8)
	check(p.global_position.distance_to(goal)<0.55,"walking to %s ended at %s"%[goal,p.global_position])

func capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await frames(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/story-"+label+".png")

func sweep() -> void:
	for i in 8:
		p.restore_view([i*PI/4,-0.18,false])
		await frames(3)
		var ray := PhysicsRayQueryParameters3D.create(p.camera_pivot.global_position,p.player_camera.global_position,17)
		check(p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"camera through wall at "+str(p.global_position))

func check_wrists(pose: SkeletonModifier3D) -> void:
	var skeleton := pose.get_skeleton()
	for side in [".L",".R"]:
		var elbow := skeleton.get_bone_global_pose(skeleton.find_bone("LowerArm"+side))
		var palm := skeleton.get_bone_global_pose(skeleton.find_bone("Wrist"+side))
		if pose == game.actors[game.C].field_pose:
			var tip := skeleton.get_bone_global_pose(skeleton.find_bone("Middle4"+side))
			var ratio := palm.origin.distance_to(tip.origin)/palm.origin.distance_to(elbow.origin)
			check(ratio > 0.53 and ratio < 0.82,"customer finger reach/forearm %s %.3f"%[side,ratio])
		var bend := (palm.origin-elbow.origin).angle_to(palm.basis.y)
		check(bend <= 0.701,"landing wrist %s bent %.2f degrees"%[side,rad_to_deg(bend)])

func _run() -> void:
	if root.get_node("SaveManager").has_save("chapter_one_preview"):
		printerr("Use a disposable save directory")
		quit(1)
		return
	change_scene_to_file("res://scenes/main/chapter_play.tscn")
	await scene_changed
	game = current_scene
	var director := root.get_node("CinematicDirector")
	await frames(4)
	director.skip_sequence()
	await frames(4)
	p = game.player
	rooms = game.interiors
	check(not root.get_node("GameState").get_flag("wilhelm_glasses_equipped"),"fresh wardrobe")
	check(not game.actors[game.W]._facial_ctrl._skin.get_shader_parameter("glasses"),"bare face on arrival")
	game._enter("nightmare")
	var sleeper = game.actors[game.W]
	# The seated switch and transfer precede the sleeping pose at 3.55 s.
	check(director.is_playing and not sleeper.field_pose.sleeping,"sits before lying down")
	director._process(3.6)
	Input.action_press("move_forward")
	await frames(20)
	Input.action_release("move_forward")
	check(director.is_playing and sleeper.field_pose.sleeping,"sleep requires cinematic control")
	check(sleeper.global_position.distance_to(Vector3(39.4,0.69,-0.72))<0.01,"held movement cannot shift sleeping Wilhelm")
	director.skip_sequence()
	await frames(4)
	check(not sleeper.field_pose.sleeping and is_instance_valid(sleeper.field_pose.cover) and not sleeper.field_pose.cover.visible,"nightmare skip clears blanket")
	game._enter("beach")
	var mateo = game._mission_scene.mateo_companion
	await frames(8)
	var barrier = game._mission_scene._add_static_box(game,Vector3(-9,1,76.5),Vector3(6,2,0.25),StandardMaterial3D.new())
	await warp(-8,75.7)
	await warp(-8,80)
	await frames(95)
	check(mateo.global_position.z<76.2 and mateo.global_position.z>74,"companion stops before solid barrier %s"%mateo.global_position)
	barrier.queue_free()
	await frames(100)
	check(mateo.global_position.z>79,"companion resumes when route clears")
	game._enter("drive")
	await frames(4)
	check(not p.is_visible_in_tree() and not mateo.is_visible_in_tree(),"no pedestrians beside moving car")
	director.skip_sequence()
	await frames(4)
	check(p.is_visible_in_tree() and mateo.is_visible_in_tree(),"actors visible after drive skip")
	director.skip_sequence()
	await frames(4)
	game._enter("enter")
	await warp(35,5)
	check(p._nearest_interactable==null,"mission takes priority")
	p.restore_view([0.15,-0.18,true])
	var doorstep: Vector3 = p.global_position
	var view: Array = p.view_state()
	await press()
	await frames(32)
	check(game.stage=="bag" and game.sets.door.is_open,"one press advances one stage")
	check(p.global_position.distance_to(doorstep)<0.05,"opening the door preserves doorstep position")
	check(p.view_state()==view,"opening the door preserves camera orientation and mode")
	await walk(35,3.55)
	await press()
	check(game.stage=="rooms","duffel can be placed after walking through the door")
	game._enter("oil")
	for direction in [-1,1]:
		await warp(34.8,0.02)
		await press()
		await frames(28)
		check(p._active_anchor==game._mission_scene.get_node("LivingRoomSofaAnchor"),"living sofa selected")
		check((-p.rig.global_basis.z).dot(Vector3.FORWARD)>0.9,"sofa faces coffee table")
		await press()
		check(p._active_anchor==null,"living sofa releases")
		await walk(34.8+direction*1.7,0.02)
	await warp(35,6)
	await walk(35,3.55)
	await walk(39.7,3.55)
	await walk(39.7,1.28)
	await walk(43,1.28)
	await sweep()
	await capture("bath")
	await walk(39.6,1.28)
	await walk(39.6,3.55)
	await walk(35,3.55)
	await walk(35,6)
	await warp(70,6)
	await walk(70,2.8)
	await walk(70,-1.8)
	await sweep()
	await capture("clinic")
	await walk(70,6)
	await warp(12,111)
	await walk(12,116.5)
	await walk(15.2,116.6)
	await walk(15.2,114.5)
	await walk(15.2,116.6)
	await walk(13,116.6)
	await walk(12.72,119)
	await sweep()
	await capture("guest")
	await walk(13,116.65)
	await walk(12,116.5)
	await walk(12,111)
	var door = rooms.doors.MateoDoor
	await warp(12,112.5)
	door.interact(p)
	await frames(40)
	check(absf(door._pivot.rotation.y)>0.1,"door stops for player")
	door.interact(p)
	await frames(40)
	check(absf(door._pivot.rotation.y)>1.5,"blocked door can reopen")
	await warp(41.85,-3.1)
	check(p._nearest_interactable==null or p._nearest_interactable.name!="glasses","wardrobe through side wall")
	for repeat in 2:
		for point in [["glasses",38.1,-2.72],["wash_home",43.35,0.8],["water",31.6,-1.8],["bath",42.75,2.45],["wash_guest",15.3,113.95],["read",67.85,3.15],["book",36.4,2.2],["cook_home",29.8,-1.8],["eat_home",30.2,0.1],["cook_guest",9,114.2],["eat_guest",10,116.95]]:
			await warp(point[1],point[2])
			var item = p._nearest_interactable
			check(item!=null and item.name==point[0],"%s selected %s"%[point[0],item])
			if item!=null and item.name==point[0]:
				await press()
				check(game.stage=="oil" and rooms.message_time>0,"activity "+point[0])
		for point in [[73,2.1],[14,120.7],[39.35,0.05],[9.7,119.65]]:
			await warp(point[0],point[1])
			await press()
			check(p._active_anchor!=null,"sit or sleep "+str(point))
			if p._active_anchor:
				await capture("anchor-"+str(point[0]))
				if point[0]==73 and repeat==0:
					var blocker = game._mission_scene._add_static_box(game,Vector3(73,0.8,3),Vector3(4,1.5,4),StandardMaterial3D.new())
					await frames(3)
					await press()
					check(p._active_anchor!=null,"blocked stand retains seat")
					blocker.queue_free()
					await frames(3)
					game._save_stage()
					var seated = root.get_node("SaveManager").load_game(game.save_slot)
					check(game._vector(seated.position).distance_to(p._before_anchor)<0.01,"safe standing save")
				await press()
				check(p._active_anchor==null,"stand "+str(point))
	for key in rooms.shutters:
		var shutter = rooms.shutters[key]
		await warp(shutter.position.x+0.55,shutter.position.z+(-0.75 if shutter.position.z>100 else 0.75))
		var item = game._mission_scene.get_node(key)
		for opened in [true,false]:
			check(p._nearest_interactable==item,"reachable "+key)
			await press()
			check(rooms.state.get(key,null)==opened,"louvers "+key)
	var saved = root.get_node("SaveManager").load_game(game.save_slot)
	check(JSON.stringify(saved.interiors)==JSON.stringify(rooms.state),"checkpoint contains room state")
	game._enter("spare")
	rooms.doors.GuestDoor.restore(false)
	await warp(13,117)
	check(not game._near(2.1),"no rest through closed guest door")
	await press()
	check(game.stage=="spare" and rooms.doors.GuestDoor.is_open,"guest door before rest")
	await frames(52)
	game._enter("clinic")
	await frames(5)
	await capture("arrive")
	await warp(68.1,2.8)
	await press()
	check(not game.booking,"cannot skip morning at reception")
	await warp(39.35,0.05)
	await press()
	await warp(40.4,1.35)
	check(game.morning_step==0 and game.morning_remaining==0,"walking away cancels unfinished action")
	for i in game.MORNING.size():
		var spot: Vector3 = game.MORNING[i][0]
		await warp(spot.x,spot.z)
		await press()
		await frames(ceili(game.MORNING[i][3]*60)+8)
		check(game.morning_step==i+1,"morning step "+str(i))
		if i == 2:
			game.saved_chapter = root.get_node("SaveManager").load_game(game.save_slot)
			rooms.state = game.saved_chapter.interiors.duplicate()
			game._enter("clinic",true)
			check(game.morning_step==3 and game.target==game.MORNING[3][0],"resume at shower")
	check(rooms.state.get("clean_shirt",false),"fresh shirt applied")
	check(game.sets.door.locked and game.sets.door.is_shut(),"locked from outside")
	var morning_save = root.get_node("SaveManager").load_game(game.save_slot)
	check(morning_save.interiors.get("home_locked",false) and morning_save.interiors.get("morning_step",0)==6,"morning saved")
	await press()
	await frames(40)
	check(not game.sets.door.locked and game.sets.door.is_open,"owner can return")
	game.saved_chapter = root.get_node("SaveManager").load_game(game.save_slot)
	rooms.state.erase("morning_step")
	game._enter("clinic",true)
	check(game.morning_step==6,"legacy clinic save bypasses new tasks")
	rooms.doors.ClinicDoor.restore(false)
	await warp(70,5)
	await press()
	check(rooms.doors.ClinicDoor.is_open,"mission releases entrance key")
	await frames(45)
	var carmen = game._mission_scene.get_node("char_receptionist")
	var desk = preload("res://scripts/world/story_rooms.gd").DESK
	var at = carmen.global_position
	check(not desk.grow(0.34).has_point(Vector2(at.x,at.z)) and absf(at.y-0.1)<0.001,"Carmen clears desk and stands on floor")
	await warp(68.1,2.8)
	check(game.target==game.CHECK_IN,"indoor objective at reception")
	await press()
	check(game.booking,"booking menu")
	game._book(2)
	var clock = root.get_node("TimeWeatherManager")
	clock.advance_time(16)
	game._update_clinic_goal()
	check(game.visit.hours>0,"midnight before appointment")
	clock.advance_time(8.1)
	game._update_clinic_goal()
	await press()
	game._update_clinic_goal(55)
	check(game.visit.seconds>0 and game.stage=="clinic","still waiting")
	game._update_clinic_goal(5)
	check(game.target==game.OFFICE,"called to office")
	await warp(70,0.45)
	await press()
	check(game.stage=="therapy","check in from inside clinic")
	await frames(8)
	await capture("therapy")
	for actor in [game.W,game.E]:
		check(game.actors[actor]._seat.active,"seated in consultation "+actor)
	director.skip_sequence()
	await frames(5)
	game._choose(2)
	await frames(5)
	check(game.stage=="exit" and rooms.routine_step>=0,"clinic routine resumes")
	await warp(68.1,2.8)
	await press()
	var payer = root.get_node("GameState")
	check(payer.wallet_cents()==1275 and payer.get_flag("medicine_collected"),"optional medicine and consultation")
	check(game.actors[game.E].global_position.distance_to(Vector3(71.4,0.1,-0.6))>0.8,"doctor clears chair")
	game.actors[game.W].field_pose.jump = 0.85
	game._enter("overnight")
	var pose = game.actors[game.W].field_pose
	check(pose.sleeping and pose.jump == 0 and pose.cover.visible,"bed clears jump and shows cover")
	await frames(8)
	await capture("night")
	director.skip_sequence()
	await frames(4)
	check(not pose.sleeping and not pose.cover.visible,"skip clears cover")
	if director.is_playing:
		director.skip_sequence()
		await frames(4)
	game._enter("incident")
	var customer = game.actors[game.C].field_pose
	await frames(76)
	check(customer.collapse > 0 and customer.collapse < 1 and pose.collapse == 0,"customer reacts first")
	check(game.actors[game.C].rotation.z == 0,"fall is articulated")
	await frames(19)
	customer.modification_processed.connect(check_wrists.bind(customer),CONNECT_ONE_SHOT)
	await frames(3)
	director.skip_sequence()
	await frames(3)
	for actor_pose in [customer,pose]:
		actor_pose.modification_processed.connect(check_wrists.bind(actor_pose),CONNECT_ONE_SHOT)
	await frames(3)
	check(game.stage=="returning" and customer.collapse==0 and not game.actors[game.C].visible and pose.collapse==1 and pose.faint,"courier escaped and Will unconscious after skip")
	director.skip_sequence()
	await frames(3)
	check(pose.collapse==0 and customer.collapse==0,"fall reset before hospital")
	check(pose.sleeping and not game.actors[game.W]._seat.active,"Will lies on mattress")
	check(game.actors[game.N].visible and not game.sets.customer_car.visible,"nurse at bedside and no visitor car")
	director.skip_sequence()
	await frames(3)
	if director.is_playing:
		director.skip_sequence()
		await frames(3)
	if game.stage!="complete":
		game._enter("complete")
	check(p.visible and p.player_camera.current,"direct free exploration")
	check(game.hud._title_card_timer <= 3.5,"completion notification expires")
	check(p.global_position.distance_to(Vector3(46,0.15,155.5))<1.0,"hospital exit")
	check(root.get_node("GameState").is_isla_libre_unlocked(),"transit remains unlocked")
	var start := Time.get_ticks_usec()
	await frames(60)
	print("60 physics frames in ms ",(Time.get_ticks_usec()-start)/1000.0)
	print("Story interiors ",checks," checks, ",failed," failures")
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	for i in 15:
		OS.delay_msec(10)
		await process_frame
	current_scene.queue_free()
	await frames(4)
	quit(int(failed>0))
