extends SceneTree
## Visual Acceptance Review Turntable: renders each MakeHuman + Nano Banana 3D character
## side-by-side next to its Nano Banana turnaround sheet from Front, 3/4, Back, and Face Close-Up.

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/qa_comparisons"))
	var stage := Node3D.new()
	root.add_child(stage)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.76, 0.76, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.85
	env_node.environment = env
	stage.add_child(env_node)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-35, 35, 0)
	key_light.light_energy = 0.85
	stage.add_child(key_light)

	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 38.0
	stage.add_child(cam)

	var chars := ["char_wilhelm", "char_mateo", "char_elena", "char_taxi_driver", "char_shopkeeper_market"]
	for cid in chars:
		var glb_path := "res://assets/characters/%s.glb" % cid
		var ref_path := "res://art/turnarounds/%s_turnaround.png" % cid
		if not ResourceLoader.exists(glb_path):
			continue

		var holder := Node3D.new()
		stage.add_child(holder)

		# 3 instances of the actual 3D character: Front, 3/4, Back
		var packed: PackedScene = load(glb_path)
		var angles := [0.0, 42.0, 180.0]
		var xs := [-0.95, 0.0, 0.95]
		for i in range(3):
			var inst: Node3D = packed.instantiate()
			inst.position = Vector3(xs[i], 0.0, 0.0)
			inst.rotation_degrees.y = angles[i]
			holder.add_child(inst)

		# Reference board behind the 3D characters
		if ResourceLoader.exists(ref_path):
			var board := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(3.2, 1.8)
			board.mesh = qm
			var bmat := StandardMaterial3D.new()
			bmat.albedo_texture = load(ref_path)
			bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			board.material_override = bmat
			board.position = Vector3(0.0, 1.35, -1.6)
			holder.add_child(board)

		cam.global_position = Vector3(0.0, 1.15, 3.6)
		cam.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
		for _f in range(4):
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://docs/qa_comparisons/%s_comparison.png" % cid))
		print("Captured visual QA comparison: %s_comparison.png" % cid)

		# Face Close-Up for Wilhelm
		if cid == "char_wilhelm":
			cam.global_position = Vector3(0.0, 1.62, 0.92)
			cam.look_at(Vector3(0.0, 1.60, 0.0), Vector3.UP)
			for _f in range(4):
				await process_frame
			var face_img := root.get_viewport().get_texture().get_image()
			face_img.save_png(ProjectSettings.globalize_path("res://docs/qa_comparisons/char_wilhelm_face_closeup.png"))
			print("Captured face close-up: char_wilhelm_face_closeup.png")

		holder.queue_free()
		await process_frame

	quit(0)
