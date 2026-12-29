extends Node
## FACS-inspired Facial Expression, Natural Blinking, Conversational Eye Gaze,
## and Phoneme/Viseme-Timed Lip Synchronization Controller.

const EXPRESSION_PROFILES := {
	"neutral": {"Smile": 0.0, "Frown": 0.0, "BrowUp": 0.0, "BrowFurrow": 0.0, "CheekRaise": 0.0, "Distressed": 0.0},
	"calm_polite": {"Smile": 0.18, "CheekRaise": 0.10},
	"smile_gentle": {"Smile": 0.55, "CheekRaise": 0.32},
	"smile_warm": {"Smile": 0.72, "CheekRaise": 0.45, "BrowUp": 0.12},
	"smile_genuine": {"Smile": 0.80, "CheekRaise": 0.55},
	"grin_warm": {"Smile": 0.85, "CheekRaise": 0.60, "BrowUp": 0.18},
	"slight_wry_smile": {"Smile": 0.35, "BrowUp": 0.15},
	"subtle_amusement": {"Smile": 0.42, "CheekRaise": 0.25},
	"thoughtful": {"BrowFurrow": 0.25, "Frown": 0.15},
	"reflective": {"BrowFurrow": 0.20, "Frown": 0.18},
	"serious_open": {"BrowFurrow": 0.32, "Frown": 0.20},
	"determined_calm": {"BrowFurrow": 0.28, "Smile": 0.08},
	"concern": {"BrowUp": 0.35, "BrowFurrow": 0.45, "Frown": 0.25},
	"asleep": {"Blink_L": 1.0, "Blink_R": 1.0},
	"fatigue": {"BrowFurrow": 0.22, "Frown": 0.22, "Blink_L": 0.22, "Blink_R": 0.22},
	"sadness": {"BrowUp": 0.30, "BrowFurrow": 0.35, "Frown": 0.48},
	"fear": {"BrowUp": 0.65, "BrowFurrow": 0.40, "Distressed": 0.55},
	"distressed": {"BrowFurrow": 0.65, "Frown": 0.45, "Distressed": 0.85},
	"recovery_breath": {"BrowFurrow": 0.40, "Distressed": 0.55, "JawOpen": 0.18},
	"relief": {"Smile": 0.30, "BrowUp": 0.15, "CheekRaise": 0.15},
}

const ALL_SHAPES := [
	"Smile", "Frown", "MouthOpen", "Blink", "Distressed",
	"Blink_L", "Blink_R", "BrowUp", "BrowFurrow", "CheekRaise",
	"Viseme_Closed", "Viseme_AA", "Viseme_EE", "Viseme_OO", "Viseme_FV", "JawOpen",
]

var head_mesh: MeshInstance3D = null
var skeleton: Skeleton3D = null
var gaze_target: Node3D = null
var _gaze := Vector2.ZERO
var _eyes := {}
var _cornea: ShaderMaterial
var _skin: ShaderMaterial

var _current_weights: Dictionary = {}
var _target_expr: Dictionary = {}
var closed_lids := 0.0
var _blink_timer: float = 3.2
var _blink_phase: float = 0.0
var _blinking: bool = false

# Rhubarb shapes mapped to the Solís rig's lip target, weight and jaw opening.
const MOUTH_SHAPES := {
	"X": ["Viseme_Closed", 0.0, 0.0],
	"A": ["Viseme_Closed", 0.85, 0.0],
	"B": ["Viseme_EE", 0.45, 0.12],
	"C": ["Viseme_EE", 0.72, 0.34],
	"D": ["Viseme_AA", 0.80, 0.65],
	"E": ["Viseme_OO", 0.54, 0.46],
	"F": ["Viseme_OO", 0.86, 0.19],
	"G": ["Viseme_FV", 0.82, 0.08],
	"H": ["Viseme_AA", 0.38, 0.31],
}
var _recording := -1
var _cues: Array = []
var _speaking: bool = false
var _speech_elapsed: float = 0.0
var _speech_duration: float = 1.0
var _viseme_track: Array[Dictionary] = []


var _mouth: MeshInstance3D
var _features := {}
var _feature_centers := {}


