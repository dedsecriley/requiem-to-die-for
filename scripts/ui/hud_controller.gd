extends CanvasLayer
## Full UI layer: Content Warning, Main Menu, Accessibility Settings,
## Subtitles, Objective Tracker, Interaction Prompt, Ambient Speech Toast, and Mission Complete.

signal start_mission_requested
signal start_mission_02_requested
signal continue_requested
signal replay_prologue_requested
signal replay_epilogue_requested

var _content_warning_panel: PanelContainer
var _main_menu_panel: PanelContainer
var _accessibility_panel: PanelContainer
var _mission_complete_panel: PanelContainer

var _objective_label: Label
var _prompt_label: Label
var _subtitle_panel: PanelContainer
var _subtitle_label: Label
var _skip_hint_label: Label
var _ambient_toast_panel: PanelContainer
var _ambient_toast_label: Label
var _nightmare_vignette: ColorRect
var _status_panel: PanelContainer
var _status_box: VBoxContainer
var _health_bar: ProgressBar
var _stamina_bar: ProgressBar
var _clock_label: Label
var _vehicle_hud_label: Label

var _subtitle_timer: float = 0.0
var _toast_timer: float = 0.0
var _hud_hidden: bool = false
var _is_cockpit_mode: bool = false


func _ready() -> void:
	layer = 10
	_build_ui()
	DialogueManager.subtitle_shown.connect(_on_subtitle_shown)
	DialogueManager.subtitle_cleared.connect(_on_subtitle_cleared)
	MissionManager.objective_changed.connect(_on_objective_changed)
	MissionManager.mission_completed.connect(_on_mission_completed)
	CinematicDirector.sequence_started.connect(_on_cinematic_started)
	CinematicDirector.sequence_finished.connect(_on_cinematic_finished)
	AccessibilityManager.settings_changed.connect(_apply_accessibility_ui)
	HealthSystem.health_changed.connect(_on_health_changed)
	HealthSystem.stamina_changed.connect(_on_stamina_changed)
	TimeWeatherManager.time_changed.connect(_on_time_changed)
	GameState.mode_changed.connect(_on_player_mode_changed)
	_apply_accessibility_ui()
	_on_player_mode_changed(GameState.player_mode)

	if not AccessibilityManager.content_warnings_acknowledged:
		_content_warning_panel.visible = true
		_main_menu_panel.visible = false
	else:
		_content_warning_panel.visible = false
		_main_menu_panel.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hud_toggle") and GameState.player_mode != GameState.PlayerMode.MENU:
		_hud_hidden = not _hud_hidden
		if _status_panel:
			_status_panel.visible = not _hud_hidden and _is_gameplay_mode()
	elif event.is_action_pressed("pause_menu") and GameState.player_mode != GameState.PlayerMode.MENU:
		_accessibility_panel.visible = not _accessibility_panel.visible
		if _accessibility_panel.visible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not OS.has_feature("web") and _is_gameplay_mode():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _is_gameplay_mode() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT or GameState.player_mode == GameState.PlayerMode.IN_VEHICLE


func _on_player_mode_changed(_new_mode: int) -> void:
	if _status_panel:
		_status_panel.visible = _is_gameplay_mode() and not _hud_hidden


func _process(delta: float) -> void:
	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			_subtitle_panel.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_ambient_toast_panel.visible = false


