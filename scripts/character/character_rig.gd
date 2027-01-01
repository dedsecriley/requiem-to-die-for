extends Node3D
## Reusable rigged 3D character wrapper controlling AnimationPlayer, velocity-synced
## playback speed, FACS facial expressions, natural blinking, eye gaze, phoneme/viseme lip-sync,
## and glasses accessory visibility.

const FacialLipSyncScript := preload("res://scripts/character/facial_and_lipsync_controller.gd")

@export var character_id: String = "char_wilhelm"
@export var model_path: String = ""

var _model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _head_mesh: MeshInstance3D = null
var _glasses_nodes: Array[Node3D] = []
var _glasses_requested:=false
var _facial_ctrl: Node = null
var _current_anim: String = ""
var _seat_transition: Tween
var _seat: SkeletonModifier3D
var field_pose: SkeletonModifier3D


func _ready() -> void:
	_facial_ctrl = Node.new()
	_facial_ctrl.name = "FacialAndLipSyncController"
	_facial_ctrl.set_script(FacialLipSyncScript)
	add_child(_facial_ctrl)
	if not model_path.is_empty():
		load_model(model_path)
	CinematicDirector.register_actor(character_id, self)


func _exit_tree() -> void:
	CinematicDirector.unregister_actor(character_id)


func load_model(path: String) -> void:
	clear_weapon_mesh()
	model_path = path
	if _seat_transition and _seat_transition.is_valid():
		_seat_transition.kill()
	if _model_root and is_instance_valid(_model_root):
		_model_root.queue_free()
		_current_anim = ""
		field_pose = null
		_seat = null
	if not ResourceLoader.exists(path):
		return
	var packed: PackedScene = load(path)
	if not packed:
		return
	_model_root = packed.instantiate()
	if path.begins_with("res://assets/kits/cast/") or path.begins_with("res://assets/village/"):
		_model_root.rotation.y = PI
		if path.get_file().begins_with("solis_"):
			var role := path.get_file().get_basename().trim_prefix("solis_")
			var height: float = preload("res://scripts/character/solis_cast.gd").HEIGHTS[role]
			_model_root.scale = Vector3.ONE * (height / 1.822)
		elif character_id in ["char_wilhelm","opening_wilhelm","char_wilhelm_memory"]:
			_model_root.scale = Vector3.ONE * (1.78 / 1.866)
	add_child(_model_root)
	_anim_player = _find_node_of_type(_model_root, AnimationPlayer)
	_skeleton = _find_node_of_type(_model_root, Skeleton3D)
	_glasses_nodes.clear()
	_head_mesh = null
	_index_meshes(_model_root)
	if (model_path.begins_with("res://assets/kits/cast/") or model_path.begins_with("res://assets/village/")) and _skeleton:
		if model_path.get_file().begins_with("solis_"):
			preload("res://scripts/character/solis_cast.gd").dress(_skeleton)
		_facial_ctrl.bind_modular(_skeleton, model_path.get_file().get_basename())
		field_pose = preload("res://scripts/character/field_pose.gd").new()
		_skeleton.add_child(field_pose)
		if model_path.ends_with("/solis_customer.glb"):
			field_pose.hand_scale = 0.69
		if model_path.ends_with("_field.glb") and not _model_root.find_child("WilhelmHelmet", true, false):
			var helmet := preload("res://cinematics/opening/environment/m1_helmet_1968.glb").instantiate() as Node3D
			var attachment := BoneAttachment3D.new()
			attachment.bone_name = "Head"
			_skeleton.add_child(attachment)
			attachment.add_child(helmet)
			helmet.position = Vector3(0,0.155,-0.045)
			helmet.scale = Vector3.ONE * 1.08
	elif _facial_ctrl and _head_mesh:
		_facial_ctrl.call("bind", _head_mesh, _skeleton)
	play_animation("Idle")


func _find_node_of_type(node: Node, target_type: Variant) -> Node:
	if is_instance_of(node, target_type):
		return node
	for child in node.get_children():
		var found := _find_node_of_type(child, target_type)
		if found:
			return found
	return null


func _index_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var m: MeshInstance3D = node
		if m.name.contains("HeadMesh") or m.name.contains("BodyMesh") or m.get_blend_shape_count() > 0:
			if _head_mesh == null or m.get_blend_shape_count() > _head_mesh.get_blend_shape_count():
				_head_mesh = m
		if m.name.contains("Glasses"):
			_glasses_nodes.append(m)
	for child in node.get_children():
		_index_meshes(child)


func set_air_pose(air: float, impact: float) -> void:
	if field_pose:
		field_pose.jump = air
		field_pose.landing = impact


