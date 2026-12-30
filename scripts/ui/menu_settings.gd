extends VBoxContainer
const T := preload("res://scripts/ui/menu_theme.gd")
var _settings: Dictionary

func _ready() -> void:
	_settings = AccessibilityManager.to_dict()
	add_theme_constant_override("separation", 10)
	heading("Sound")
	slider_row("Master volume", "master_volume", 0, 1, 0.05)
	slider_row("Music", "music_volume", 0, 1, 0.05)
	slider_row("Dialogue", "dialogue_volume", 0, 1, 0.05)
	slider_row("Effects & ambience", "sfx_volume", 0, 1, 0.05)
	heading("Display")
	check_row("Fullscreen", "fullscreen")
	check_row("Vertical sync", "vsync")
	add_child(T.label("Frame limit: 30 FPS · physics: 60 Hz", 20, T.MUTED))
	var quality := OptionButton.new()
	for name in ["Nightmare quality: Low", "Nightmare quality: Medium", "Nightmare quality: High"]:
		quality.add_item(name)
	quality.select(AccessibilityManager.opening_quality)
	quality.item_selected.connect(func(index: int): AccessibilityManager.update_setting("opening_quality",index))
	add_child(quality)
	slider_row("3D render scale", "render_scale", 0.5, 1.0, 0.05)
	check_row("Live 3D title scenery (higher GPU cost)", "title_live_background")
	heading("Accessibility")
	check_row("Subtitles", "subtitles_enabled")
	slider_row("Subtitle size", "subtitle_scale", 0.75, 1.75, 0.05)
	check_row("Reduced motion", "reduced_motion")
	check_row("Blood effects", "blood_effects")
	check_row("Screen distortion", "screen_distortion_enabled")
	slider_row("Camera shake", "camera_shake_scale", 0, 1, 0.05)
	slider_row("Nightmare effects", "nightmare_intensity", 0, 1, 0.05)
	slider_row("Sudden noise", "sudden_noise_intensity", 0, 1, 0.05)
	add_child(T.label("Changes are saved automatically. Opening and story scenes contain war, trauma and violence.", 18, T.MUTED))

func heading(caption: String) -> void:
	add_child(T.label(caption.to_upper(), 26, T.COPPER))

func check_row(caption: String, key: String) -> void:
	var c := CheckButton.new()
	c.text = caption
	c.button_pressed = bool(_settings[key])
	c.toggled.connect(func(v: bool): AccessibilityManager.update_setting(key,v))
	add_child(c)

func slider_row(caption: String, key: String, low: float, high: float, step_value: float) -> void:
	var row := HBoxContainer.new()
	var label := T.label(caption, 20)
	label.custom_minimum_size.x = 175
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step_value
	slider.value = float(_settings[key])
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.x = 100
	row.add_child(slider)
	var value := T.label(str(slider.value),20,T.MUTED)
	value.custom_minimum_size.x = 48
	row.add_child(value)
	slider.value_changed.connect(func(v: float):
		value.text = str(snappedf(v,0.01))
		AccessibilityManager.update_setting(key,v))
	add_child(row)
