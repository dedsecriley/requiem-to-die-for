extends Node
## Centralized audio playback for music, ambience, SFX, and voice with safe peak limiting.

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _voice_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var current_music_cue: String = ""
var current_ambience_cue: String = ""


func _ready() -> void:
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
			_music_player.stream = stream
			_music_player.volume_db = fade_db
			_music_player.play()


func stop_music() -> void:
	current_music_cue = ""
	if _music_player:
		_music_player.stop()


func play_ambience(resource_path: String, volume_db: float = -6.0) -> void:
	if resource_path.is_empty() or resource_path == "none":
		if _ambience_player:
			_ambience_player.stop()
		current_ambience_cue = ""
		return
	if resource_path == current_ambience_cue and _ambience_player.playing:
		return
	current_ambience_cue = resource_path
	if ResourceLoader.exists(resource_path):
		var stream: AudioStream = load(resource_path)
		if stream:
			_ambience_player.stream = stream
			_ambience_player.volume_db = volume_db
			_ambience_player.play()


func play_voice(resource_path: String, volume_db: float = 0.0) -> bool:
	if resource_path.is_empty() or not ResourceLoader.exists(resource_path):
		return false
	var stream: AudioStream = load(resource_path)
	if not stream:
		return false
	_voice_player.stream = stream
	_voice_player.volume_db = volume_db
	_voice_player.play()
	return true


func stop_voice() -> void:
	if _voice_player:
		_voice_player.stop()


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
	_sfx_player.stream = stream
	_sfx_player.volume_db = minf(final_db, -1.5)
	_sfx_player.play()