func _build_ui() -> void:
	# Nightmare atmosphere vignette (non-strobing, accessibility-scaled)
	_nightmare_vignette = ColorRect.new()
	_nightmare_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nightmare_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nightmare_vignette.color = Color(0.03, 0.05, 0.09, 0.0)
	add_child(_nightmare_vignette)

	# Objective banner (top-right, padded MarginContainer so text never touches borders)
	var obj_panel := PanelContainer.new()
	obj_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	obj_panel.offset_left = -520
	obj_panel.offset_top = 14
	obj_panel.offset_right = -16
	obj_panel.offset_bottom = 58
	add_child(obj_panel)
	var obj_margin := MarginContainer.new()
	obj_margin.add_theme_constant_override("margin_left", 14)
	obj_margin.add_theme_constant_override("margin_right", 14)
	obj_margin.add_theme_constant_override("margin_top", 6)
	obj_margin.add_theme_constant_override("margin_bottom", 6)
	obj_panel.add_child(obj_margin)
	_objective_label = Label.new()
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective_label.text = "Requiem to Die For — 1976 Puerto Solís"
	obj_margin.add_child(_objective_label)

	# Interaction prompt (center-bottom above subtitles)
	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -240
	_prompt_label.offset_right = 240
	_prompt_label.offset_top = -175
	_prompt_label.offset_bottom = -145
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.visible = false
	add_child(_prompt_label)

	# Ambient NPC speech toast
	_ambient_toast_panel = PanelContainer.new()
	_ambient_toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_ambient_toast_panel.offset_left = -380
	_ambient_toast_panel.offset_right = 380
	_ambient_toast_panel.offset_top = -235
	_ambient_toast_panel.offset_bottom = -180
	_ambient_toast_panel.visible = false
	add_child(_ambient_toast_panel)
	_ambient_toast_label = Label.new()
	_ambient_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ambient_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ambient_toast_panel.add_child(_ambient_toast_label)

	# Subtitle panel (bottom-center)
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle_panel.offset_left = -460
	_subtitle_panel.offset_right = 460
	_subtitle_panel.offset_top = -110
	_subtitle_panel.offset_bottom = -28
	_subtitle_panel.visible = false
	add_child(_subtitle_panel)
	_subtitle_label = Label.new()
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_panel.add_child(_subtitle_label)

	# Skip cinematic hint (bottom-right)
	_skip_hint_label = Label.new()
	_skip_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_hint_label.offset_left = -380
	_skip_hint_label.offset_right = -24
	_skip_hint_label.offset_top = -36
	_skip_hint_label.offset_bottom = -12
	_skip_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_hint_label.text = "[SPACE] Skip Cinematic | [ESC] Settings"
	_skip_hint_label.visible = false
	add_child(_skip_hint_label)

	# Minimal Contextual Exploration & Driving HUD (bottom-left, high-contrast translucent card)
	_status_panel = PanelContainer.new()
	_status_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_status_panel.offset_left = 16
	_status_panel.offset_right = 248
	_status_panel.offset_top = -104
	_status_panel.offset_bottom = -16
	_status_panel.visible = false
	add_child(_status_panel)

	var st_margin := MarginContainer.new()
	st_margin.add_theme_constant_override("margin_left", 10)
	st_margin.add_theme_constant_override("margin_right", 10)
	st_margin.add_theme_constant_override("margin_top", 8)
	st_margin.add_theme_constant_override("margin_bottom", 8)
	_status_panel.add_child(st_margin)

	_status_box = VBoxContainer.new()
	_status_box.add_theme_constant_override("separation", 5)
	st_margin.add_child(_status_box)

	_clock_label = Label.new()
	_clock_label.add_theme_font_size_override("font_size", 13)
	_clock_label.text = "02:30 PM · Clear"
	_status_box.add_child(_clock_label)

	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(180, 10)
	_health_bar.modulate = Color(0.88, 0.34, 0.28, 0.45)
	_status_box.add_child(_health_bar)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(180, 8)
	_stamina_bar.visible = false
	_status_box.add_child(_stamina_bar)

	_vehicle_hud_label = Label.new()
	_vehicle_hud_label.add_theme_font_size_override("font_size", 13)
	_vehicle_hud_label.visible = false
	_status_box.add_child(_vehicle_hud_label)

	_build_content_warning()
	_build_main_menu()
	_build_accessibility_menu()
	_build_mission_complete_panel()


