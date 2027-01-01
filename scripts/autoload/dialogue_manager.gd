extends Node
## Loads structured dialogue resources and contextual ambient pools, driving subtitles and voice.

signal subtitle_shown(speaker_id: String, text: String, duration: float)
signal subtitle_cleared
signal dialogue_event_triggered(event_name: String)

var mouth_cues: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter_lipsync.json"))
var _lines: Dictionary = {}
var station_lines: Array = []
var quirks: Dictionary = {}
var _recent_speaker := ""
var _recent_count := 0
var _last_greeting := -100.0
var _ambient_pools: Dictionary = {}
var _pool_cooldowns: Dictionary = {}
var _last_ambient_id: Dictionary = {}
var _default_ambient_cooldown: float = 18.0


var mission_groups: Dictionary = {}

func _ready() -> void:
	load_dialogue_file("res://data/dialogue/mission_one_expansion.json")
	for line: Dictionary in _lines.values():
		var group: String = line.camera_ref
		if not mission_groups.has(group):
			mission_groups[group] = []
		mission_groups[group].append(line)
	load_dialogue_file("res://data/dialogue/chapter_one.json")
	load_dialogue_file("res://data/dialogue/mission_01/airport_preview.json")
	load_dialogue_file("res://data/dialogue/mission_01/opening_memory.json")
	load_dialogue_file("res://data/dialogue/mission_01/prologue.json")
	load_dialogue_file("res://data/dialogue/mission_01/epilogue.json")
	load_dialogue_file("res://data/dialogue/mission_02/prologue.json")
	load_dialogue_file("res://data/dialogue/mission_02/epilogue.json")
	GameState.state_restored.connect(_reset_greetings)
	GameState.mode_changed.connect(_reset_greetings)
	load_ambient_file("res://data/ambient_dialogue/puerto_solis_ambient.json")
	load_ambient_file("res://data/ambient_dialogue/city_voices.json")