func bind_modular(skel: Skeleton3D, model: String) -> void:
	_eyes.clear()
	_mouth = null
	skeleton = skel
	head_mesh = null
	_cornea = null
	_skin = null
	if not model.begins_with("solis_") and model not in ["driver", "wilhelm", "wilhelm_field", "mateo", "elena", "attendant"]:
		return
	_features.clear()
	_feature_centers.clear()
	var face := skeleton.find_children("*Head*", "MeshInstance3D", true, false).front() as MeshInstance3D
	if face.find_blend_shape_by_name("Viseme_AA") >= 0:
		bind(face, skel)
		return
	var anchor := BoneAttachment3D.new()
	anchor.bone_name = "Head"
	skeleton.add_child(anchor)
	var bind_pose := face.skin.get_bind_pose(skeleton.find_bone("Head"))
	for surface in face.mesh.get_surface_count():
		var mat := face.mesh.surface_get_material(surface)
		if not mat or mat.resource_name not in ["Eye","Eyebrows"]:
			continue
		var arrays := face.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var center := AABB(points[0],Vector3.ZERO)
		for pt in points:
			center = center.expand(pt)
		for i in points.size():
			points[i] -= center.get_center()
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		var feature := MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,mat)
		feature.mesh = mesh
		anchor.add_child(feature)
		feature.position = bind_pose * center.get_center()
		_features[mat.resource_name] = feature
		_feature_centers[mat.resource_name] = feature.position
		var hidden := StandardMaterial3D.new()
		hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hidden.albedo_color = Color.TRANSPARENT
		face.set_surface_override_material(surface,hidden)
	_mouth = MeshInstance3D.new()
	var lip := SphereMesh.new()
	lip.radius = 0.022
	lip.height = 0.044
	lip.radial_segments = 12
	lip.rings = 6
	_mouth.mesh = lip
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("442721")
	_mouth.material_override = material
	anchor.add_child(_mouth)
	_mouth.position = bind_pose * Vector3(0, 1.602, 0.158)
	_mouth.scale = Vector3(1, 0.10, 0.21)


func bind(mesh: MeshInstance3D, skel: Skeleton3D = null) -> void:
	_mouth = null
	head_mesh = mesh
	_cornea = null
	_skin = null
	for surface in mesh.mesh.get_surface_count():
		var material := mesh.mesh.surface_get_material(surface)
		if material and material.resource_name == "Cornea":
			_cornea = ShaderMaterial.new()
			_cornea.shader = preload("res://scripts/character/portrait_eye.gdshader")
			mesh.set_surface_override_material(surface, _cornea)
		elif material is StandardMaterial3D and material.resource_name.begins_with("Solis"):
			_skin = preload("res://scripts/character/solis_cast.gd").skin(material)
			mesh.set_surface_override_material(surface, _skin)
		elif material is StandardMaterial3D and material.resource_name == "Portrait":
			_skin = ShaderMaterial.new()
			_skin.shader = preload("res://scripts/character/portrait_skin.gdshader")
			_skin.set_shader_parameter("portrait", material.albedo_texture)
			_skin.set_shader_parameter("tint", material.albedo_color)
			mesh.set_surface_override_material(surface, _skin)
		elif material and material.resource_name == "MouthInterior":
			var interior := ShaderMaterial.new()
			interior.shader = preload("res://scripts/character/portrait_mouth.gdshader")
			mesh.set_surface_override_material(surface, interior)
		elif material and material.resource_name in ["SweptHair", "Locks"]:
			var hair := ShaderMaterial.new()
			hair.shader = preload("res://scripts/character/portrait_hair.gdshader")
			if material.resource_name == "Locks":
				hair.set_shader_parameter("hair_tint", material.albedo_color)
			mesh.set_surface_override_material(surface, hair)
	skeleton = skel
	_eyes.clear()
	if skeleton:
		for eye_name in ["Eye_L", "Eye_R"]:
			var index := skeleton.find_bone(eye_name)
			if index >= 0:
				_eyes[index] = skeleton.get_bone_pose_rotation(index)
	for s in ALL_SHAPES:
		_current_weights[s] = 0.0
	set_expression("neutral")


func set_expression(profile_name: String) -> void:
	var key := profile_name if EXPRESSION_PROFILES.has(profile_name) else "neutral"
	_target_expr = EXPRESSION_PROFILES[key].duplicate()


