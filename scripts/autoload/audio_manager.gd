extends Node
## Centralized audio playback for music, ambience, SFX, and voice with safe peak limiting.

const PAUSE_MUSIC_PATH := "res://assets/audio/music/pause_sanctuary_cc0.mp3"
const RADIO_STATIONS: Array[Dictionary] = [
	{"id": "off", "name": "Radio Off", "path": ""},
	{"id": "solis_1976", "name": "Radio Puerto Solís 1976", "path": "res://assets/audio/music/puerto_solis_radio_1976.wav"},
	{"id": "bossa_fm", "name": "Radio Solís FM — Coastal Bossa", "path": "res://assets/audio/music/radio_bossa_1976_cc0.mp3"},
	{"id": "esperanza_folk", "name": "Radio Esperanza — Acoustic Folk", "path": "res://assets/audio/music/radio_folk_1976_cc0.mp3"},
	{"id": "puerto_lounge", "name": "Puerto AM — Evening Lounge", "path": "res://assets/audio/music/radio_lounge_1976_cc0.mp3"},
]

signal radio_station_changed(station_idx: int, station_name: String)

var _music_player: AudioStreamPlayer
var _pause_music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var voice_serial := 0
var _voice_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var _quiet_left := 0.0
var _normal_db := 0.0
var _duck_db := 0.0
var _music_level := -4.0
var _room_level := -6.0
var _pause_active := false
var _saved_music_db := -6.0
var _saved_ambience_db := -10.0
var current_radio_station: int = 0
var current_music_cue: String = ""
var current_ambience_cue: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.mode_changed.connect(_end_quiet)
	GameState.state_restored.connect(_end_quiet)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	_pause_music_player = AudioStreamPlayer.new()
	_pause_music_player.bus = "Music"
	_pause_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_music_player.finished.connect(func() -> void:
		if _pause_active and _pause_music_player.stream:
			_pause_music_player.play()
	)
	add_child(_pause_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = "Ambience"
	add_child(_ambience_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Dialogue"
	add_child(_voice_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "SFX"
	add_child(_sfx_player)


func enter_pause_music() -> void:
	if _pause_active or DisplayServer.get_name() == "headless":
		return
	_pause_active = true
	if _music_player and _music_player.playing:
		_saved_music_db = _music_player.volume_db
		_music_player.volume_db = -42.0
	if _ambience_player and _ambience_player.playing:
		_saved_ambience_db = _ambience_player.volume_db
		_ambience_player.volume_db = -36.0
	if ResourceLoader.exists(PAUSE_MUSIC_PATH):
		var stream: AudioStream = load(PAUSE_MUSIC_PATH)
		if stream:
			if stream is AudioStreamMP3:
				(stream as AudioStreamMP3).loop = true
			_pause_music_player.stream = stream
			_pause_music_player.volume_db = -26.0
			_pause_music_player.play()
			var tw := create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_pause_music_player, "volume_db", -11.0, 0.55)


func exit_pause_music() -> void:
	if not _pause_active:
		return
	_pause_active = false
	if _pause_music_player:
		_pause_music_player.stop()
		_pause_music_player.stream = null
	if _music_player and _music_player.playing:
		_music_player.volume_db = _saved_music_db
	if _ambience_player and _ambience_player.playing:
		_ambience_player.volume_db = _saved_ambience_db


func set_radio_station(idx: int) -> String:
	current_radio_station = posmod(idx, RADIO_STATIONS.size())
	var st: Dictionary = RADIO_STATIONS[current_radio_station]
	var path := str(st["path"])
	if path.is_empty():
		stop_music()
	else:
		play_music(path, -7.0)
	radio_station_changed.emit(current_radio_station, str(st["name"]))
	return str(st["name"])


func cycle_radio_station() -> String:
	return set_radio_station((current_radio_station + 1) % RADIO_STATIONS.size())


func get_radio_station_name() -> String:
	return str(RADIO_STATIONS[clampi(current_radio_station, 0, RADIO_STATIONS.size() - 1)]["name"])


func play_music(resource_path: String, fade_db: float = -4.0) -> void:
	if resource_path.is_empty() or resource_path == "none":
		stop_music()
		return
	if resource_path == current_music_cue and _music_player.playing:
		return
	current_music_cue = resource_path
	if ResourceLoader.exists(resource_path):
		var stream: AudioStream = load(resource_path)
		if stream:
			_music_player.stop()
			_music_player.stream = stream
			_music_player.volume_db = fade_db
			_music_player.play()


func stop_music() -> void:
	current_music_cue = ""
	if _music_player:
		_music_player.stop()
		_music_player.stream = null
	if _pause_music_player:
		_pause_active = false
		_pause_music_player.stop()
		_pause_music_player.stream = null


func try_quiet(roll: float) -> void:
	if not DialogueManager.quirks.get("missing_tide", false) or roll >= float(DialogueManager.quirks.get("quiet_chance", 0.12)):
		return
	if _quiet_left > 0 or not _ambience_player.playing or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
		return
	_normal_db = _ambience_player.volume_db
	_quiet_left = 4.0
	_ambience_player.volume_db = -70.0


func _end_quiet(_mode: int = -1) -> void:
	if _quiet_left > 0.0:
		_ambience_player.volume_db = _normal_db
		_quiet_left = 0.0


func _process(delta: float) -> void:
	if _quiet_left > 0.0:
		if delta >= _quiet_left:
			_end_quiet()
		else:
			_quiet_left -= delta
	if _pause_active:
		return
	var target := -4.0 if (_voice_player and _voice_player.playing and CinematicDirector.is_playing) else 0.0
	if _duck_db != target:
		_duck_db = move_toward(_duck_db, target, delta * (32.0 if target < 0.0 else 8.0))
		if _music_player and _music_player.playing:
			_music_player.volume_db = _music_level + _duck_db
		if _ambience_player and _ambience_player.playing:
			_ambience_player.volume_db = _room_level + _duck_db


func play_ambience(resource_path: String, volume_db: float = -6.0) -> void:
	_end_quiet()
	if resource_path.is_empty() or resource_path == "none":
		if _ambience_player:
			_ambience_player.stop()
			_ambience_player.stream = null
		current_ambience_cue = ""
		return
	if resource_path == current_ambience_cue and _ambience_player.playing:
		_ambience_player.volume_db = volume_db
		return
	current_ambience_cue = resource_path
	if ResourceLoader.exists(resource_path):
		var stream: AudioStream = load(resource_path)
		if stream:
			_ambience_player.stop()
			_ambience_player.stream = stream
			_ambience_player.volume_db = volume_db
			_ambience_player.play()


func play_voice(resource_path: String, volume_db: float = 0.0) -> bool:
	if resource_path.is_empty() or not ResourceLoader.exists(resource_path):
		return false
	var stream: AudioStream = load(resource_path)
	if not stream:
		return false
	voice_serial += 1
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.volume_db = volume_db
	_voice_player.play()
	return true


func voice_length() -> float:
	return _voice_player.stream.get_length() if _voice_player.stream else 0.0


func is_voice_playing() -> bool:
	return _voice_player.playing


func voice_time(serial: int) -> float:
	if serial != voice_serial or not _voice_player.playing:
		return -1.0
	return maxf(0.0, _voice_player.get_playback_position() + AudioServer.get_time_since_last_mix()
			- AudioServer.get_output_latency())


func stop_voice() -> void:
	voice_serial += 1
	if _voice_player:
		_voice_player.stop()
		_voice_player.stream = null
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (window.speechSynthesis) { window.speechSynthesis.cancel(); }")


func speak_web_tts(character_id: String, text: String, delivery_speed: float = 1.0) -> bool:
	if not OS.has_feature("web") or text.is_empty():
		return false
	var pitch := 1.0
	var rate := clampf(delivery_speed, 0.75, 1.2)
	match character_id:
		"char_wilhelm":
			pitch = 0.94
		"char_mateo":
			pitch = 1.04
		"char_elena", "char_receptionist", "char_shopkeeper_market":
			pitch = 1.18
		"char_taxi_driver", "char_shopkeeper_cafe":
			pitch = 0.86
		"char_memory_01":
			pitch = 0.82
	var vol := clampf(AccessibilityManager.dialogue_volume, 0.0, 1.0)
	var safe_text := text.replace("\\", "\\\\").replace("'", "\\'").replace("\n", " ")
	var js := (
		"if (window.speechSynthesis) {"
		+ "window.speechSynthesis.cancel();"
		+ "var u = new SpeechSynthesisUtterance('%s');" % safe_text
		+ "u.lang = 'en-US'; u.pitch = %.2f; u.rate = %.2f; u.volume = %.2f;" % [pitch, rate, vol]
		+ "window.speechSynthesis.speak(u);}"
	)
	JavaScriptBridge.eval(js)
	return true


func play_sfx(resource_path: String, is_sudden_sound: bool = false, base_db: float = -2.0) -> void:
	if resource_path.is_empty() or not ResourceLoader.exists(resource_path):
		return
	var stream: AudioStream = load(resource_path)
	if not stream:
		return
	var final_db := base_db
	if is_sudden_sound:
		var scale := AccessibilityManager.get_effective_sudden_noise()
		if scale <= 0.01:
			return
		final_db += linear_to_db(scale)
	_sfx_player.stop()
	_sfx_player.stream = stream
	_sfx_player.volume_db = minf(final_db, -1.5)
	_sfx_player.play()


func stop_tree_audio(node: Node = null) -> void:
	var target: Node = node
	if target == null and get_tree():
		target = get_tree().root
	if target == null:
		return
	if target is AudioStreamPlayer or target is AudioStreamPlayer3D or target is AudioStreamPlayer2D:
		target.stop()
		target.stream = null
	for child in target.get_children():
		stop_tree_audio(child)


func stop_all() -> void:
	_end_quiet()
	_pause_active = false
	voice_serial += 1
	for channel in [_music_player, _pause_music_player, _ambience_player, _voice_player, _sfx_player]:
		if channel:
			channel.stop()
			channel.stream = null
	current_music_cue = ""
	current_ambience_cue = ""


func _exit_tree() -> void:
	stop_all()
	stop_tree_audio()

# Original non-musical mechanical receipt cue: two muted metal contacts,
# deterministic decaying resonances, no sampled media or external license.
var receipt_cue:AudioStreamWAV
func build_receipt_cue()->AudioStreamWAV:
	if receipt_cue: return receipt_cue
	receipt_cue=AudioStreamWAV.new()
	receipt_cue.format=AudioStreamWAV.FORMAT_16_BITS
	receipt_cue.mix_rate=44100
	var bytes:=PackedByteArray()
	bytes.resize(22050*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1976
	for i in 22050:
		var t:=float(i)/44100.0
		var sample:=0.0
		for offset:float in [0.0,.095]:
			var u:=t-offset
			if u>=0:
				var attack:=minf(1,u/.002)
				sample+=attack*exp(-u*24)*(sin(TAU*1463*u)*.15+sin(TAU*2187*u)*.11+sin(TAU*3479*u)*.07)
				sample+=rng.randf_range(-1,1)*attack*exp(-u*145)*.07
		bytes.encode_s16(i*2,roundi(clampf(sample,-.5,.5)*32767))
	receipt_cue.data=bytes
	return receipt_cue

func play_receipt_cue()->void:
	if DisplayServer.get_name()=="headless" or CinematicDirector.is_previewing(): return
	_sfx_player.stop()
	_sfx_player.stream=build_receipt_cue()
	_sfx_player.volume_db=-12
	_sfx_player.play()


# Preserve the mix at replay handoff (not speech or one-shot sound effects).
func snapshot_preview_mix()->Dictionary:
	return {"music":current_music_cue,"ambience":current_ambience_cue,"music_db":_music_player.volume_db,"ambience_db":_ambience_player.volume_db,"music_time":_music_player.get_playback_position(),"ambience_time":_ambience_player.get_playback_position(),"music_playing":_music_player.playing,"ambience_playing":_ambience_player.playing}

func restore_preview_mix(saved:Dictionary)->void:
	play_music(str(saved.music),float(saved.music_db))
	play_ambience(str(saved.ambience),float(saved.ambience_db))
	_music_player.volume_db=float(saved.music_db)
	_ambience_player.volume_db=float(saved.ambience_db)
	if saved.music_playing and _music_player.stream: _music_player.seek(float(saved.music_time))
	elif not saved.music_playing: _music_player.stop()
	if saved.ambience_playing and _ambience_player.stream: _ambience_player.seek(float(saved.ambience_time))
	elif not saved.ambience_playing: _ambience_player.stop()