func load_dialogue_file(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return 0
	var count := 0
	for line in parsed.get("lines", []):
		if typeof(line) == TYPE_DICTIONARY and line.has("dialogue_id"):
			_lines[str(line["dialogue_id"])] = line
			count += 1
	return count


func load_ambient_file(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return 0
	station_lines = parsed.get("station_lines",station_lines)
	quirks = parsed.get("quirks", quirks)
	_default_ambient_cooldown = float(parsed.get("default_cooldown_sec", 18.0))
	var count := 0
	for pool in parsed.get("pools", []):
		if typeof(pool) == TYPE_DICTIONARY and pool.has("pool_id"):
			_ambient_pools[str(pool["pool_id"])] = pool
			if pool.pool_id == "market_dona_rosa" or pool.pool_id.begins_with("city_"):
				for entry in pool.lines:
					for reply in [false, true]:
						var id := str(entry.dialogue_id) + ("_reply" if reply else "")
						var phrase := str(entry.wilhelm_reply if reply else entry.npc_line)
						_lines[id] = {
							"character_id": "char_wilhelm" if reply else pool.character_id,
							"spoken_text": phrase, "pause_duration": 0.25,
							"subtitle_text": ("Wilhelm: " if reply else str(pool.get("display_name", "Doña Rosa")) + ": ") + phrase,
							"audio_resource": "res://assets/audio/voice/chapter_01/%s.ogg" % id,
						}
			count += 1
	return count


func get_line(dialogue_id: String) -> Dictionary:
	return _lines.get(dialogue_id, {})


func has_line(dialogue_id: String) -> bool:
	return _lines.has(dialogue_id)


func get_loaded_line_count() -> int:
	return _lines.size()


func estimate_line_duration(line: Dictionary) -> float:
	var text := str(line.get("spoken_text", ""))
	var speed := maxf(float(line.get("delivery_speed", 1.0)), 0.5)
	var words := maxf(float(text.split(" ", false).size()), 3.0)
	var speech_sec := (words / 2.6) / speed
	var pause_sec := float(line.get("pause_duration", 0.4))
	return clampf(speech_sec + pause_sec, 1.8, 12.0)


func play_line(dialogue_id: String, speaker: Node = null) -> float:
	var line := get_line(dialogue_id)
	if line.is_empty():
		return 0.0
	var duration := estimate_line_duration(line)
	var audio_path := str(line.get("audio_resource", ""))
	var recorded := AudioManager.play_voice(audio_path)
	if recorded:
		duration = AudioManager.voice_length() + float(line.get("pause_duration", 0.4))
	else:
		AudioManager.stop_voice()
		AudioManager.speak_web_tts(
			str(line.get("character_id", "")),
			str(line.get("spoken_text", "")),
			float(line.get("delivery_speed", 1.0))
		)
	if speaker and speaker.has_method("begin_speech"):
		if recorded and mouth_cues.has(dialogue_id) and speaker.has_method("begin_recording"):
			speaker.call("begin_recording", mouth_cues[dialogue_id], AudioManager.voice_serial)
		else:
			speaker.call("begin_speech", line.spoken_text, duration - float(line.get("pause_duration", 0.4)))
	var subtitle := str(line.get("subtitle_text", line.get("spoken_text", "")))
	subtitle_shown.emit(str(line.get("character_id", "")), subtitle, duration)
	var evt := str(line.get("cinematic_event_trigger", "none"))
	if not evt.is_empty() and evt != "none":
		dialogue_event_triggered.emit(evt)
	return duration


func clear_subtitle() -> void:
	AudioManager.stop_voice()
	subtitle_cleared.emit()


func _reset_greetings(_mode: int = -1) -> void:
	_recent_speaker = ""
	_recent_count = 0


func neighbor_aside(npc_id: String, now: float) -> Dictionary:
	var key := "long_wait_" + npc_id
	if quirks.get("long_wait", false) and int(GameState.get_flag(key, 0)) >= 2 and not GameState.get_flag(key + "_said"):
		GameState.set_flag(key + "_said", true)
		_reset_greetings()
		return _ambient_pools["long_wait"]["lines"][0]
	if npc_id != _recent_speaker or now - _last_greeting > 12.0:
		_recent_count = 0
	_recent_speaker = npc_id
	_last_greeting = now
	_recent_count += 1
	if not npc_id.begins_with("npc_neighbor_") or _recent_count != 3:
		return {}
	if not quirks.get("familiar_hour", false) or GameState.get_flag("familiar_hour_" + npc_id):
		return {}
	GameState.set_flag("familiar_hour_" + npc_id, true)
	return _ambient_pools["familiar_hour"]["lines"][0]


func pick_ambient_exchange(pool_id: String, npc_id: String, now_sec: float = -1.0) -> Dictionary:
	if not _ambient_pools.has(pool_id):
		return {}
	var current_time := now_sec if now_sec >= 0.0 else Time.get_ticks_msec() / 1000.0
	var last_time := float(_pool_cooldowns.get(npc_id, -999.0))
	if current_time - last_time < _default_ambient_cooldown:
		return {}

	var pool: Dictionary = _ambient_pools[pool_id]
	var familiarity := GameState.get_familiarity(npc_id)
	var last_id := str(_last_ambient_id.get(npc_id, ""))
	var candidates: Array = []
	var total_weight: float = 0.0

	for entry in pool.get("lines", []):
		if int(entry.get("min_familiarity", 0)) > familiarity:
			continue
		if str(entry.get("dialogue_id", "")) == last_id and pool.get("lines", []).size() > 1:
			continue
		var w := maxf(float(entry.get("weight", 1.0)), 0.05)
		candidates.append({"entry": entry, "weight": w})
		total_weight += w

	if candidates.is_empty():
		return {}

	var roll := randf() * total_weight
	var acc := 0.0
	var chosen: Dictionary = candidates[0]["entry"]
	for c in candidates:
		acc += c["weight"]
		if roll <= acc:
			chosen = c["entry"]
			break

	_pool_cooldowns[npc_id] = current_time
	_last_ambient_id[npc_id] = str(chosen.get("dialogue_id", ""))
	GameState.increment_familiarity(npc_id)
	return chosen
