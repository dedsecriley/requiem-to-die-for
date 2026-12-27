extends SceneTree
## Captures 6 real 1280x720 in-engine screenshots of Requiem to Die For
## into docs/screenshots/ for README.md and visual QA.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/screenshots"))
	var main_scene: PackedScene = load("res://scenes/main/main.tscn")
	var main_node := main_scene.instantiate()
	root.add_child(main_node)

	await process_frame
	await process_frame
	await process_frame

	var cam: Camera3D = main_node.get_node("CinematicCamera")
	var hud: Node = main_node.get_node("HUD")
	cam.current = true

	# 0A. Capture Loading Screen at ~68% progress
	hud.call("show_loading_screen", "REQUIEM TO DIE FOR", "Loading 1976 Puerto Solís...", 5.0, Callable())
	hud.set("_loading_elapsed", 3.4)
	for _i in range(4):
		await process_frame
	var img_load := root.get_viewport().get_texture().get_image()
	img_load.save_png(ProjectSettings.globalize_path("res://docs/screenshots/00_loading_screen.png"))
	print("Captured screenshot: 00_loading_screen.png (%dx%d)" % [img_load.get_width(), img_load.get_height()])

	# 0B. Capture Prestige Cinematic Home Screen
	hud.set("_loading_active", false)
	hud.get("_loading_overlay").visible = false
	hud.get("_content_warning_panel").visible = false
	hud.get("_home_screen").visible = true
	for _i in range(4):
		await process_frame
	var img_home := root.get_viewport().get_texture().get_image()
	img_home.save_png(ProjectSettings.globalize_path("res://docs/screenshots/00_home_screen.png"))
	print("Captured screenshot: 00_home_screen.png (%dx%d)" % [img_home.get_width(), img_home.get_height()])

	# Hide menus for clean 3D cinematic world captures
	hud.get("_home_screen").visible = false
	hud.get("_loading_overlay").visible = false
	for child in hud.get_children():
		if child is PanelContainer:
			child.visible = false

	var shots := [
		{
			"file": "01_homecoming_terminal.png",
			"lighting": "afternoon_coast",
			"pos": Vector3(-5.2, 2.3, 7.6),
			"look": Vector3(1.2, 1.4, 0.2),
			"fov": 46.0,
			"subtitle": "Héctor: Welcome back to Puerto Solís, son. You look like you've been a long way from the coast.",
			"actors": [
				{"id": "char_wilhelm", "pos": Vector3(-1.2, 0.0, 0.5), "rot": 25.0, "anim": "Idle"},
				{"id": "char_taxi_driver", "pos": Vector3(1.8, 0.0, 0.2), "rot": -45.0, "anim": "Wave"},
			],
		},
		{
			"file": "02_wilhelm_house.png",
			"lighting": "dusk_home",
			"pos": Vector3(31.8, 1.9, 2.8),
			"look": Vector3(35.0, 1.1, -1.2),
			"fov": 52.0,
			"subtitle": "Wilhelm: Still smells like cedar and rain.",
			"actors": [
				{"id": "char_wilhelm", "pos": Vector3(34.6, 0.0, 0.2), "rot": 155.0, "anim": "Idle"},
			],
		},
		{
			"file": "03_therapy_office.png",
			"lighting": "clinic_midday",
			"pos": Vector3(68.2, 1.65, 2.8),
			"look": Vector3(70.5, 1.2, -0.4),
			"fov": 46.0,
			"subtitle": "Dr. Ruiz: Readjustment means teaching yourself that today, here in Puerto Solís, you're allowed to set the watch down.",
			"actors": [
				{"id": "char_wilhelm", "pos": Vector3(69.0, 0.0, 0.6), "rot": -135.0, "anim": "Sit"},
				{"id": "char_elena", "pos": Vector3(71.4, 0.0, -0.6), "rot": 45.0, "anim": "Sit"},
			],
		},
		{
			"file": "04_puerto_solis_neighborhood.png",
			"lighting": "afternoon_coast",
			"pos": Vector3(6.5, 3.2, 19.5),
			"look": Vector3(16.0, 1.4, 31.5),
			"fov": 54.0,
			"subtitle": "Mateo: Walk with me down the block. I parked my sedan by the corner market.",
			"actors": [
				{"id": "char_wilhelm", "pos": Vector3(11.5, 0.0, 25.5), "rot": -35.0, "anim": "Walk"},
				{"id": "char_mateo", "pos": Vector3(13.2, 0.0, 25.8), "rot": -25.0, "anim": "Walk"},
			],
		},
		{
			"file": "05_coastal_highway_warsaw.png",
			"lighting": "afternoon_coast",
			"pos": Vector3(-3.8, 3.4, 130.0),
			"look": Vector3(12.0, 2.5, 145.0),
			"fov": 52.0,
			"subtitle": "Scenic Coastal Highway — Passing Warsaw Motor Works",
			"actors": [],
		},
		{
			"file": "06_scenic_viewpoint.png",
			"lighting": "golden_hour_viewpoint",
			"pos": Vector3(-4.2, 2.2, 221.2),
			"look": Vector3(0.2, 1.5, 228.0),
			"fov": 46.0,
			"subtitle": "Wilhelm: Warsaw Motor Works. Has a certain stubborn ring to it.",
			"actors": [
				{"id": "char_wilhelm", "pos": Vector3(-0.9, 0.0, 227.5), "rot": -20.0, "anim": "Idle"},
				{"id": "char_mateo", "pos": Vector3(0.9, 0.0, 227.5), "rot": 20.0, "anim": "Converse"},
			],
		},
		{
			"file": "07_warsaw_workshop_m02.png",
			"lighting": "afternoon_coast",
			"pos": Vector3(7.2, 2.3, 141.5),
			"look": Vector3(16.8, 1.4, 145.6),
			"fov": 50.0,
			"subtitle": "Mateo: There she is, Will. Two bays, honest concrete, and our first client's '72 pickup.",
			"actors": [
				{"id": "char_wilhelm", "pos": Vector3(12.2, 0.0, 144.2), "rot": -80.0, "anim": "Idle"},
				{"id": "char_mateo", "pos": Vector3(13.6, 0.0, 145.6), "rot": 100.0, "anim": "Converse"},
			],
		},
		{
			"file": "08_cockpit_1974_sedan.png",
			"lighting": "afternoon_coast",
			"use_vehicle_cockpit": true,
			"pos": Vector3.ZERO,
			"look": Vector3.ZERO,
			"fov": 68.0,
			"subtitle": "1974 Classic Coastal Sedan — First-Person Analog Cockpit View",
			"actors": [],
		},
	]

	var cinematic := root.get_node("CinematicDirector")
	var dlg := root.get_node("DialogueManager")

	for s in shots:
		main_node.call("_apply_lighting_preset", s["lighting"])
		for a in s["actors"]:
			cinematic.call("_apply_actor_command", {
				"actor_id": a["id"],
				"position": [a["pos"].x, a["pos"].y, a["pos"].z],
				"rotation_y_deg": a["rot"],
				"animation": a["anim"],
				"visible": true,
			})
		if s.get("use_vehicle_cockpit", false):
			var car := main_node.find_child("MateoSedan1974", true, false)
			if car and car.has_method("_activate_camera_mode"):
				car.call("_activate_camera_mode", 1)
		else:
			cam.current = true
			cam.fov = float(s["fov"])
			cam.global_position = s["pos"]
			cam.look_at(s["look"], Vector3.UP)
		dlg.subtitle_shown.emit("capture", s["subtitle"], 10.0)

		for _i in range(4):
			await process_frame

		var img := root.get_viewport().get_texture().get_image()
		var out_path := ProjectSettings.globalize_path("res://docs/screenshots/" + s["file"])
		img.save_png(out_path)
		print("Captured screenshot: %s (%dx%d)" % [s["file"], img.get_width(), img.get_height()])

	print("All 6 in-engine screenshots captured successfully.")
	quit(0)
