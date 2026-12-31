extends Node
## Data-driven in-engine Cinematic Director supporting shot sequences, blocking,
## expressions, voice/subtitles, lighting/audio cues, skip, and deterministic state restoration.

signal sequence_started(sequence_id: String)
signal beat_changed(sequence_id: String, beat_id: String, beat_data: Dictionary)
signal sequence_finished(sequence_id: String, skipped: bool)
signal lighting_preset_requested(preset_name: String)
signal cinematic_event_triggered(event_name: String)
signal title_card_requested(title_text: String, subtitle_text: String, duration_sec: float)

var is_playing: bool = false
var current_sequence_id: String = ""
var current_sequence: Dictionary = {}
var current_beat_index: int = -1
var _beat_elapsed: float = 0.0
var _beat_duration: float = 0.0

var _cinematic_camera: Camera3D = null
var _actor_registry: Dictionary = {}
var _camera_start_pos: Vector3 = Vector3.ZERO
var _camera_end_pos: Vector3 = Vector3.ZERO
var _camera_look_at: Vector3 = Vector3.ZERO
var _preview: Dictionary = {}
var _lighting := "golden_hour_viewpoint"
var _last_sequence_path: String = ""


func register_actor(actor_id: String, node: Node3D) -> void:
	_actor_registry[actor_id] = node


func unregister_actor(actor_id: String) -> void:
	_actor_registry.erase(actor_id)


func set_cinematic_camera(cam: Camera3D) -> void:
	_cinematic_camera = cam


func play_sequence_from_file(path: String) -> bool:
	if is_playing: return false
	if not FileAccess.file_exists(path):
		push_error("Cinematic sequence file not found: %s" % path)
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid cinematic JSON: %s" % path)
		return false
	_last_sequence_path = path
	return play_sequence(parsed)


func replay_last_sequence() -> bool:
	if _last_sequence_path.is_empty():
		return false
	if is_playing:
		return false
	begin_preview()
	if play_sequence_from_file(_last_sequence_path):
		return true
	restore_preview()
	return false


func play_sequence(seq_data: Dictionary) -> bool:
	if is_playing: return false
	var beats: Array = seq_data.get("beats", [])
	if beats.is_empty():
		return false
	current_sequence = seq_data
	current_sequence_id = str(seq_data.get("sequence_id", "unnamed_sequence"))
	current_beat_index = -1
	is_playing = true
	GameState.set_mode(GameState.PlayerMode.CINEMATIC)
	if _cinematic_camera:
		_cinematic_camera.current = true
	sequence_started.emit(current_sequence_id)
	_advance_beat()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if is_playing and not get_tree().paused and event.is_action_pressed("cinematic_skip"):
		get_viewport().set_input_as_handled()
		skip_sequence()


func _process(delta: float) -> void:
	if not is_playing:
		return

	_beat_elapsed += delta
	_update_camera_motion()

	if _beat_elapsed >= _beat_duration:
		_advance_beat()


func _advance_beat() -> void:
	var beats: Array = current_sequence.get("beats", [])
	current_beat_index += 1
	if current_beat_index >= beats.size():
		_finish_sequence(false)
		return

	var beat: Dictionary = beats[current_beat_index]
	_beat_elapsed = 0.0
	_beat_duration = float(beat.get("duration", 3.0))

	# Lighting, scripted events, title cards & audio cues
	var lighting := str(beat.get("lighting_preset", ""))
	if not lighting.is_empty():
		_set_lighting(lighting)
	var evt := str(beat.get("event_trigger", ""))
	if not evt.is_empty():
		cinematic_event_triggered.emit(evt)
	if beat.has("title_card") and beat["title_card"] is Dictionary:
		var tc: Dictionary = beat["title_card"]
		title_card_requested.emit(str(tc.get("title", "")), str(tc.get("subtitle", "")), _beat_duration)
	if beat.has("music_cue"):
		AudioManager.play_music(str(beat["music_cue"]))
	if beat.has("ambience_cue"):
		AudioManager.play_ambience(str(beat["ambience_cue"]))

	# Camera setup
	_apply_camera_beat(beat.get("camera", {}))

	# Actor blocking, animation, and facial expression
	for actor_cmd in beat.get("actors", []):
		_apply_actor_command(actor_cmd)

	# Dialogue, subtitles & automatic phoneme/viseme lip-sync + whole-body gesture
	for aid in _actor_registry.keys():
		var a: Node3D = _actor_registry[aid]
		if is_instance_valid(a) and a.has_method("set_speaking"):
			a.call("set_speaking", false)

	var dlg_id := str(beat.get("dialogue_id", ""))
	if not dlg_id.is_empty():
		var line := DialogueManager.get_line(dlg_id)
		var speaker_id := str(line.get("character_id", ""))
		var est := DialogueManager.play_line(dlg_id, _actor_registry.get(speaker_id))
		_beat_duration = maxf(_beat_duration, est)
		if _actor_registry.has(speaker_id):
			var spk: Node3D = _actor_registry[speaker_id]
			if is_instance_valid(spk):
				if not spk.has_method("begin_speech") and spk.has_method("set_speaking"):
					spk.call("set_speaking", true)
				if spk.has_method("set_expression"):
					spk.call("set_expression", str(line.get("facial_expression", "neutral")))
				var gesture_anim := _map_gesture_to_anim(str(line.get("gesture", "")))
				if not gesture_anim.is_empty() and spk.has_method("play_animation"):
					spk.call("play_animation", gesture_anim)
	else:
		DialogueManager.clear_subtitle()

	beat_changed.emit(current_sequence_id, str(beat.get("id", str(current_beat_index))), beat)


