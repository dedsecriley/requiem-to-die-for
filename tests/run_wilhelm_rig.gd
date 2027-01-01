extends SceneTree
## Exercise the same facial binding and animation player used by Chapter I.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var variants := {}
	for variant in ["wilhelm", "wilhelm_field"]:
		var actor = load("res://scripts/character/character_rig.gd").new()
		actor.model_path = "res://assets/kits/cast/%s.glb" % variant
		root.add_child(actor)
		var face: MeshInstance3D = actor._head_mesh
		var player: AnimationPlayer = actor._anim_player
		var skeleton: Skeleton3D = actor._skeleton
		if not face or actor._facial_ctrl.head_mesh != face or actor._facial_ctrl._mouth != null:
			push_error("Expected the portrait mesh to drive facial animation")
			quit(1)
			return
		for action in ["JumpTakeoff", "JumpAir", "Land"]:
			actor.play_animation(action, 0)
			if player.current_animation != action or player.current_animation_length <= 0:
				push_error("Missing dedicated clip " + action)
				quit(1)
				return
		var expected := 12 if variant == "wilhelm" else 24
		if skeleton.get_bone_count() != 62 or player.get_animation_list().size() < expected:
			quit(1)
			return
		for clip in player.get_animation_list():
			player.play(clip)
			for fraction in [0.0, 0.4, 0.8, 1.0]:
				player.seek(player.current_animation_length * fraction, true)
				for bone in skeleton.get_bone_count():
					var pose := skeleton.get_bone_global_pose(bone)
					if not pose.is_finite() or absf(pose.basis.determinant()) < 0.000001:
						push_error("%s %s at %.2f invalid bone %s" % [variant, clip, fraction, skeleton.get_bone_name(bone)])
						quit(1)
						return
		for phase in [Vector2(0.01, 0), Vector2(0.5, 0), Vector2(1, 0), Vector2(0, 1)]:
			actor.play_animation("JumpAir" if phase.x > 0 else "Land", 0)
			player.advance(0.0)
			actor.set_air_pose(phase.x, phase.y)
			actor.field_pose._process_modification()
			for side in [".L", ".R"]:
				var shin := skeleton.find_bone("LowerLeg" + side)
				var foot := skeleton.find_bone("Foot" + side)
				var offset := skeleton.get_bone_global_rest(shin).affine_inverse() * skeleton.get_bone_global_rest(foot).origin
				var expected_foot := skeleton.get_bone_global_pose(shin) * offset
				var actual := skeleton.get_bone_global_pose(foot)
				if not actual.is_finite() or actual.origin.distance_to(expected_foot) > 0.001:
					push_error("Shoe detached from shin during jump " + side)
					quit(1)
					return
			skeleton.reset_bone_poses()
		actor.set_air_pose(0, 0)
		actor.set_expression("smile_warm")
		actor.begin_speech("aaa", 1.0)
		actor._facial_ctrl._process(0.08)
		for target in ["Smile", "Viseme_AA", "JawOpen"]:
			var index := face.find_blend_shape_by_name(target)
			if index < 0 or face.get_blend_shape_value(index) <= 0:
				push_error("Inactive facial control " + target)
				quit(1)
				return
		var controller = actor._facial_ctrl
		var target := Node3D.new()
		root.add_child(target)
		actor.set_gaze_target(target)
		var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))
		for side in [-1, 1]:
			target.global_position = head * Vector3(side, 0.1, 2.0) - Vector3.UP * 1.55
			controller._process(0.4)
			if not controller._cornea or controller._cornea.get_shader_parameter("gaze").x * side <= 0:
				push_error("Portrait gaze did not follow target")
				quit(1)
				return
		target.free()
		controller._blink_timer = 0.0
		controller._process(PI / 22.0)
		var closure: Vector2 = controller._cornea.get_shader_parameter("closure")
		if closure.x < 0.95 or closure.y < 0.95 or not controller._gaze.is_zero_approx():
			push_error("Expected a full blink and centered gaze")
			quit(1)
			return
		print(variant, " passed with ", player.get_animation_list().size(), " clips")
		variants[variant] = {"bones":skeleton.get_bone_count(),"clips":player.get_animation_list().size(),"samples_per_clip":4}
		actor.free()
	preload("res://tests/studio_result.gd").emit("rig", variants)
	quit()
