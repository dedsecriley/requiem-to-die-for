extends SceneTree
## Check every playable chapter cast model through the actual character wrapper.
const Cast := preload("res://scripts/character/solis_cast.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var portraits := {}
	for role in Cast.HEIGHTS:
		var actor = load("res://scripts/character/character_rig.gd").new()
		actor.character_id = role
		actor.model_path = "res://assets/kits/cast/solis_%s.glb" % role
		root.add_child(actor)
		if not _check_actor(actor, portraits):
			push_error("Cast regression for " + role)
			quit(1)
			return
		actor.free()
	print("Verified ", portraits.size(), " distinct cast portraits, facial controls and rigs")
	quit(0 if portraits.size() == Cast.FEATURES.size() else 1)


func _check_actor(actor: Node3D, portraits: Dictionary) -> bool:
	var rig: Skeleton3D = actor._skeleton
	var face: MeshInstance3D = actor._head_mesh
	var controls = actor._facial_ctrl
	if not rig or rig.get_bone_count() != 62 or not face or face != controls.head_mesh:
		return false
	if not controls._skin or not controls._cornea or face.get_blend_shape_count() != 14:
		return false
	var landmark: Vector4 = controls._skin.get_shader_parameter("landmarks")
	if portraits.has(landmark) or not controls._skin.get_shader_parameter("atlas"):
		return false
	portraits[landmark] = true
	if actor.character_id.ends_with("_field") and not rig.find_child("WilhelmHelmet", true, false):
		return false
	for clip in ["Idle", "Walk", "Run"]:
		if not actor._anim_player.has_animation(clip):
			return false
		actor.play_animation(clip, 0)
		actor._anim_player.advance(0.3)
		for bone in rig.get_bone_count():
			if not rig.get_bone_global_pose(bone).is_finite():
				return false
	actor.set_expression("smile_warm")
	actor.begin_speech("aaa", 1.0)
	controls._process(0.08)
	for key in ["Smile", "JawOpen", "Viseme_AA"]:
		var shape := face.find_blend_shape_by_name(key)
		if shape < 0 or face.get_blend_shape_value(shape) <= 0:
			return false
	controls._blink_timer = 0.0
	controls._process(PI / 22.0)
	var blink: Vector2 = controls._skin.get_shader_parameter("closure")
	return blink.x > 0.95 and blink.y > 0.95