func begin_recording(cues: Array, serial: int) -> void:
	stop_speech()
	_cues = cues
	_recording = serial
	_speaking = true


func recorded_shape(seconds: float) -> Array:
	var index := _cues.bsearch_custom([seconds * 1000.0], func(a, b): return a[0] < b[0], false)
	return MOUTH_SHAPES[_cues[index - 1][1]] if index > 0 else MOUTH_SHAPES.X


func begin_speech(spoken_text: String, duration_sec: float = 2.5) -> void:
	stop_speech()
	_speech_elapsed = 0.0
	_speech_duration = maxf(duration_sec, 0.4)
	_speaking = true

	# Convert spoken text into coarticulated viseme frames synced across duration_sec
	var clean := spoken_text.to_lower()
	var n := maxi(clean.length(), 1)
	var step := _speech_duration / float(n)
	for i in range(n):
		var ch := clean.substr(i, 1)
		var v := "Viseme_Closed"
		var jaw := 0.0
		if ch in ["a", "e", "h"]:
			v = "Viseme_AA"
			jaw = 0.65
		elif ch in ["i", "y", "s", "t", "d", "n"]:
			v = "Viseme_EE"
			jaw = 0.28
		elif ch in ["o", "u", "w", "r"]:
			v = "Viseme_OO"
			jaw = 0.48
		elif ch in ["f", "v"]:
			v = "Viseme_FV"
			jaw = 0.18
		elif ch in ["m", "b", "p", " ", ".", ",", "?", "!"]:
			v = "Viseme_Closed"
			jaw = 0.0
		else:
			v = "Viseme_EE"
			jaw = 0.22
		_viseme_track.append({"t": float(i) * step, "viseme": v, "jaw": jaw})


func stop_speech() -> void:
	_recording = -1
	_cues = []
	_speaking = false
	_viseme_track.clear()


func get_active_viseme_weights() -> Dictionary:
	return {
		"Viseme_AA": float(_current_weights.get("Viseme_AA", 0.0)),
		"Viseme_EE": float(_current_weights.get("Viseme_EE", 0.0)),
		"Viseme_OO": float(_current_weights.get("Viseme_OO", 0.0)),
		"Viseme_FV": float(_current_weights.get("Viseme_FV", 0.0)),
		"Viseme_Closed": float(_current_weights.get("Viseme_Closed", 0.0)),
		"JawOpen": float(_current_weights.get("JawOpen", 0.0)),
	}