var _camera_end_focus: Vector3
var _camera_has_motion:=false


func _apply_camera_beat(cam_data: Dictionary) -> void:
	_camera_has_motion=false
	if not is_instance_valid(_cinematic_camera) or cam_data.is_empty():
		return
	_camera_has_motion=true
	_camera_start_pos = _vec3_from_array(cam_data.get("position", [0.0, 2.0, 5.0]))
	_camera_end_pos = _vec3_from_array(cam_data.get("end_position", cam_data.get("position", [0.0, 2.0, 5.0])))
	_camera_look_at = _vec3_from_array(cam_data.get("look_at", [0.0, 1.5, 0.0]))
	_camera_end_focus = _vec3_from_array(cam_data.get("end_look_at", cam_data.get("look_at", [0,1.5,0])))
	_cinematic_camera.fov = float(cam_data.get("fov", 45.0))
	_cinematic_camera.global_position = _camera_start_pos
	if _camera_start_pos.distance_to(_camera_look_at) > 0.01:
		_cinematic_camera.look_at(_camera_look_at, Vector3.UP)


func _update_camera_motion() -> void:
	if not _camera_has_motion or not is_instance_valid(_cinematic_camera) or not _cinematic_camera.is_inside_tree() or _beat_duration <= 0.001:
		return
	var t := clampf(_beat_elapsed / _beat_duration, 0.0, 1.0)
	var smooth_t := t * t * (3.0 - 2.0 * t)
	var pos := _camera_start_pos.lerp(_camera_end_pos, smooth_t)
	var shake := AccessibilityManager.get_effective_camera_shake() * 0.012
	if shake > 0.0:
		pos.x += sin(_beat_elapsed * 2.1) * shake
		pos.y += cos(_beat_elapsed * 1.7) * shake
	_cinematic_camera.global_position = pos
	var focus := _camera_look_at.lerp(_camera_end_focus, smooth_t)
	if pos.distance_to(focus) > 0.01:
		_cinematic_camera.look_at(focus, Vector3.UP)


func _apply_actor_command(cmd: Dictionary) -> void:
	var actor_id := str(cmd.get("actor_id", ""))
	if not _actor_registry.has(actor_id):
		return
	var node: Node3D = _actor_registry[actor_id]
	if not is_instance_valid(node):
		return
	if cmd.has("position"):
		node.global_position = _vec3_from_array(cmd["position"])
	if cmd.has("rotation_y_deg"):
		node.rotation_degrees.y = float(cmd["rotation_y_deg"])
	if cmd.has("visible"):
		node.visible = bool(cmd["visible"])
	if cmd.has("animation") and node.has_method("play_animation"):
		node.call("play_animation", str(cmd["animation"]))
	if cmd.has("expression") and node.has_method("set_expression"):
		node.call("set_expression", str(cmd["expression"]))
	if cmd.has("gaze_at") and node.has_method("set_gaze_target"):
		node.call("set_gaze_target", _actor_registry.get(str(cmd.gaze_at)))
	if cmd.has("glasses") and node.has_method("set_glasses_visible"):
		node.call("set_glasses_visible", bool(cmd["glasses"]))


func skip_sequence() -> void:
	if not is_playing:
		return
	_finish_sequence(true)


