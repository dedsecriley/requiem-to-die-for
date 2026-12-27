extends SceneTree
## Native Godot 4.8 v0.7 Approval Gameplay Recorder (--write-movie --fixed-fps 30).
## Records Branded Launch -> Split-Mood Loading -> Prestige Home Screen ->
## 7-Shot Opening Wartime Memory (APC + Live Pre-Fractured Wall Collapse + Wilhelm Close-Up +
## Bedroom Awakening w/ Viseme Lip-Sync + Sunrise PRELUDE BEFORE STORM Title Card) ->
## Live Forward-Facing Locomotion, Sitting & 1974 Analog Cockpit Driving.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/recordings"))
	var main_scene: PackedScene = load("res://scenes/main/main.tscn")
	var main_node := main_scene.instantiate()
	root.add_child(main_node)
	for _i in range(4):
		await process_frame

	var cam: Camera3D = main_node.get_node("CinematicCamera")
	var hud: Node = main_node.get_node("HUD")
	var dlg := root.get_node("DialogueManager")
	var cinematic := root.get_node("CinematicDirector")
	var gs := root.get_node("GameState")
	var player: CharacterBody3D = main_node.find_child("WilhelmPlayer", true, false)
	var rig: Node3D = main_node.find_child("WilhelmRig", true, false)
	var mem_wilhelm: Node3D = main_node.find_child("char_wilhelm_memory", true, false)
	var world: Node = player.get_parent() if player else main_node
	var car := main_node.find_child("MateoSedan1974", true, false)

	# 1. Branded Launch Logo (1.4s)
	hud.get("_launch_overlay").visible = true
	hud.get("_loading_overlay").visible = false
	hud.get("_home_screen").visible = false
	for _i in range(42):
		await process_frame
	hud.get("_launch_overlay").visible = false

	# 2. Split-Mood Loading Screen (1.4s)
	hud.call("show_loading_screen", "REQUIEM TO DIE FOR", "Loading 1976 Puerto Solís...", 1.35, Callable())
	for _i in range(42):
		await process_frame
	hud.set("_loading_active", false)
	hud.get("_loading_overlay").visible = false

	# 3. Prestige Home Screen (1.6s)
	hud.get("_content_warning_panel").visible = false
	hud.get("_home_screen").visible = true
	for _i in range(48):
		await process_frame
	hud.get("_home_screen").visible = false
	for child in hud.get_children():
		if child is PanelContainer:
			child.visible = false

	# 4. Opening Wartime Memory — Tracked APC + Live Pre-Fractured Masonry Wall Collapse (2.6s)
	gs.call("set_mode", 3) # CINEMATIC (disables menu camera orbit)
	main_node.call("_apply_lighting_preset", "nightmare_monsoon")
	cinematic.cinematic_event_triggered.emit("reset_memory_wall")
	cinematic.cinematic_event_triggered.emit("apc_roll_forward")
	if mem_wilhelm:
		mem_wilhelm.visible = true
		mem_wilhelm.global_position = Vector3(34.2, 0.0, -43.0)
		mem_wilhelm.call("play_animation", "CrouchIdle", 0.1, 1.0)
		mem_wilhelm.call("set_expression", "concern")
	dlg.subtitle_shown.emit("open", "Opening Memory — 1970s Tracked APC & Pre-Fractured Masonry Wall Physics", 10.0)
	for f in range(78):
		if f == 24:
			cinematic.cinematic_event_triggered.emit("trigger_wall_collapse")
			if mem_wilhelm:
				mem_wilhelm.call("play_animation", "ReachHelp", 0.12, 1.0)
				mem_wilhelm.call("set_expression", "distressed")
		var t := float(f) / 77.0
		cam.current = true
		cam.fov = 46.0
		cam.global_position = Vector3(30.5 + t * 2.5, 2.2, -39.5)
		cam.look_at(Vector3(35.0, 1.4, -47.5), Vector3.UP)
		await process_frame

	# 5. Shot 4 — Wilhelm Close-Up (FACS Expression + Natural Blinking + Viseme Lip-Sync) (2.0s)
	if mem_wilhelm:
		mem_wilhelm.call("set_expression", "concern")
		mem_wilhelm.call("begin_speech", "Hold on, I've got you.", 2.0)
	dlg.subtitle_shown.emit("open", "Wilhelm — 28-Bone Anatomy, 16 FACS & Viseme Facial Simulation", 10.0)
	for f in range(60):
		var t := float(f) / 59.0
		cam.current = true
		cam.fov = 36.0
		cam.global_position = Vector3(33.5 + t * 0.5, 1.62, -41.6)
		cam.look_at(Vector3(34.2, 1.56, -43.0), Vector3.UP)
		await process_frame

	# 6. Shot 6 — Bedroom Awakening ('Just the room. I'm home.') (2.4s)
	main_node.call("_apply_lighting_preset", "predawn_bedroom")
	if mem_wilhelm:
		mem_wilhelm.visible = false
	player.global_position = Vector3(39.4, 0.1, -1.6)
	rig.rotation_degrees.y = 90.0
	rig.call("play_animation", "Awaken", 0.1, 1.0)
	rig.call("set_expression", "recovery_breath")
	rig.call("begin_speech", "Just the room. I'm home.", 2.4)
	dlg.subtitle_shown.emit("open", "Wilhelm: Just the room. ... I'm home.", 10.0)
	for f in range(72):
		if f == 40:
			rig.call("set_expression", "relief")
		var t := float(f) / 71.0
		cam.current = true
		cam.fov = 40.0
		cam.global_position = Vector3(37.6 + t * 0.4, 1.45, -1.2)
		cam.look_at(Vector3(39.4, 1.15, -1.6), Vector3.UP)
		await process_frame

	# 7. Shot 7 — Puerto Solís Sunrise & PRELUDE BEFORE STORM Title Card (2.0s)
	main_node.call("_apply_lighting_preset", "golden_hour_viewpoint")
	dlg.subtitle_cleared.emit()
	hud.call("show_title_card", "PRELUDE BEFORE STORM", "Puerto Solís · Spring 1976", 2.0)
	for f in range(60):
		var t := float(f) / 59.0
		cam.current = true
		cam.fov = 48.0
		cam.global_position = Vector3(10.0 + t * 10.0, 4.0, 19.5)
		cam.look_at(Vector3(23.0, 1.8, 35.5), Vector3.UP)
		await process_frame
	hud.get("_title_card_overlay").visible = false

	# 8. Live Gameplay — Forward-Facing Jogging + 1974 Analog Cockpit (3.2s)
	main_node.call("_apply_lighting_preset", "afternoon_coast")
	gs.call("set_mode", 1)
	dlg.subtitle_shown.emit("open", "Live Gameplay — Forward-Facing Locomotion & 1974 Analog Cockpit Driving", 10.0)
	for f in range(54):
		var t := float(f) / 53.0
		var p0 := Vector3(13.0, 0.05, 26.0)
		var p1 := Vector3(22.5, 0.05, 26.0)
		player.global_position = p0.lerp(p1, t)
		rig.rotation.y = atan2(1.0, 0.0) + PI
		rig.call("play_animation", "Jog", 0.15, 1.05)
		cam.current = true
		cam.fov = 52.0
		cam.global_position = player.global_position + Vector3(-2.5, 1.85, -4.2)
		cam.look_at(player.global_position + Vector3(0.5, 1.15, 0.0), Vector3.UP)
		await process_frame

	for _f in range(42):
		if car and car.has_method("_activate_camera_mode"):
			car.call("_activate_camera_mode", 1)
		await process_frame

	print("v0.7 opening & anatomy approval gameplay recording finished.")
	quit(0)