func set_seated(seated: bool, drop := 0.44, duration := 0.0, offset := Vector3.ZERO) -> void:
	if not _skeleton or not model_path.begins_with("res://assets/kits/cast/"):
		return
	if not _seat and not seated:
		return
	if not _seat:
		_seat = preload("res://scripts/character/modular_seat.gd").new()
		_seat.active = false
		_skeleton.add_child(_seat)
	if _seat_transition and _seat_transition.is_valid():
		_seat_transition.kill()
	if seated:
		_seat.seat_drop = drop
		_seat.field_pose = field_pose
	var height := -drop if seated else 0.0
	var weight := 1.0 if seated else 0.0
	if duration <= 0:
		_seat.active = seated
		_seat.influence = weight
		_model_root.position = Vector3.UP * height
		return
	if not _seat.active:
		_seat.influence = 0.0
	_seat.active = true
	# The capsule switches to the validated seat or exit immediately. Let the
	# visible body travel the remaining distance as the knees bend or extend.
	_model_root.position += offset.limit_length(0.85)
	_seat_transition = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_seat_transition.tween_property(_seat,"influence",weight,duration)
	_seat_transition.tween_property(_model_root,"position",Vector3.UP * height,duration)
	if not seated:
		_seat_transition.chain().tween_property(_seat,"active",false,0.0)


func play_animation(anim_name: String, blend_sec: float = 0.18, speed_scale: float = 1.0) -> void:
	if not _anim_player:
		return
	var target := anim_name
	if model_path.begins_with("res://assets/kits/cast/") or model_path.begins_with("res://assets/village/"):
		match target:
			"Idle":
				if model_path.get_file() in ["wilhelm.glb", "wilhelm_field.glb"]:
					target = "Idle_Neutral"
			"FastWalk": target = "Walk"
			"Jog": target = "Run"
			"Sprint": target = "Sprint" if model_path.ends_with("_field.glb") else "Run"
			"WalkBackward": target = "Run_Back"
			"StrafeLeft": target = "Run_Left"
			"StrafeRight": target = "Run_Right"
			"Converse", "NodListen": target = "Idle_Neutral"
			"OpenPalmExplain", "DoorOpen": target = "Interact"
	if not _anim_player.has_animation(target):
		if target in ["FastWalk", "Jog"] and _anim_player.has_animation("Walk"):
			target = "Walk"
		elif target in ["CrouchIdle", "CrouchWalk", "JumpTakeoff", "JumpAir", "Land"] and _anim_player.has_animation("Idle"):
			target = "Idle"
		elif _anim_player.has_animation("Idle"):
			target = "Idle"
		else:
			return
	if field_pose:
		field_pose.clip_assist = 0.55 if target in ["JumpTakeoff", "JumpAir", "Land"] else 1.0
	_anim_player.speed_scale = clampf(speed_scale, 0.35, 2.2)
	if _current_anim == target and _anim_player.is_playing():
		return
	_current_anim = target
	_anim_player.play(target, blend_sec)


func get_animation_names() -> PackedStringArray:
	if not _anim_player:
		return PackedStringArray()
	return _anim_player.get_animation_list()


func get_bone_count() -> int:
	return _skeleton.get_bone_count() if _skeleton else 0


func get_blend_shape_names() -> PackedStringArray:
	var out := PackedStringArray()
	if not _head_mesh:
		return out
	for i in range(_head_mesh.get_blend_shape_count()):
		out.append(_head_mesh.mesh.get_blend_shape_name(i))
	return out


func set_expression(expr: String) -> void:
	if _facial_ctrl:
		_facial_ctrl.call("set_expression", expr)


func begin_speech(spoken_text: String, duration_sec: float = 2.5) -> void:
	if _facial_ctrl:
		_facial_ctrl.call("begin_speech", spoken_text, duration_sec)


func begin_recording(cues: Array, serial: int) -> void:
	if _facial_ctrl:
		_facial_ctrl.call("begin_recording", cues, serial)


func set_speaking(active: bool) -> void:
	if not active and _facial_ctrl:
		_facial_ctrl.call("stop_speech")


func set_gaze_target(target_node: Node3D) -> void:
	if _facial_ctrl:
		_facial_ctrl.set("gaze_target", target_node)


func set_glasses_visible(vis: bool) -> void:
	_glasses_requested=vis
	if model_path.ends_with("/wilhelm.glb") and _facial_ctrl._skin and _facial_ctrl._skin.shader == preload("res://scripts/character/portrait_skin.gdshader"):
		_facial_ctrl._skin.set_shader_parameter("glasses", vis)
	for g in _glasses_nodes:
		if is_instance_valid(g):
			g.visible = vis


# Preview snapshots preserve authored overlays as well as the base clip.
const PREVIEW_FIELDS:=["gesture","amount","nod","stoop","crouch","pickup","brace","lift","jump","landing","fall","swing","collapse","faint","sleeping","squeeze","alertness","contact_point","contact_side","contact_weight","breath_time","impact_collapse","impact_lean","impact_direction"]
func capture_pose() -> Dictionary:
	var pose := {"animation": _current_anim, "glasses": [], "expression": _facial_ctrl.get("_target_expr").duplicate(),"gaze":_facial_ctrl.gaze_target,"lids":_facial_ctrl.closed_lids}
	if field_pose:
		pose["overlay"]={}
		for key in PREVIEW_FIELDS: pose.overlay[key]=field_pose.get(key)
	if _model_root: pose["model_position"]=_model_root.position
	if _seat: pose["seat"]=[_seat.active,_seat.influence,_seat.seat_drop]
	pose["shader_glasses"]=_glasses_requested
	for glasses in _glasses_nodes:
		pose.glasses.append(glasses.visible)
	if _anim_player:
		pose["time"] = _anim_player.current_animation_position
		pose["speed"] = _anim_player.speed_scale
		pose["playing"] = _anim_player.is_playing()
	return pose


