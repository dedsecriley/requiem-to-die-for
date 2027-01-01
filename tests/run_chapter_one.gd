extends SceneTree
## Use a disposable XDG_DATA_HOME. --capture requires a graphical renderer.
var args := OS.get_cmdline_user_args()
var director: Node
var game: Node
var stage := ""
var shot := ""
var frames := 0
var elapsed := 0
var worst := 0
var stage_frames := 0
var lines := {}
var exit_position := Vector3.INF
var exit_view := []
var cut_mark := Vector3.INF
var walk_view := []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	director = root.get_node("CinematicDirector")
	change_scene_to_file("res://scenes/main/chapter_one.tscn")
	await scene_changed
	if "--resume" not in args:
		if "--opening" in args:
			while current_scene.current_sequence != 6:
				await process_frame
		else:
			current_scene.skip_to_title_or_exit()
		await create_timer(2.5).timeout
		var confirm := InputEventJoypadButton.new()
		confirm.button_index = JOY_BUTTON_A
		confirm.pressed = true
		Input.parse_input_event(confirm)
	await scene_changed
	game = current_scene
	await process_frame
	var last := Time.get_ticks_usec()
	while not game.chapter_finished and frames < 36000:
		await process_frame
		var now := Time.get_ticks_usec()
		elapsed += now - last
		worst = maxi(worst,now-last)
		last = now
		frames += 1
		stage_frames += 1
		var current: String = game.stage if not game.stage.is_empty() else "airport"
		if current != stage:
			var previous := stage
			stage = current
			stage_frames = 0
			Input.action_release("move_forward")
			print("Stage ", stage)
			if stage in ["reunion","garage","day"]:
				cut_mark = game.actors[game.W].global_position
			if stage in ["beach","clean","work"] and cut_mark.is_finite():
				var gap: float = game.player.global_position.distance_to(cut_mark)
				print("Cut handoff ",stage," gap ",gap)
				if gap > 0.20:
					push_error("Player moved away from the last standing mark at " + stage)
					quit(1)
					return
				cut_mark = Vector3.INF
			if "--continuity" in args:
				if stage in ["street","exit","clean"]:
					walk_view = [0.65,-0.24,true]
					game.player.restore_view(walk_view)
				elif stage in ["enter","bag","rooms","hall","photo","radio","bedroom","rest","shop","inspect","repair","oil","parts","test"]:
					if not walk_view.is_empty() and (game.player.view_state() != walk_view or not game.player.fp_camera.current):
						push_error("Lost first-person view at " + stage)
						quit(1)
						return
			if stage == "payment" and previous == "return":
				if (not exit_position.is_finite() or game.sedan.transitioning or game.sedan.is_occupied
						or game.player.global_position.distance_to(exit_position) > 0.4
						or game.player.view_state() != exit_view):
					push_error("Garage handoff moved the player, changed view or interrupted exit")
					quit(1)
					return
				print("Garage exit preserved ", exit_position)
			if stage == "payment" and previous.is_empty() and "--resume" in args:
				if game.player.global_position.distance_to(game._vector(game.saved_chapter.position)) > 0.4 or game.sedan.is_occupied:
					push_error("Payment checkpoint did not restore on foot at the exit")
					quit(1)
					return
				print("Payment resumed ", game.player.global_position)
			if stage == "return":
				game.sedan.vehicle_exited.connect(_record_exit, CONNECT_ONE_SHOT)
			if "--replay" in args and stage in ["enter","clinic","beach","spare","work"]:
				var position: Vector3 = game.player.global_position
				var checkpoint: String = root.get_node("MissionManager").current_checkpoint
				game._replay_cut()
				director.skip_sequence()
				if game.stage != stage or game.player.global_position != position or root.get_node("MissionManager").current_checkpoint != checkpoint:
					push_error("Replay altered checkpoint at " + stage)
					quit(1)
					return
				print("Replayed ", game.last_cut)
			if "--stop=" + stage in args:
				quit()
				return
		if stage_frames > 1600 and not director.is_playing:
			push_error("Blocked at %s, position %s target %s" % [stage,game.player.global_position,game.target])
			quit(1)
			return
		if "--clearance" in args and stage == "ride" and stage_frames == 0:
			if not _taxi_clearance():
				quit(1)
				return
		if director.is_playing:
			var id: String = director.current_sequence.beats[director.current_beat_index].id
			var beat: Dictionary = director.current_sequence.beats[director.current_beat_index]
			if beat.has("dialogue_id"):
				lines[beat.dialogue_id] = true
			if shot != id:
				shot = id
				print("  ", id)
				if "--capture" in args:
					await _capture(stage + "-" + id)
			if "--skip" in args:
				director.skip_sequence()
			elif "--realtime" not in args:
				director._process(120.0)
		elif game.walking:
			if "--motion" in args:
				if not await _jump():
					quit(1)
					return
				args.erase("--motion")
				args.append("--clearance")
			if "--walk" in args:
				Input.action_press("move_forward")
			else:
				game.player.global_position = game.PICKUP
		elif stage == "choice":
			var choice := 2
			for i in 4:
				if "--choice=%d" % i in args:
					choice = i
			# Exercise the visible response menu instead of bypassing GUI input.
			await process_frame
			var menu: VBoxContainer = game.choice_panel
			if not menu.is_visible_in_tree() or menu.get_child_count() != 4:
				push_error("Missing clinic responses")
				quit(1)
				return
			for button in menu.get_children():
				if not root.get_visible_rect().encloses(button.get_global_rect()):
					push_error("Clinic response outside viewport " + button.text)
					quit(1)
					return
			var center: Vector2 = menu.get_child(choice).get_global_rect().get_center()
			for down in [true, false]:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = center
				click.pressed = down
				root.push_input(click, true)
			if game.stage != "exit" or root.get_node("GameState").get_flag("clinic_response") != choice:
				push_error("Clinic response did not return control to the player")
				quit(1)
				return
		elif stage in ["road","return"]:
			if not game.sedan.global_position.is_finite():
				quit(1)
				return
			if stage == "return" and game.sedan.global_position.distance_to(game.target) <= 5.5:
				Input.action_release("move_backward")
				if game.sedan.is_occupied and not game.sedan.transitioning:
					Input.action_press("handbrake")
					if game.sedan.linear_velocity.length() < 0.4 and stage_frames > 5:
						var leave := InputEventAction.new()
						leave.action = "interact"
						leave.pressed = true
						root.push_input(leave, true)
				else:
					Input.action_release("handbrake")
				continue
			if "--drive" in args:
				if frames % 60 == 0:
					print("Car ",game.sedan.global_position, " wheels ",game.sedan.get_grounded_wheel_count())
				Input.action_release("move_forward" if stage == "return" else "move_backward")
				Input.action_press("move_backward" if stage == "return" else "move_forward")
			else:
				game.sedan.global_position = game.target
		elif game.TASKS.has(stage):
			if stage == "clinic":
				if game.morning_step == game.MORNING.size() and game.target == game.TASKS.clinic[0]:
					game.interiors.doors.ClinicDoor.restore(true)
					game.player.global_position = game.CHECK_IN
					continue
				if game.booking:
					game._book(0)
				elif game.visit.get("checked",false):
					game._update_clinic_goal(60.0)
			Input.action_release("move_backward")
			if "--capture" in args and shot != stage:
				shot = stage
				await _capture(stage)
			if "--walk" in args or ("--continuity" in args and stage in ["beach","work"]):
				if not game._near(1.05):
					if stage_frames % 30 == 0:
						game.player.face_destination(game.target)
					Input.action_press("move_forward")
					continue
				Input.action_release("move_forward")
			else:
				game.player.global_position = game.target
			if stage not in ["street","rooms","hall","bedroom","exit","beach"]:
				var action := InputEventAction.new()
				action.action = "interact"
				action.pressed = true
				Input.parse_input_event(action)
			elif stage == "beach" and "--realtime" not in args:
				game.speech_time = 0
		else:
			break
	var state := root.get_node("GameState")
	print("Dialogue beats ",lines.size(), " + ",game.walk_line," beach lines")
	print("Frames ",frames," mean ms ",elapsed/1000.0/frames," max ms ",worst/1000.0)
	print("Balance ",state.business_state," flags ",state.story_flags)
	var all_lines: bool = "--skip" in args or "--resume" in args or (lines.size() == 144 and game.walk_line == 6 and lines.has("m1_discharge_07"))
	var completed: bool = game.chapter_finished and root.get_node("MissionManager").completed_missions.size() == 5
	var paid: bool = state.business_state.cash == 45 and state.business_state.contracts_completed == 1
	var ending: bool = state.get_flag("garage_incident") and state.get_flag("discharged") and state.get_flag("courier_escaped") and not state.get_flag("wilhelm_wounded") and not state.get_flag("graviera_customer_dead")
	root.get_node("AudioManager").stop_all()
	root.get_node("AudioManager").stop_tree_audio()
	for _step in 20:
		OS.delay_msec(10)
		await process_frame
	quit(0 if all_lines and completed and paid and ending else 1)