func _build_content_warning() -> void:
	_content_warning_panel = PanelContainer.new()
	_content_warning_panel.set_anchors_preset(Control.PRESET_CENTER)
	_content_warning_panel.offset_left = -320
	_content_warning_panel.offset_right = 320
	_content_warning_panel.offset_top = -170
	_content_warning_panel.offset_bottom = 170
	add_child(_content_warning_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_content_warning_panel.add_child(vbox)

	var title := Label.new()
	title.text = "Requiem to Die For — Content & Accessibility Notice"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = (
		"Requiem to Die For is a grounded narrative game set in 1976 Puerto Solís. "
		+ "It sensitively depicts a returning veteran's adjustment to civilian life, "
		+ "including a brief fictional nightmare sequence and a therapy conversation.\n\n"
		+ "No strobing effects are used. You can adjust Nightmare Intensity, Sudden-Noise Intensity, "
		+ "Screen Distortion, Camera Shake, Reduced Motion, and Subtitles at any time via Accessibility Settings (ESC)."
	)
	vbox.add_child(body)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	var btn_acc := Button.new()
	btn_acc.text = "Open Accessibility Settings"
	btn_acc.pressed.connect(func() -> void:
		_accessibility_panel.visible = true
	)
	btn_row.add_child(btn_acc)

	var btn_ok := Button.new()
	btn_ok.text = "Continue to Main Menu"
	btn_ok.pressed.connect(func() -> void:
		AccessibilityManager.update_setting("content_warnings_acknowledged", true)
		_content_warning_panel.visible = false
		_main_menu_panel.visible = true
	)
	btn_row.add_child(btn_ok)


func _build_main_menu() -> void:
	_main_menu_panel = PanelContainer.new()
	_main_menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	_main_menu_panel.offset_left = -220
	_main_menu_panel.offset_right = 220
	_main_menu_panel.offset_top = -170
	_main_menu_panel.offset_bottom = 170
	add_child(_main_menu_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_main_menu_panel.add_child(vbox)

	var title := Label.new()
	title.text = "R E Q U I E M   T O   D I E   F O R"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Puerto Solís, 1976 — Mission 01: Prelude Before Storm"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var btn_start := Button.new()
	btn_start.text = "Start Mission 01: Prelude Before Storm"
	btn_start.pressed.connect(func() -> void:
		_main_menu_panel.visible = false
		start_mission_requested.emit()
	)
	vbox.add_child(btn_start)

	var btn_start_m2 := Button.new()
	btn_start_m2.text = "Start Mission 02: Rust and Daylight"
	btn_start_m2.pressed.connect(func() -> void:
		_main_menu_panel.visible = false
		start_mission_02_requested.emit()
	)
	vbox.add_child(btn_start_m2)

	var btn_continue := Button.new()
	btn_continue.text = "Continue Saved Checkpoint"
	btn_continue.disabled = not SaveManager.has_save()
	btn_continue.pressed.connect(func() -> void:
		_main_menu_panel.visible = false
		continue_requested.emit()
	)
	vbox.add_child(btn_continue)

	var btn_acc := Button.new()
	btn_acc.text = "Accessibility & Audio Settings"
	btn_acc.pressed.connect(func() -> void:
		_accessibility_panel.visible = true
	)
	vbox.add_child(btn_acc)

	var btn_quit := Button.new()
	btn_quit.text = "Quit"
	btn_quit.pressed.connect(func() -> void:
		get_tree().quit()
	)
	vbox.add_child(btn_quit)


func _build_accessibility_menu() -> void:
	_accessibility_panel = PanelContainer.new()
	_accessibility_panel.set_anchors_preset(Control.PRESET_CENTER)
	_accessibility_panel.offset_left = -280
	_accessibility_panel.offset_right = 280
	_accessibility_panel.offset_top = -250
	_accessibility_panel.offset_bottom = 250
	_accessibility_panel.visible = false
	add_child(_accessibility_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_accessibility_panel.add_child(vbox)

	var title := Label.new()
	title.text = "Accessibility & Audio Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

	_add_check(vbox, "Subtitles Enabled", AccessibilityManager.subtitles_enabled, "subtitles_enabled")
	_add_slider(vbox, "Subtitle Scale", AccessibilityManager.subtitle_scale, 0.75, 1.75, "subtitle_scale")
	_add_slider(vbox, "Dialogue Volume", AccessibilityManager.dialogue_volume, 0.0, 1.0, "dialogue_volume")
	_add_slider(vbox, "Music Volume", AccessibilityManager.music_volume, 0.0, 1.0, "music_volume")
	_add_slider(vbox, "SFX Volume", AccessibilityManager.sfx_volume, 0.0, 1.0, "sfx_volume")
	_add_slider(vbox, "Nightmare Intensity", AccessibilityManager.nightmare_intensity, 0.0, 1.0, "nightmare_intensity")
	_add_slider(vbox, "Sudden-Noise Intensity", AccessibilityManager.sudden_noise_intensity, 0.0, 1.0, "sudden_noise_intensity")
	_add_check(vbox, "Screen Distortion Enabled", AccessibilityManager.screen_distortion_enabled, "screen_distortion_enabled")
	_add_slider(vbox, "Camera Shake Scale", AccessibilityManager.camera_shake_scale, 0.0, 1.0, "camera_shake_scale")
	_add_check(vbox, "Reduced Motion", AccessibilityManager.reduced_motion, "reduced_motion")

	var btn_close := Button.new()
	btn_close.text = "Close"
	btn_close.pressed.connect(func() -> void:
		_accessibility_panel.visible = false
	)
	vbox.add_child(btn_close)


func _build_mission_complete_panel() -> void:
	_mission_complete_panel = PanelContainer.new()
	_mission_complete_panel.set_anchors_preset(Control.PRESET_CENTER)
	_mission_complete_panel.offset_left = -280
	_mission_complete_panel.offset_right = 280
	_mission_complete_panel.offset_top = -170
	_mission_complete_panel.offset_bottom = 170
	_mission_complete_panel.visible = false
	add_child(_mission_complete_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_mission_complete_panel.add_child(vbox)

	var title := Label.new()
	title.text = "MISSION 01 COMPLETE — PRELUDE BEFORE STORM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.text = (
		"Wilhelm has agreed to visit Warsaw Motor Works with Mateo tomorrow morning.\n\n"
		+ "Next Chapter Unlocked: Mission 02 — Rust and Daylight"
	)
	vbox.add_child(desc)

	var btn_next_m2 := Button.new()
	btn_next_m2.text = "Play Mission 02: Rust and Daylight"
	btn_next_m2.pressed.connect(func() -> void:
		_mission_complete_panel.visible = false
		start_mission_02_requested.emit()
	)
	vbox.add_child(btn_next_m2)

	var btn_replay_pro := Button.new()
	btn_replay_pro.text = "Replay Mission 01 Prologue"
	btn_replay_pro.pressed.connect(func() -> void:
		_mission_complete_panel.visible = false
		replay_prologue_requested.emit()
	)
	vbox.add_child(btn_replay_pro)

	var btn_replay_epi := Button.new()
	btn_replay_epi.text = "Replay Mission 01 Epilogue"
	btn_replay_epi.pressed.connect(func() -> void:
		_mission_complete_panel.visible = false
		replay_epilogue_requested.emit()
	)
	vbox.add_child(btn_replay_epi)

	var btn_roam := Button.new()
	btn_roam.text = "Free Roam Puerto Solís"
	btn_roam.pressed.connect(func() -> void:
		_mission_complete_panel.visible = false
		GameState.set_mode(GameState.PlayerMode.ON_FOOT)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	vbox.add_child(btn_roam)


func _add_check(parent: VBoxContainer, label_text: String, initial: bool, key: String) -> void:
	var cb := CheckBox.new()
	cb.text = label_text
	cb.button_pressed = initial
	cb.toggled.connect(func(pressed: bool) -> void:
		AccessibilityManager.update_setting(key, pressed)
	)
	parent.add_child(cb)


func _add_slider(parent: VBoxContainer, label_text: String, initial: float, min_v: float, max_v: float, key: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(210, 0)
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = 0.05
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		AccessibilityManager.update_setting(key, v)
	)
	row.add_child(slider)


func _apply_accessibility_ui() -> void:
	var font_px := int(round(17.0 * AccessibilityManager.subtitle_scale))
	_subtitle_label.add_theme_font_size_override("font_size", font_px)
	if not AccessibilityManager.subtitles_enabled:
		_subtitle_panel.visible = false


func set_nightmare_overlay(active: bool) -> void:
	if not active:
		_nightmare_vignette.color = Color(0.03, 0.05, 0.09, 0.0)
	else:
		var alpha := AccessibilityManager.get_effective_distortion() * 0.42
		_nightmare_vignette.color = Color(0.03, 0.06, 0.11, alpha)


func show_interaction_prompt(text: String) -> void:
	_prompt_label.text = text
	_prompt_label.visible = not text.is_empty()


func show_ambient_exchange(npc_line: String, wilhelm_reply: String) -> void:
	if not AccessibilityManager.subtitles_enabled:
		return
	_ambient_toast_label.text = "%s\nWilhelm: %s" % [npc_line, wilhelm_reply]
	_ambient_toast_panel.visible = true
	_toast_timer = 6.0


func _on_subtitle_shown(_speaker: String, text: String, duration: float) -> void:
	if not AccessibilityManager.subtitles_enabled:
		return
	_subtitle_label.text = text
	_subtitle_panel.visible = true
	_subtitle_timer = duration


func _on_subtitle_cleared() -> void:
	_subtitle_panel.visible = false
	_subtitle_timer = 0.0


func _on_objective_changed(text: String) -> void:
	_objective_label.text = text


func _on_cinematic_started(_seq_id: String) -> void:
	_skip_hint_label.visible = true
	_prompt_label.visible = false
	if _status_panel:
		_status_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_cinematic_finished(_seq_id: String, _skipped: bool) -> void:
	_skip_hint_label.visible = false
	if _status_panel:
		_status_panel.visible = _is_gameplay_mode() and not _hud_hidden
	set_nightmare_overlay(false)


func _on_health_changed(current: float, _max_v: float, _injury: int) -> void:
	if _health_bar:
		_health_bar.value = current
		_health_bar.modulate.a = 0.95 if current < 99.0 else 0.35


func _on_stamina_changed(current: float, _max_v: float) -> void:
	if _stamina_bar:
		_stamina_bar.value = current
		_stamina_bar.visible = current < 98.0


func _on_time_changed(_h: float, formatted: String) -> void:
	if _clock_label:
		_clock_label.text = "%s · %s" % [formatted, TimeWeatherManager.get_weather_name()]


func set_vehicle_camera_hud(is_cockpit: bool, speed_kmh: float, gear: String, dmg: float) -> void:
	_is_cockpit_mode = is_cockpit
	if not _vehicle_hud_label:
		return
	if GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		_vehicle_hud_label.visible = false
		return
	# In 1970s first-person cockpit mode, prioritize physical analog dashboard gauges
	if is_cockpit:
		_vehicle_hud_label.visible = dmg > 25.0
		_vehicle_hud_label.text = "Condition: %d%%" % int(100.0 - dmg)
	else:
		_vehicle_hud_label.visible = true
		_vehicle_hud_label.text = "%d km/h · Gear %s · Cond %d%%" % [int(speed_kmh), gear, int(100.0 - dmg)]


func _on_mission_completed(_mission_id: String, _next_id: String) -> void:
	_mission_complete_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