func restore_pose(pose: Dictionary) -> void:
	set_speaking(false)
	_facial_ctrl.set("_target_expr", pose.expression)
	_facial_ctrl.closed_lids=float(pose.get("lids",0))
	var gaze:Variant=pose.get("gaze")
	set_gaze_target(gaze if is_instance_valid(gaze) else null)
	if pose.has("shader_glasses"): set_glasses_visible(bool(pose.shader_glasses))
	if field_pose:
		for key in pose.get("overlay",{}): field_pose.set(key,pose.overlay[key])
	if _seat_transition and _seat_transition.is_valid(): _seat_transition.kill()
	if pose.has("seat"):
		set_seated(bool(pose.seat[0]),float(pose.seat[2]))
		if _seat:
			_seat.active=bool(pose.seat[0])
			_seat.influence=float(pose.seat[1])
			_seat.seat_drop=float(pose.seat[2])
	elif _seat:
		_seat.active=false
		_seat.influence=0
	if _model_root and pose.has("model_position"): _model_root.position=pose.model_position
	for i in range(_glasses_nodes.size()):
		_glasses_nodes[i].visible = pose.glasses[i]
	if _anim_player:
		_anim_player.stop()
		_current_anim = ""
		if not pose.animation.is_empty():
			play_animation(pose.animation, 0.0, pose.speed)
			_anim_player.seek(pose.time, true)
			if not pose.playing:
				_anim_player.pause()


var weapon_socket: BoneAttachment3D
var weapon_mesh: Node3D
var muzzle_flash: OmniLight3D

func equip_weapon_mesh(spec: Dictionary) -> void:
	clear_weapon_mesh()
	var path := str(spec.get("mesh",""))
	if not _skeleton or path.is_empty() or not ResourceLoader.exists(path):
		return
	weapon_socket = BoneAttachment3D.new()
	weapon_socket.bone_name = "Wrist.R"
	_skeleton.add_child(weapon_socket)
	var packed: PackedScene = load(path)
	weapon_mesh = packed.instantiate() as Node3D
	weapon_socket.add_child(weapon_mesh)
	var offset: Array = spec.get("grip_offset",[0,0,0])
	var rot: Array = spec.get("grip_rot_deg",[0,0,0])
	weapon_mesh.position = Vector3(offset[0],offset[1],offset[2])
	weapon_mesh.rotation_degrees = Vector3(rot[0],rot[1],rot[2])
	if field_pose: field_pose.equipped_spec = spec
	if spec.get("kind") in ["firearm","launcher"]:
		muzzle_flash = OmniLight3D.new()
		muzzle_flash.position = Vector3(0,.085,-float(spec.length)*.90)
		muzzle_flash.light_color = Color(1,.77,.42)
		muzzle_flash.light_energy = .7
		muzzle_flash.omni_range = 1.4
		muzzle_flash.hide()
		weapon_mesh.add_child(muzzle_flash)

func clear_weapon_mesh() -> void:
	if is_instance_valid(weapon_socket):
		weapon_socket.get_parent().remove_child(weapon_socket)
		weapon_socket.queue_free()
	weapon_socket = null
	weapon_mesh = null
	muzzle_flash = null
	if field_pose: field_pose.equipped_spec = {}

func combat_contact_point(joint: String, pose: Dictionary, weapon: Dictionary) -> Vector3:
	if not _skeleton:
		return global_position+Vector3.UP*1.2-global_basis.z*.6
	var id := _skeleton.find_bone(joint)
	var target: Vector3 = pose.joints.get(joint,Vector3.ZERO)
	if joint.begins_with("Wrist"):
		target += _skeleton.get_bone_global_pose(_skeleton.find_bone("Chest")).origin
	var wrist := _skeleton.get_bone_global_pose(id).origin
	# Limit the contact proxy to the same solved anatomical reach as the IK.
	var upper := _skeleton.find_bone(("UpperArm" if joint.begins_with("Wrist") else "UpperLeg")+joint.right(2))
	var lower := _skeleton.find_bone(("LowerArm" if joint.begins_with("Wrist") else "LowerLeg")+joint.right(2))
	var root := _skeleton.get_bone_global_pose(upper).origin
	var mid := _skeleton.get_bone_global_pose(lower).origin
	var reach := root.distance_to(mid)+mid.distance_to(wrist)
	target = root+(target-root).limit_length(reach*.98)
	if joint.begins_with("Wrist") and weapon.get("kind") == "melee":
		target += (target-root).normalized()*float(weapon.get("length",.2))*.72
	return _skeleton.to_global(target)