func _process(delta: float) -> void:
	if not is_instance_valid(head_mesh) and not is_instance_valid(_mouth):
		return

	_track_eyes(delta)
	# 1. Natural variable-interval blinking (2.6 - 5.8s)
	_blink_timer -= delta
	if _blink_timer <= 0.0 and not _blinking:
		_blinking = true
		_blink_phase = 0.0
		_blink_timer = randf_range(2.6, 5.8)

	var blink_val := 0.0
	if _blinking:
		_blink_phase += delta * 11.0
		blink_val = sin(clampf(_blink_phase, 0.0, PI))
		if _cornea:
			blink_val = minf(1.0, blink_val * 1.12)
		if _blink_phase >= PI:
			_blinking = false
			blink_val = 0.0

	blink_val = maxf(blink_val, closed_lids)
	if _features.has("Eye"):
		var eye: MeshInstance3D = _features.Eye
		eye.scale.y = maxf(0.08,1.0-blink_val)
		eye.position = _feature_centers.Eye + Vector3(_gaze.x*0.022,_gaze.y*0.018,0.001)
	if _features.has("Eyebrows"):
		var brow: MeshInstance3D = _features.Eyebrows
		var lift := float(_current_weights.get("BrowUp",0)) - float(_current_weights.get("BrowFurrow",0))
		brow.position = _feature_centers.Eyebrows + Vector3(0,lift*0.022,0.001)
	# 2. Sample audio-timed viseme track if speaking
	var vis_targets := {
		"Viseme_Closed": 0.0, "Viseme_AA": 0.0, "Viseme_EE": 0.0,
		"Viseme_OO": 0.0, "Viseme_FV": 0.0, "JawOpen": 0.0, "MouthOpen": 0.0,
	}
	if _recording >= 0:
		var seconds := AudioManager.voice_time(_recording)
		if seconds < 0:
			stop_speech()
		else:
			var shape := recorded_shape(seconds)
			vis_targets[shape[0]] = shape[1]
			vis_targets.JawOpen = shape[2]
			vis_targets.MouthOpen = shape[2] * 0.75
	elif _speaking and not _viseme_track.is_empty():
		_speech_elapsed += delta
		if _speech_elapsed >= _speech_duration:
			stop_speech()
		else:
			var idx := clampi(int((_speech_elapsed / _speech_duration) * float(_viseme_track.size())), 0, _viseme_track.size() - 1)
			var frame: Dictionary = _viseme_track[idx]
			var vkey := str(frame["viseme"])
			vis_targets[vkey] = 0.78
			vis_targets["JawOpen"] = float(frame["jaw"])
			vis_targets["MouthOpen"] = float(frame["jaw"]) * 0.75

	# 3. Smoothly blend all 16 FACS + Viseme blend shapes (never abrupt snapping!)
	for shape_name in ALL_SHAPES:
		var target := float(_target_expr.get(shape_name, 0.0))
		if shape_name in ["Blink", "Blink_L", "Blink_R"]:
			target = maxf(target, blink_val)
		elif vis_targets.has(shape_name):
			target = maxf(target, float(vis_targets[shape_name]))
		var blend_rate := 27.0 if vis_targets.has(shape_name) else 5.5
		if _cornea and shape_name.begins_with("Blink"):
			blend_rate = 36.0
		var cur := float(_current_weights.get(shape_name, 0.0))
		cur = lerpf(cur, target, clampf(blend_rate * delta, 0.0, 1.0))
		_current_weights[shape_name] = cur
		if is_instance_valid(_mouth):
			if shape_name == "JawOpen":
				_mouth.scale.y = 0.10 + cur * 0.48
				var smile := float(_current_weights.get("Smile",0))
				_mouth.scale.x = 1.0 + smile * 0.4 - float(_current_weights.get("Viseme_OO", 0.0)) * 0.4
				_mouth.rotation.z = smile * 0.12
			continue
		var bs_idx := head_mesh.find_blend_shape_by_name(shape_name)
		if bs_idx != -1:
			# Keep a narrow lid surface visible when the cornea retracts.
			var lid: bool = _skin != null and shape_name.begins_with("Blink")
			head_mesh.set_blend_shape_value(bs_idx, cur * 0.81 if lid else cur)
	var closure := Vector2(_current_weights.Blink_L, _current_weights.Blink_R)
	if _cornea:
		_cornea.set_shader_parameter("closure", closure)
	if _skin:
		_skin.set_shader_parameter("closure", closure)


func _track_eyes(delta: float) -> void:
	if not skeleton or (not is_instance_valid(gaze_target) and _gaze.is_zero_approx()):
		return
	var desired := Vector2.ZERO
	if is_instance_valid(gaze_target):
		var focus := gaze_target.global_position + Vector3.UP * 1.55
		var offset := skeleton.to_local(focus) - Vector3.UP * 1.55
		if _cornea:
			var head := skeleton.get_bone_global_pose(skeleton.find_bone("Head"))
			offset = head.affine_inverse() * skeleton.to_local(focus) - Vector3(0, 0.107, 0.10)
		if (_cornea or not _features.is_empty()) and offset.z > 0.01:
			desired.x = clampf(atan2(offset.x,offset.z),-0.32,0.32)
			desired.y = clampf(atan2(offset.y,Vector2(offset.x,offset.z).length()),-0.16,0.16)
		elif not _cornea and offset.z < -0.01:
			desired.x = clampf(atan2(-offset.x, -offset.z), -0.32, 0.32)
			desired.y = clampf(atan2(offset.y, Vector2(offset.x, offset.z).length()), -0.16, 0.16)
	_gaze = _gaze.move_toward(desired, delta * 2.8)
	if _cornea:
		_cornea.set_shader_parameter("gaze", Vector2(_gaze.x * 34.0, -_gaze.y * 31.0))
	for eye in _eyes:
		var rotation := Quaternion(Vector3.UP, _gaze.x) * Quaternion(Vector3.RIGHT, _gaze.y)
		skeleton.set_bone_pose_rotation(eye, rotation * _eyes[eye])
