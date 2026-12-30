extends SceneTree
var bad := 0
func _init() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL ",label)
func run() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	for i in 30: await physics_frame
	var p = current_scene.get_node("Practice")
	var state = root.get_node("GameState")
	p.fire()
	check(p.shots.is_empty(),"initial gate")
	current_scene._station_chat(3.2)
	check(current_scene.chat_active,"station conversation")
	p.begin()
	current_scene._station_chat(0.1)
	check(not current_scene.chat_active,"interrupted by equipment")
	for i in 20: await physics_frame
	check(current_scene.get_node("luz").alarm > 0,"visible equipment alarm")
	check(current_scene.get_node("mario").rig.field_pose.cycling,"rider pose")
	await physics_frame
	p.fire()
	p.fire()
	check(p.shots.size() == 1 and p.rounds[1] == 5,"cooldown")
	check(not p.shots[0].mesh.visible,"grenade held during windup")
	for i in 21: await physics_frame
	check(p.shots[0].mesh.visible,"release at hand extension")
	for i in 107: await physics_frame
	check(p.shots.is_empty(),"fuse")
	p.wall.reset_wall()
	p.equip(2)
	await physics_frame
	p.fire()
	for i in 55: await physics_frame
	check(p.rounds[2] == 3 and p.shots.is_empty(),"rocket collision")
	check(p.wall.is_collapsed,"wall collapse")
	p.equip(0)
	check(not current_scene.player.get_meta("armed"),"holster")
	p.pad.freeze = true
	p.pad.global_position = current_scene.player.global_position + Vector3(0,0.42,-1.1)
	current_scene.player.face_destination(p.pad.global_position)
	await physics_frame
	p.fire()
	p.step_swing(0.25)
	p.step_swing(0.25)
	check(p.strikes == 1 and p.swing == 0,"single practice contact")
	p.cooldown = 0
	p.pad.global_position += Vector3(0,0,-4)
	p.fire()
	p.step_swing(0.41)
	check(p.strikes == 1,"distant miss")
	p.stop()
	check(not state.combat_authorized,"end")
	root.get_node("AudioManager").stop_all()
	current_scene.queue_free()
	await process_frame
	var deadline := Time.get_ticks_msec()+250
	while Time.get_ticks_msec() < deadline: await process_frame
	print("Practice failures: ",bad)
	quit(1 if bad else 0)
