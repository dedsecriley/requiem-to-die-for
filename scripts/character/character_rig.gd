extends Node3D
## Reusable rigged 3D character wrapper controlling AnimationPlayer, velocity-synced
## playback speed, facial shape keys, glasses accessory visibility, and subtle lip-sync.

@export var character_id: String = "char_wilhelm"
@export var model_path: String = ""

var _model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _head_mesh: MeshInstance3D = null
var _glasses_nodes: Array[Node3D] = []
var _current_anim: String = ""
var _speaking: bool = false
var _lip_time: float = 0.0


func _ready() -> void:
	if not model_path.is_empty():
		load_model(model_path)
	CinematicDirector.register_actor(character_id, self)


func _exit_tree() -> void:
	CinematicDirector.unregister_actor(character_id)


func load_model(path: String) -> void:
	model_path = path
	if _model_root and is_instance_valid(_model_root):
		_model_root.queue_free()
	if not ResourceLoader.exists(path):
		return
	var packed: PackedScene = load(path)
	if not packed:
		return
	_model_root = packed.instantiate()
	add_child(_model_root)
	_anim_player = _find_animation_player(_model_root)
	_glasses_nodes.clear()
	_head_mesh = null
	_index_meshes(_model_root)
	play_animation("Idle")


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _index_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var m: MeshInstance3D = node
		if m.name.contains("HeadMesh") or m.name.contains("BodyMesh"):
			if _head_mesh == null or m.get_blend_shape_count() > 0:
				_head_mesh = m
		elif m.name.contains("Glasses"):
			_glasses_nodes.append(m)
	for child in node.get_children():
		_index_meshes(child)


func play_animation(anim_name: String, blend_sec: float = 0.18, speed_scale: float = 1.0) -> void:
	if not _anim_player:
		return
	var target := anim_name
	if not _anim_player.has_animation(target):
		if target in ["FastWalk", "Jog"] and _anim_player.has_animation("Walk"):
			target = "Walk"
		elif target in ["CrouchIdle", "CrouchWalk"] and _anim_player.has_animation("Idle"):
			target = "Idle"
		elif target in ["JumpTakeoff", "JumpAir", "Land"] and _anim_player.has_animation("Idle"):
			target = "Idle"
		elif _anim_player.has_animation("Idle"):
			target = "Idle"
		else:
			return
	_anim_player.speed_scale = clampf(speed_scale, 0.35, 2.2)
	if _current_anim == target and _anim_player.is_playing():
		return
	_current_anim = target
	_anim_player.play(target, blend_sec)


func get_animation_names() -> PackedStringArray:
	if not _anim_player:
		return PackedStringArray()
	return _anim_player.get_animation_list()


func set_expression(expr: String) -> void:
	if not _head_mesh:
		return
	for shape_name in ["Smile", "Frown", "MouthOpen", "Blink", "Distressed"]:
		var idx := _head_mesh.find_blend_shape_by_name(shape_name)
		if idx != -1:
			_head_mesh.set_blend_shape_value(idx, 0.0)

	match expr:
		"smile_gentle", "smile_warm", "smile_genuine", "grin_warm", "slight_wry_smile":
			_set_bs("Smile", 0.75)
		"distressed", "recovery_breath":
			_set_bs("Distressed", 0.85)
			_set_bs("Frown", 0.4)
		"serious_open", "determined_calm", "thoughtful":
			_set_bs("Frown", 0.25)


func _set_bs(shape_name: String, val: float) -> void:
	if not _head_mesh:
		return
	var idx := _head_mesh.find_blend_shape_by_name(shape_name)
	if idx != -1:
		_head_mesh.set_blend_shape_value(idx, val)


func set_glasses_visible(vis: bool) -> void:
	for g in _glasses_nodes:
		if is_instance_valid(g):
			g.visible = vis


func set_speaking(active: bool) -> void:
	_speaking = active
	if not active:
		_set_bs("MouthOpen", 0.0)


func _process(delta: float) -> void:
	if _speaking and _head_mesh:
		_lip_time += delta * 14.0
		var v := clampf(0.25 + 0.55 * absf(sin(_lip_time)), 0.0, 0.85)
		_set_bs("MouthOpen", v)