func _jump() -> bool:
	var player: CharacterBody3D = game.player
	for i in 8:
		await physics_frame
	var start := player.global_position.y
	var peak := 0.0
	var tuck := 0.0
	var land := 0.0
	Input.action_press("jump")
	for i in 100:
		await physics_frame
		Input.action_release("jump")
		peak = maxf(peak,player.global_position.y-start)
		tuck = maxf(tuck,player.rig.field_pose.jump)
		land = maxf(land,player.rig.field_pose.landing)
	print("Jump ",peak," tuck ",tuck," landing ",land)
	return peak > 0.8 and tuck > 0.9 and land > 0.5 and player.is_on_floor()


func _taxi_clearance() -> bool:
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.89,1.4,4.62)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	for beat in director.current_sequence.beats:
		var path: Curve3D = beat.route[0]
		for i in 101:
			var d := lerpf(beat.route[1],beat.route[2],i/100.0)
			var tangent := path.sample_baked(minf(d+0.25,path.get_baked_length()))-path.sample_baked(maxf(0,d-0.25))
			query.transform = Transform3D(Basis(Vector3.UP,atan2(tangent.x,tangent.z)),path.sample_baked(d)+Vector3.UP*0.76)
			if not space.intersect_shape(query).is_empty():
				push_error("Blocked taxi route at %s" % query.transform.origin)
				return false
	print("Taxi clearance passed")
	return game.sets.taxi.wheels.size() == 4


func _capture(id: String) -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/chapter-" + id + ".png")


func _record_exit() -> void:
	exit_position = game.player.global_position
	exit_view = game.player.view_state()
