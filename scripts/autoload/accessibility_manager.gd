extends Node
## Manages accessibility settings, audio bus levels, and sensory intensity scaling.

signal settings_changed

const SETTINGS_PATH := "user://accessibility_settings.json"

var subtitles_enabled: bool = true
var subtitle_scale: float = 1.0
var dialogue_volume: float = 0.9
var music_volume: float = 0.7
var sfx_volume: float = 0.85
var nightmare_intensity: float = 0.75
var sudden_noise_intensity: float = 0.65
var screen_distortion_enabled: bool = true
var camera_shake_scale: float = 0.7
var reduced_motion: bool = false
var content_warnings_acknowledged: bool = false


func _ready() -> void:
	load_settings()
	apply_audio_settings()


func apply_audio_settings() -> void:
	_set_bus_linear("Dialogue", dialogue_volume)
	_set_bus_linear("Music", music_volume)
	_set_bus_linear("SFX", sfx_volume)
	_set_bus_linear("Ambience", sfx_volume * 0.8)


func _set_bus_linear(bus_name: String, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear_val, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))


func get_effective_camera_shake() -> float:
	if reduced_motion:
		return 0.0
	return clampf(camera_shake_scale, 0.0, 1.0)


func get_effective_distortion() -> float:
	if reduced_motion or not screen_distortion_enabled:
		return 0.0
	return clampf(nightmare_intensity, 0.0, 1.0)


func get_effective_sudden_noise() -> float:
	return clampf(sudden_noise_intensity, 0.0, 1.0)


func update_setting(key: String, value: Variant) -> void:
	match key:
		"subtitles_enabled": subtitles_enabled = bool(value)
		"subtitle_scale": subtitle_scale = clampf(float(value), 0.75, 1.75)
		"dialogue_volume": dialogue_volume = clampf(float(value), 0.0, 1.0)
		"music_volume": music_volume = clampf(float(value), 0.0, 1.0)
		"sfx_volume": sfx_volume = clampf(float(value), 0.0, 1.0)
		"nightmare_intensity": nightmare_intensity = clampf(float(value), 0.0, 1.0)
		"sudden_noise_intensity": sudden_noise_intensity = clampf(float(value), 0.0, 1.0)
		"screen_distortion_enabled": screen_distortion_enabled = bool(value)
		"camera_shake_scale": camera_shake_scale = clampf(float(value), 0.0, 1.0)
		"reduced_motion": reduced_motion = bool(value)
		"content_warnings_acknowledged": content_warnings_acknowledged = bool(value)
	apply_audio_settings()
	save_settings()
	settings_changed.emit()


func to_dict() -> Dictionary:
	return {
		"subtitles_enabled": subtitles_enabled,
		"subtitle_scale": subtitle_scale,
		"dialogue_volume": dialogue_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"nightmare_intensity": nightmare_intensity,
		"sudden_noise_intensity": sudden_noise_intensity,
		"screen_distortion_enabled": screen_distortion_enabled,
		"camera_shake_scale": camera_shake_scale,
		"reduced_motion": reduced_motion,
		"content_warnings_acknowledged": content_warnings_acknowledged,
	}


func save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(to_dict(), "\t"))


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	subtitles_enabled = bool(d.get("subtitles_enabled", true))
	subtitle_scale = float(d.get("subtitle_scale", 1.0))
	dialogue_volume = float(d.get("dialogue_volume", 0.9))
	music_volume = float(d.get("music_volume", 0.7))
	sfx_volume = float(d.get("sfx_volume", 0.85))
	nightmare_intensity = float(d.get("nightmare_intensity", 0.75))
	sudden_noise_intensity = float(d.get("sudden_noise_intensity", 0.65))
	screen_distortion_enabled = bool(d.get("screen_distortion_enabled", true))
	camera_shake_scale = float(d.get("camera_shake_scale", 0.7))
	reduced_motion = bool(d.get("reduced_motion", false))
	content_warnings_acknowledged = bool(d.get("content_warnings_acknowledged", false))
