extends SceneTree

const Nav := preload("res://scripts/ui/navigation_data.gd")
const District := preload("res://scripts/world/las_flores.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var world := preload("res://scripts/world/puerto_solis.gd").new()
	root.add_child(world)
	world._build_terrain_and_ocean()
	var start := Time.get_ticks_msec()
	District.new().build(world)
	print("Flores build ms ",Time.get_ticks_msec()-start)
	await physics_frame
	await physics_frame
	var space := world.get_world_3d().direct_space_state
	var failures := 0
	for x in District.LOTS:
		for room in District.ROOMS:
			var goal: Vector2 = Vector2(x,78)+District.ROOMS[room]
			var path: Array = Nav.compute_route(Vector2(x,91),goal).points
			if path.size()<2 or path.back().distance_to(goal)>0.5:
				printerr("Missing route ",room, path)
				failures += 1
				continue
			for j in range(1,path.size()):
				var a := Vector3(path[j-1].x,0.5,path[j-1].y)
				var b := Vector3(path[j].x,0.5,path[j].y)
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b)).is_empty():
					printerr("Blocked ",room,a,b)
					failures += 1
	if "--capture" in OS.get_cmdline_user_args():
		var sun := DirectionalLight3D.new()
		world.add_child(sun)
		sun.rotation_degrees = Vector3(-48,25,0)
		sun.shadow_enabled = true
		var camera := Camera3D.new()
		world.add_child(camera)
		for shot in [[Vector3(36,5,97),Vector3(29,1,78)],[Vector3(26,1.7,82.6),Vector3(23,1,78)],[Vector3(26,1.7,81),Vector3(30,1,78)]]:
			camera.position = shot[0]
			camera.look_at(shot[1])
			for frame in 5:
				await process_frame
			root.get_texture().get_image().save_png("/tmp/flores%d.png"%shot[0].z)
	print("20 room routes, failures ",failures)
	quit(int(failures>0))
