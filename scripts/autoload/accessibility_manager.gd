extends Node
## Manages accessibility settings, audio bus levels, and sensory intensity scaling.

signal settings_changed

const SETTINGS_PATH := "user://accessibility_settings.json"

var master_volume := 1.0
var title_live_background := false
var fullscreen := false
var vsync := true
var opening_quality := 1
const FRAME_CAP := 30
var frame_cap := FRAME_CAP
var render_scale := 0.85
var subtitles_enabled: bool = true
var subtitle_scale: float = 1.0
var dialogue_volume: float = 0.9
var music_volume: float = 0.7
var sfx_volume: float = 0.85
var nightmare_intensity: float = 0.75
var sudden_noise_intensity: float = 0.65
var screen_distortion_enabled: bool = true
var camera_shake_scale: float = 0.7
var blood_effects := true
var reduced_motion: bool = false
var content_warnings_acknowledged: bool = false


func _ready() -> void:
	load_settings()
	apply_audio_settings()
	apply_display_settings()


func apply_audio_settings() -> void:
	_set_bus_linear("Master", master_volume)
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
		"master_volume": master_volume = clampf(float(value), 0.0, 1.0)
		"title_live_background": title_live_background = bool(value)
		"fullscreen": fullscreen = bool(value)
		"vsync": vsync = bool(value)
		"frame_cap": frame_cap = FRAME_CAP
		"opening_quality": opening_quality = clampi(int(value), 0, 2)
		"render_scale": render_scale = clampf(float(value), 0.5, 1.0)
		"subtitles_enabled": subtitles_enabled = bool(value)
		"subtitle_scale": subtitle_scale = clampf(float(value), 0.75, 1.75)
		"dialogue_volume": dialogue_volume = clampf(float(value), 0.0, 1.0)
		"music_volume": music_volume = clampf(float(value), 0.0, 1.0)
		"sfx_volume": sfx_volume = clampf(float(value), 0.0, 1.0)
		"nightmare_intensity": nightmare_intensity = clampf(float(value), 0.0, 1.0)
		"sudden_noise_intensity": sudden_noise_intensity = clampf(float(value), 0.0, 1.0)
		"screen_distortion_enabled": screen_distortion_enabled = bool(value)
		"camera_shake_scale": camera_shake_scale = clampf(float(value), 0.0, 1.0)
		"blood_effects": blood_effects = bool(value)
		"reduced_motion": reduced_motion = bool(value)
		"content_warnings_acknowledged": content_warnings_acknowledged = bool(value)
	apply_audio_settings()
	apply_display_settings()
	save_settings()
	settings_changed.emit()


func to_dict() -> Dictionary:
	return {
		"master_volume": master_volume,
		"title_live_background": title_live_background,
		"fullscreen": fullscreen,
		"vsync": vsync,
		"frame_cap": frame_cap,
		"opening_quality": opening_quality,
		"render_scale": render_scale,
		"subtitles_enabled": subtitles_enabled,
		"subtitle_scale": subtitle_scale,
		"dialogue_volume": dialogue_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"nightmare_intensity": nightmare_intensity,
		"sudden_noise_intensity": sudden_noise_intensity,
		"screen_distortion_enabled": screen_distortion_enabled,
		"camera_shake_scale": camera_shake_scale,
		"blood_effects": blood_effects,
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
	master_volume = clampf(float(d.get("master_volume", 1.0)),0.0,1.0)
	title_live_background = bool(d.get("title_live_background", false))
	fullscreen = bool(d.get("fullscreen", false))
	vsync = bool(d.get("vsync", true))
	frame_cap = FRAME_CAP
	opening_quality = clampi(int(d.get("opening_quality", 1)),0,2)
	render_scale = clampf(float(d.get("render_scale", 0.85)),0.5,1.0)
	subtitles_enabled = bool(d.get("subtitles_enabled", true))
	subtitle_scale = float(d.get("subtitle_scale", 1.0))
	dialogue_volume = float(d.get("dialogue_volume", 0.9))
	music_volume = float(d.get("music_volume", 0.7))
	sfx_volume = float(d.get("sfx_volume", 0.85))
	nightmare_intensity = float(d.get("nightmare_intensity", 0.75))
	sudden_noise_intensity = float(d.get("sudden_noise_intensity", 0.65))
	screen_distortion_enabled = bool(d.get("screen_distortion_enabled", true))
	camera_shake_scale = float(d.get("camera_shake_scale", 0.7))
	blood_effects = bool(d.get("blood_effects", true))
	reduced_motion = bool(d.get("reduced_motion", false))
	content_warnings_acknowledged = bool(d.get("content_warnings_acknowledged", false))

func apply_display_settings() -> void:
	Engine.max_fps = FRAME_CAP
	get_tree().root.scaling_3d_scale = render_scale
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func _unhandled_input(event: InputEvent) -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
			update_setting("fullscreen", not fullscreen)
			get_viewport().set_input_as_handled()
