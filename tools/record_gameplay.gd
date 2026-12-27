extends SceneTree
## Native Godot 4.8 Gameplay Recorder (--write-movie --fixed-fps 30).
## Plays through actual live Requiem to Die For gameplay beats and records real engine frames.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var main_scene: PackedScene = load("res://scenes/main/main.tscn")
	var main_node := main_scene.instantiate()
	root.add_child(main_node)
	for _i in range(4):
		await process_frame

	var cam: Camera3D = main_node.get_node("CinematicCamera")
	var hud: Node = main_node.get_node("HUD")
	var dlg := root.get_node("DialogueManager")
	var cinematic := root.get_node("CinematicDirector")
	var car := main_node.find_child("MateoSedan1974", true, false)

	# 1A. Live Loading Screen (1.5s, 0% -> 100%)
	hud.call("show_loading_screen", "REQUIEM TO DIE FOR", "Loading 1976 Puerto Solís...", 1.4, func() -> void:
		hud.get("_content_warning_panel").visible = false
		hud.get("_home_screen").visible = true
	)
	for _i in range(45):
		await process_frame

	# 1B. Live Prestige Cinematic Home Screen with slow Ken Burns zoom (2.2s)
	hud.set("_loading_active", false)
	hud.get("_loading_overlay").visible = false
	hud.get("_content_warning_panel").visible = false
	hud.get("_home_screen").visible = true
	for _i in range(66):
		await process_frame

	# Hide menus for live in-world beats
	hud.get("_home_screen").visible = false
	hud.get("_loading_overlay").visible = false
	for child in hud.get_children():
		if child is PanelContainer:
			child.visible = false

	var beats := [
		# 2. Wilhelm 360 orbit at Coastal Terminal (2.0s)
		{"frames": 60, "lighting": "afternoon_coast", "orbit_center": Vector3(-1.2, 1.15, 0.5), "orbit_radius": 2.4, "subtitle": "Wilhelm — MakeHuman CC0 + Nano Banana 4-View 3D Character"},
		# 3. Homecoming Prologue with Héctor (1.8s)
		{"frames": 54, "lighting": "afternoon_coast", "pos": Vector3(-4.2, 1.9, 6.2), "look": Vector3(0.5, 1.35, 0.3), "subtitle": "Héctor: Welcome back to Puerto Solís, son. You look like you've been a long way from the coast."},
		# 4. Furnished Multi-Room House (Bedroom, Living Room, Kitchen) (2.0s)
		{"frames": 60, "lighting": "dusk_home", "pos": Vector3(31.2, 1.9, 3.4), "end_pos": Vector3(37.5, 1.8, 2.2), "look": Vector3(35.5, 1.1, -1.8), "subtitle": "Wilhelm's Furnished 1976 Bungalow — Kitchen, Living Room & Bedroom"},
		# 5. Therapy Office with Dr. Elena Ruiz (1.8s)
		{"frames": 54, "lighting": "clinic_midday", "pos": Vector3(68.2, 1.65, 2.8), "look": Vector3(70.5, 1.2, -0.4), "subtitle": "Dr. Ruiz: Readjustment means teaching yourself that today, here in Puerto Solís, you're allowed to set the watch down."},
		# 6. Neighborhood & Companion Walking with Mateo (2.0s)
		{"frames": 60, "lighting": "afternoon_coast", "pos": Vector3(6.5, 2.6, 19.5), "end_pos": Vector3(9.5, 2.4, 22.5), "look": Vector3(14.0, 1.3, 28.5), "subtitle": "Mateo: Walk with me down the block. I parked my sedan by the corner market."},
		# 7. First-Person 1974 Analog Cockpit View (2.0s)
		{"frames": 60, "lighting": "afternoon_coast", "cockpit": true, "subtitle": "Mateo's 1974 Classic Sedan — First-Person Analog Cockpit Driving"},
		# 8. Scenic Viewpoint Golden-Hour Epilogue (2.0s)
		{"frames": 60, "lighting": "golden_hour_viewpoint", "pos": Vector3(-3.8, 2.0, 221.5), "end_pos": Vector3(-2.0, 2.2, 222.5), "look": Vector3(0.2, 1.4, 227.5), "subtitle": "Wilhelm: Warsaw Motor Works. Has a certain stubborn ring to it."},
	]

	for b in beats:
		main_node.call("_apply_lighting_preset", b["lighting"])
		dlg.subtitle_shown.emit("rec", b["subtitle"], 10.0)
		var total: int = b["frames"]
		for f in range(total):
			var t := float(f) / maxf(float(total - 1), 1.0)
			if b.get("cockpit", false) and car:
				car.call("_activate_camera_mode", 1)
			elif b.has("orbit_center"):
				cam.current = true
				var c: Vector3 = b["orbit_center"]
				var r: float = b["orbit_radius"]
				var ang := t * TAU
				cam.global_position = c + Vector3(sin(ang) * r, 0.25, cos(ang) * r)
				cam.look_at(c, Vector3.UP)
			else:
				cam.current = true
				var p0: Vector3 = b["pos"]
				var p1: Vector3 = b.get("end_pos", p0)
				cam.global_position = p0.lerp(p1, t)
				cam.look_at(b["look"], Vector3.UP)
			await process_frame

	print("Native Godot gameplay recording finished.")
	quit(0)
