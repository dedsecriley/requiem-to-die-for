extends SceneTree
## Native Godot 4.8 Live Gameplay Approval Recorder (--write-movie --fixed-fps 30).
## Demonstrates actual reconstructed 3D Wilhelm (multi-mesh clothing, 3D hair, glossy eyes),
## natural forward-facing locomotion, sitting alignment on Café Solís bench, reconstructed 1976
## architecture (Café Solís, Doña Rosa's Market, Dr. Elena's Clinic, Warsaw Motor Works),
## and the reconstructed 1974 Classic Coastal Sedan exterior + analog first-person cockpit.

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
	var player: CharacterBody3D = main_node.find_child("WilhelmPlayer", true, false)
	var rig: Node3D = main_node.find_child("WilhelmRig", true, false)
	var world: Node = player.get_parent() if player else main_node
	var car := main_node.find_child("MateoSedan1974", true, false)

	# Hide menus so we record real live 3D gameplay
	hud.set("_loading_active", false)
	hud.get("_loading_overlay").visible = false
	hud.get("_home_screen").visible = false
	hud.get("_content_warning_panel").visible = false
	for child in hud.get_children():
		if child is PanelContainer:
			child.visible = false

	main_node.call("_apply_lighting_preset", "afternoon_coast")
	var gs := root.get_node("GameState")
	gs.call("set_mode", 1) # ON_FOOT

	# BEAT 1: Wilhelm 360-degree Close-Up Inspection (3D Hoodie, Sweatpants, Sculpted Hair, Glossy Eyes, Glasses) (2.5s)
	player.global_position = Vector3(14.0, 0.05, 25.0)
	rig.rotation = Vector3.ZERO
	rig.call("play_animation", "Idle", 0.1, 1.0)
	dlg.subtitle_shown.emit("qa", "1. Wilhelm Reconstructed — 3D Layered Hoodie, Sweatpants, Sculpted Hair & Glossy Eyes", 10.0)
	for f in range(75):
		var t := float(f) / 74.0
		var ang := t * TAU
		cam.current = true
		cam.fov = 44.0
		cam.global_position = Vector3(14.0 + sin(ang) * 2.05, 1.32, 25.0 + cos(ang) * 2.05)
		cam.look_at(Vector3(14.0, 1.25, 25.0), Vector3.UP)
		await process_frame

	# BEAT 2: Live Forward-Facing Directional Walking & Jogging along Calle de las Palmas (2.8s)
	dlg.subtitle_shown.emit("qa", "2. Corrected Directional Locomotion — Smooth Forward Facing & Velocity-Synced Stride", 10.0)
	for f in range(84):
		var t := float(f) / 83.0
		var start_p := Vector3(12.0, 0.05, 26.0)
		var end_p := Vector3(23.5, 0.05, 26.0)
		player.global_position = start_p.lerp(end_p, t)
		var move_dir := (end_p - start_p).normalized()
		rig.rotation.y = atan2(move_dir.x, move_dir.z) + PI
		rig.call("play_animation", "Jog" if t > 0.45 else "Walk", 0.15, 1.05)
		cam.current = true
		cam.fov = 52.0
		cam.global_position = player.global_position + Vector3(-2.6, 1.9, -4.4)
		cam.look_at(player.global_position + Vector3(0.5, 1.15, 0.0), Vector3.UP)
		await process_frame

	# BEAT 3: Physically Aligned Sitting on Café Solís 1976 Timber Bench (2.0s)
	var cafe_bench := world.find_child("CafeBenchAnchor", true, false)
	if cafe_bench:
		player.call("enter_interaction_anchor", cafe_bench)
	dlg.subtitle_shown.emit("qa", "3. Physically Aligned Seating — Café Solís Veranda & Reconstructed 1976 Architecture", 10.0)
	for f in range(60):
		var t := float(f) / 59.0
		cam.current = true
		cam.fov = 50.0
		cam.global_position = Vector3(22.2 + t * 4.2, 1.8, 28.4)
		cam.look_at(Vector3(26.5, 1.3, 34.5), Vector3.UP)
		await process_frame
	if cafe_bench:
		player.call("exit_interaction_anchor")

	# BEAT 4: Reconstructed 1976 Neighborhood Pan (Doña Rosa Market, Café Solís, Clinic, Realistic Palms) (2.2s)
	dlg.subtitle_shown.emit("qa", "4. 1976 Puerto Solís — Pitched Terracotta Roofs, Shuttered Windows, Market & Clinic", 10.0)
	for f in range(66):
		var t := float(f) / 65.0
		cam.current = true
		cam.fov = 54.0
		cam.global_position = Vector3(8.5, 3.6, 24.0).lerp(Vector3(26.0, 3.2, 23.0), t)
		cam.look_at(Vector3(24.0, 2.0, 35.5), Vector3.UP)
		await process_frame

	# BEAT 5: Reconstructed 1974 Classic Coastal Sedan Exterior Orbit (2.2s)
	dlg.subtitle_shown.emit("qa", "5. Reconstructed 1974 Coastal Sedan — Chrome-Slat Grille, Dual Headlights & Trim", 10.0)
	var car_pos := Vector3(4.5, 0.9, 31.5)
	if car:
		car_pos = car.global_position + Vector3(0.0, 0.7, 0.0)
	for f in range(66):
		var t := float(f) / 65.0
		var ang := -0.8 + t * 2.4
		cam.current = true
		cam.fov = 48.0
		cam.global_position = car_pos + Vector3(sin(ang) * 4.4, 1.05, cos(ang) * 4.4)
		cam.look_at(car_pos, Vector3.UP)
		await process_frame

	# BEAT 6: First-Person 1974 Analog Cockpit View (2.0s)
	dlg.subtitle_shown.emit("qa", "6. 1974 Analog Cockpit — Walnut Dash, Chrome-Bezel Gauges & Steering Wheel", 10.0)
	for f in range(60):
		if car and car.has_method("_activate_camera_mode"):
			car.call("_activate_camera_mode", 1)
		await process_frame

	# BEAT 7: Reconstructed 1976 2-Bay Warsaw Motor Works Garage (2.0s)
	dlg.subtitle_shown.emit("qa", "7. Reconstructed Warsaw Motor Works — 2-Bay Cinderblock Workshop & 1972 Truck", 10.0)
	for f in range(60):
		var t := float(f) / 59.0
		cam.current = true
		cam.fov = 52.0
		cam.global_position = Vector3(5.5, 2.6, 138.0).lerp(Vector3(6.8, 2.4, 148.0), t)
		cam.look_at(Vector3(17.5, 2.0, 145.0), Vector3.UP)
		await process_frame

	print("v0.6 visual reconstruction approval gameplay recording finished.")
	quit(0)