func _set_lighting(preset: String) -> void:
	_lighting = preset
	lighting_preset_requested.emit(preset)


func begin_preview() -> void:
	if is_previewing() or is_playing: return
	var actors := {}
	for actor in _actor_registry.values():
		if is_instance_valid(actor):
			actors[actor] = {"transform": actor.transform, "visible": actor.visible}
			if actor.has_method("capture_pose"):
				actors[actor]["pose"] = actor.capture_pose()
	_preview = {"actors": actors,"lighting":_lighting,"mix":AudioManager.snapshot_preview_mix(),"mode":GameState.player_mode,
		"health": HealthSystem.serialize(), "game": GameState.serialize(), "mission":MissionManager.serialize(), "weather":TimeWeatherManager.snapshot(), "path": _last_sequence_path}


func is_previewing() -> bool:
	return not _preview.is_empty()


func restore_preview() -> void:
	if _preview.is_empty():
		return
	for actor in _preview.actors:
		if is_instance_valid(actor):
			var saved: Dictionary = _preview.actors[actor]
			actor.transform = saved.transform
			actor.visible = saved.visible
			if saved.has("pose"):
				actor.restore_pose(saved.pose)
	_set_lighting(_preview.lighting)
	_last_sequence_path = _preview.path
	AudioManager.stop_voice()
	AudioManager.restore_preview_mix(_preview.mix)
	GameState.deserialize(_preview.game)
	HealthSystem.deserialize(_preview.health)
	MissionManager.deserialize(_preview.mission)
	TimeWeatherManager.restore_snapshot(_preview.weather)
	GameState.set_mode(_preview.mode)
	_preview.clear()


func _finish_sequence(skipped: bool) -> void:
	is_playing = false
	DialogueManager.clear_subtitle()
	if not _preview.is_empty():
		var preview_id := current_sequence_id
		current_sequence_id = ""
		restore_preview()
		sequence_finished.emit(preview_id, skipped)
		return
	var end_state: Dictionary = current_sequence.get("end_state", {})
	if end_state.has("lighting_preset"):
		_set_lighting(str(end_state["lighting_preset"]))
	if end_state.has("music_cue"):
		AudioManager.play_music(str(end_state["music_cue"]))
	if end_state.has("ambience_cue"):
		AudioManager.play_ambience(str(end_state["ambience_cue"]))
	for actor_cmd in end_state.get("actors", []):
		_apply_actor_command(actor_cmd)
	for flag_key in end_state.get("flags", {}).keys():
		GameState.set_flag(str(flag_key), end_state["flags"][flag_key])

	var next_mode := str(end_state.get("player_mode", "ON_FOOT"))
	if next_mode == "ON_FOOT":
		GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	elif next_mode == "IN_VEHICLE":
		GameState.set_mode(GameState.PlayerMode.IN_VEHICLE)
	elif next_mode == "MENU":
		GameState.set_mode(GameState.PlayerMode.MENU)

	var finished_id := current_sequence_id
	current_sequence_id = ""
	sequence_finished.emit(finished_id, skipped)


func _map_gesture_to_anim(gesture: String) -> String:
	match gesture:
		"wave_welcome": return "Wave"
		"adjust_glasses": return "AdjustGlasses"
		"hug_friend": return "Hug"
		"awaken_steady": return "BreathingDistress"
		"seated_listen": return "SitListen"
		"seated_converse", "seated_gesture_open": return "SitLeanIn"
		"seated_nod": return "SitListen"
		"converse_open": return "ConverseOpen"
		"converse_nod", "converse_relaxed": return "ConverseEmphatic"
		"point_street", "point_harbor", "point_truck": return "PointDirection"
		"reach_forward": return "HandOnHeart"
		"inspect_photo", "inspect_card", "look_bay": return "FoldArmsThoughtful"
		"open_door": return "ConverseOpen"
		_: return ""


func _vec3_from_array(arr: Variant) -> Vector3:
	if typeof(arr) == TYPE_ARRAY and arr.size() >= 3:
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3.ZERO

## A scene exit must never apply a cinematic's end-state or advance missions.
func abort_for_scene_change() -> void:
	is_playing = false
	current_sequence_id = ""
	current_sequence.clear()
	current_beat_index = -1
	_preview.clear()
	_actor_registry.clear()
	_cinematic_camera = null
	_last_sequence_path = ""
	DialogueManager.clear_subtitle()
