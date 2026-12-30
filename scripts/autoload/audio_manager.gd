extends Node
## Centralized audio playback for music, ambience, SFX, and voice with safe peak limiting.

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var voice_serial := 0
var _voice_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var _quiet_left := 0.0
var _normal_db := 0.0
var current_music_cue: String = ""
var current_ambience_cue: String = ""


func _ready() -> void:
	GameState.mode_changed.connect(_end_quiet)
	GameState.state_restored.connect(_end_quiet)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = "Ambience"
	add_child(_ambience_player)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Dialogue"
	add_child(_voice_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = "SFX"
	add_child(_sfx_player)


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
	for channel in [_music_player, _ambience_player, _voice_player, _sfx_player]:
		if channel:
			channel.stop()
			channel.stream = null
	current_music_cue = ""
	current_ambience_cue = ""


func _exit_tree() -> void:
	stop_all()
	stop_tree_audio()
