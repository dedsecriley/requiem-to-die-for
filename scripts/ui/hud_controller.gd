extends CanvasLayer
## Prestige Cinematic Home Screen, Loading Screen, Chapter Select, Controls, Credits,
## Content Warning, Accessibility Settings, Minimal Contextual HUD, and Subtitles.

signal start_mission_requested
signal chapter_requested(id: String)
signal continue_requested
signal replay_prologue_requested
signal replay_epilogue_requested
signal replay_opening_cinematic_requested

const LOADING_TIPS := [
	"1976 Puerto Solís — Press [V] while driving Mateo's 1974 sedan to switch into the analog first-person cockpit.",
	"Wilhelm's Discipline — Rest at Wilhelm's bungalow bed [E] to fully restore health and stamina after major injuries.",
	"Coastal Weather — Rain reduces asphalt tire grip and automatically engages your 1974 sedan's windshield wipers [K].",
	"Uninterrupted Exploration — Press [H] to toggle the Minimal HUD, or [Q] to switch camera shoulders on foot.",
	"Accessibility First — Press [ESC] at any time to adjust Subtitles, Nightmare Intensity, Reduced Motion, and Audio Buses.",
]

var _launch_overlay: Control
var _launch_timer: float = 0.0
var _title_card_overlay: Control
var _title_card_main: Label
var _title_card_sub: Label
var _title_card_timer: float = 0.0

var _loading_overlay: Control
var _loading_bg: TextureRect
var _loading_epigraph: Label
var _loading_title: Label
var _loading_status: Label
var _loading_bar: ProgressBar
var _loading_tip: Label
var _loading_curtain: ColorRect
var _loading_base_status: String = ""

var _home_screen: Control
var _home_bg: TextureRect
var _continue_btn: Button
var _chapter_panel: PanelContainer
var _controls_panel: PanelContainer
var _credits_panel: PanelContainer
var _content_warning_panel: PanelContainer
var _accessibility_panel: PanelContainer
var _journal_panel: PanelContainer
var _journal_summary_label: Label
var _journal_rewards_box: VBoxContainer
var _morality_note_panel: PanelContainer
var _morality_note_label: Label
var _morality_note_timer: float = 0.0
var _mission_complete_panel: PanelContainer
var _completion := preload("res://scripts/ui/completion_panel.gd").new()

var _obj_panel: PanelContainer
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
var _place_label: Label
var _health_value: Label
var _stamina_value: Label
var pause_menu := preload("res://scripts/ui/pause_menu.gd").new()
var _pause_active := false
var _pause_previous_process: int
var _pause_previous_mouse: int
var _map_owns_pause := false
var _map_previous_mouse: int
var _map_previous_process: int
var _map_refresh_time := 0.0
var _vehicle_hud_label: Label
var _combat_hud_panel: PanelContainer
var _combat_hud_label: Label

var _subtitle_timer: float = 0.0
var _toast_timer: float = 0.0
var navigation := preload("res://scripts/ui/navigation_map.gd").new()
var _hud_hidden: bool = false
var _is_cockpit_mode: bool = false
var _home_zoom_time: float = 0.0
var _loading_active: bool = false
var _loading_elapsed: float = 0.0
var _loading_duration: float = 1.4
var _loading_callback: Callable = Callable()


func _ready() -> void:
	layer = 10
	_build_ui()
	pause_menu.host = self
	add_child(pause_menu)
	pause_menu.resume_requested.connect(_resume_pause)
	pause_menu.map_requested.connect(_pause_to_map)
	pause_menu.leave_requested.connect(_leave_pause)
	_accessibility_panel.visibility_changed.connect(_refresh_navigation)
	DialogueManager.subtitle_shown.connect(_on_subtitle_shown)
	DialogueManager.subtitle_cleared.connect(_on_subtitle_cleared)
	MissionManager.objective_changed.connect(_on_objective_changed)
	MissionManager.mission_completed.connect(show_completion)
	CinematicDirector.sequence_started.connect(_on_cinematic_started)
	CinematicDirector.sequence_finished.connect(_on_cinematic_finished)
	CinematicDirector.title_card_requested.connect(show_title_card)
	AccessibilityManager.settings_changed.connect(_apply_accessibility_ui)
	HealthSystem.health_changed.connect(_on_health_changed)
	HealthSystem.stamina_changed.connect(_on_stamina_changed)
	TimeWeatherManager.time_changed.connect(_on_time_changed)
	TimeWeatherManager.weather_cycled_manually.connect(_on_weather_cycled_manually)
	GameState.mode_changed.connect(_on_player_mode_changed)
	MoralityManager.notification_requested.connect(show_morality_notification)
	MoralityManager.morality_changed.connect(_on_morality_state_changed)
	MoralityManager.reward_claimed.connect(_on_reward_ledger_changed)
	MoralityManager.reward_consumed.connect(_on_reward_consumed_ui)
	_apply_accessibility_ui()
	_on_player_mode_changed(GameState.player_mode)
	_on_health_changed(HealthSystem.health, HealthSystem.max_health, HealthSystem.injury_state)
	_on_stamina_changed(HealthSystem.stamina, HealthSystem.max_stamina)
	_on_time_changed(TimeWeatherManager.time_of_day_hours, TimeWeatherManager.get_formatted_clock())

	# Show Branded Launch Logo -> Unhurried Atmospheric Loading Screen -> Home Screen
	_launch_overlay.visible = true
	_launch_timer = 1.9
	show_loading_screen("REQUIEM TO DIE FOR", "Preparing 1976 Puerto Solís...", 3.6, func() -> void:
		if not AccessibilityManager.content_warnings_acknowledged:
			_home_screen.visible = true
			_content_warning_panel.visible = true
		else:
			_home_screen.visible = true
			_content_warning_panel.visible = false
	)


func show_title_card(title_text: String, subtitle_text: String, duration_sec: float = 4.5) -> void:
	if not _title_card_overlay:
		return
	_title_card_main.text = title_text
	_title_card_sub.text = subtitle_text
	_title_card_timer = maxf(duration_sec, 2.0)
	_title_card_overlay.visible = true


func show_loading_screen(title_text: String, status_text: String, duration_sec: float, on_complete: Callable) -> void:
	_loading_title.text = title_text
	_loading_base_status = status_text
	_loading_status.text = status_text
	_loading_tip.text = LOADING_TIPS[randi() % LOADING_TIPS.size()]
	_loading_bar.value = 0.0
	_loading_elapsed = 0.0
	_loading_duration = maxf(duration_sec, 0.25)
	_loading_callback = on_complete
	_loading_active = true
	if _loading_bg:
		_loading_bg.scale = Vector2(1.02, 1.02)
	if _loading_curtain:
		_loading_curtain.color = Color(0.03, 0.04, 0.06, 0.85 if duration_sec >= 1.5 else 0.0)
	_loading_overlay.visible = true


func bind_navigation(world: Node) -> void:
	navigation.world = world
	if not world.has_method("atlas_profile"):
		navigation.groves = world.details.get_node("Coast").grove_origins
	navigation.configure_profile()
	add_child(navigation)
	navigation.close_requested.connect(_close_map)
	_refresh_navigation()


func _is_map_available() -> bool:
	return _is_gameplay_mode() and not CinematicDirector.is_playing and not _hud_hidden and not _accessibility_panel.visible and not _journal_panel.visible and is_instance_valid(navigation.world)


func _refresh_navigation() -> void:
	_refresh_combat_hud()
	var show_nav := _is_map_available()
	if not show_nav and navigation.expanded:
		_close_map(false)
	navigation.visible = show_nav and (not _pause_active or navigation.expanded)
	if _obj_panel:
		_obj_panel.visible = show_nav and not navigation.expanded and not _pause_active
	if _status_panel:
		_status_panel.visible = show_nav and not navigation.expanded and not _pause_active
	if _ambient_toast_panel:
		_ambient_toast_panel.visible = show_nav and not navigation.expanded and not _pause_active and _toast_timer>0 and AccessibilityManager.subtitles_enabled
	if (not show_nav or navigation.expanded or _pause_active) and _prompt_label:
		_prompt_label.visible = false
		_prompt_label.text = ""
	elif show_nav and not _pause_active and navigation.world and is_instance_valid(navigation.world):
		var p: Variant = navigation.world.get("player")
		if p and is_instance_valid(p) and p.has_method("refresh_interaction_prompt"):
			p.refresh_interaction_prompt()


func _open_map() -> void:
	if not _is_map_available() or navigation.expanded:
		return
	_map_previous_mouse = Input.mouse_mode
	_map_previous_process = process_mode
	_map_owns_pause = not get_tree().paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	navigation.set_expanded(true)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_navigation()


func _close_map(restore_mouse := true) -> void:
	if not navigation.expanded:
		return
	navigation.set_expanded(false)
	if _map_owns_pause:
		get_tree().paused = false
	_map_owns_pause = false
	process_mode = _map_previous_process
	if restore_mouse and not OS.has_feature("web") and DisplayServer.window_is_focused() and _is_gameplay_mode():
		Input.mouse_mode = _map_previous_mouse
	elif not restore_mouse or OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _pause_active:
		pause_menu.show_section()
	_refresh_navigation()


func _input(event: InputEvent) -> void:
	if navigation.expanded:
		if event.is_action_pressed("map_toggle") or event.is_action_pressed("pause_menu") or event.is_action_pressed("ui_cancel"):
			_close_map()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("hud_toggle"):
			if not _pause_active:
				_hud_hidden = true
			_close_map()
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and navigation.handle_atlas_key(event):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_menu") or (_pause_active and event.is_action_pressed("ui_cancel")):
		if _pause_active:
			pause_menu.back()
		elif _journal_panel.visible:
			toggle_journal()
		elif not _home_screen.visible and not _loading_active and GameState.player_mode != GameState.PlayerMode.MENU:
			_open_pause()
		else:
			return
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _pause_active:
		return
	if event.is_action_pressed("map_toggle") and navigation.visible:
		_open_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("hud_toggle") and GameState.player_mode != GameState.PlayerMode.MENU:
		_hud_hidden = not _hud_hidden
		_on_player_mode_changed(GameState.player_mode)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J and _is_gameplay_mode() and not CinematicDirector.is_playing:
		toggle_journal()
		get_viewport().set_input_as_handled()


func _open_pause() -> void:
	if _pause_active or navigation.expanded:
		return
	_pause_active = true
	move_child(pause_menu,-1)
	_pause_previous_process = process_mode
	_pause_previous_mouse = Input.mouse_mode
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.enter_pause_music()
	pause_menu.show_section()
	_refresh_navigation()


func _pause_to_map() -> void:
	if not _is_map_available():
		return
	pause_menu.hide()
	_open_map()


func _resume_pause() -> void:
	if navigation.expanded:
		_close_map()
	_pause_active = false
	pause_menu.hide()
	AudioManager.exit_pause_music()
	get_tree().paused = false
	process_mode = _pause_previous_process
	if not OS.has_feature("web") and DisplayServer.window_is_focused():
		Input.mouse_mode = _pause_previous_mouse
	_refresh_navigation()


func _leave_pause(destination: String) -> void:
	_pause_active = false
	pause_menu.hide()
	pause_menu.leave(get_tree(),destination)


func _is_gameplay_mode() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT or GameState.player_mode == GameState.PlayerMode.IN_VEHICLE


func _on_player_mode_changed(_new_mode: int) -> void:
	if _ambient_toast_panel and _new_mode!=GameState.PlayerMode.ON_FOOT: _end_exchange()
	_refresh_navigation()
	if not _is_gameplay_mode():
		if _prompt_label:
			_prompt_label.visible = false
			_prompt_label.text = ""
		if _ambient_toast_panel:
			_ambient_toast_panel.visible = false
		_toast_timer = 0.0


func _process(delta: float) -> void:
	_refresh_combat_hud()
	if _pause_active or navigation.expanded:
		return
	_map_refresh_time += delta
	if _map_refresh_time >= 0.3:
		_map_refresh_time = 0.0
		if _place_label and _is_gameplay_mode() and not navigation.expanded:
			var here := navigation.live_position()
			if here.is_finite():
				var place := navigation.catalog.nearest(here, navigation.is_chapter_map())
				_place_label.text = str(place.get("name", navigation.region_name()))
	if _launch_timer > 0.0:
		_launch_timer -= delta
		if _launch_timer <= 0.0 and _launch_overlay:
			_launch_overlay.visible = false

	if _title_card_timer > 0.0:
		_title_card_timer -= delta
		if _title_card_timer <= 0.0 and _title_card_overlay:
			_title_card_overlay.visible = false

	if _loading_active and _launch_timer <= 0.0:
		_loading_elapsed += delta
		var raw_p := clampf(_loading_elapsed / _loading_duration, 0.0, 1.0)
		var eased_p := raw_p * raw_p * (3.0 - 2.0 * raw_p)
		_loading_bar.value = eased_p * 100.0
		if _loading_bg and not AccessibilityManager.reduced_motion:
			var l_sc := 1.02 + eased_p * 0.055
			_loading_bg.scale = Vector2(l_sc, l_sc)
		if _loading_duration >= 2.0:
			if raw_p < 0.35:
				_loading_status.text = _loading_base_status
			elif raw_p < 0.75:
				_loading_status.text = _loading_base_status + "  ·  Synchronizing 3D character rigs & audio buses..."
			else:
				_loading_status.text = _loading_base_status + "  ·  Ready."
			if _loading_curtain:
				var fade_in_a := clampf(1.0 - (_loading_elapsed / 0.55), 0.0, 1.0) * 0.88
				var fade_out_a := clampf((_loading_elapsed - (_loading_duration - 0.55)) / 0.55, 0.0, 1.0) * 0.92
				_loading_curtain.color.a = maxf(fade_in_a, fade_out_a)
		if _loading_elapsed >= _loading_duration:
			_loading_active = false
			_loading_overlay.visible = false
			if _loading_callback.is_valid():
				_loading_callback.call()

	if _home_screen and _home_screen.visible and _home_bg and not AccessibilityManager.reduced_motion:
		_home_zoom_time += delta * 0.22
		var sc := 1.03 + sin(_home_zoom_time) * 0.025
		_home_bg.scale = Vector2(sc, sc)

	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			_subtitle_panel.visible = false

	if _toast_timer > 0.0:
		if is_instance_valid(_speaker_npc) and (_speaker_npc.alarm>0 or _speaker_npc.busy or not is_instance_valid(_listener) or _listener.global_position.distance_to(_speaker_npc.global_position)>6):
			_end_exchange()
		else:
			_toast_timer -= delta
			if _toast_timer<=0:
				if not _answer.is_empty(): _reply()
				else: _end_exchange()

	if _morality_note_timer > 0.0 and _morality_note_panel:
		_morality_note_timer -= delta
		if _morality_note_timer <= 0.0:
			_morality_note_panel.visible = false
		elif not AccessibilityManager.reduced_motion and _morality_note_timer < 0.75:
			_morality_note_panel.modulate.a = clampf(_morality_note_timer / 0.75, 0.0, 1.0)


func _make_card_style(bg_col: Color, border_col: Color = Color(0.88, 0.62, 0.24, 0.45)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	return sb


func _build_ui() -> void:
	_combat_hud_panel = PanelContainer.new()
	_combat_hud_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_combat_hud_panel.offset_left = -300
	_combat_hud_panel.offset_right = -18
	_combat_hud_panel.offset_top = -52
	_combat_hud_panel.offset_bottom = -18
	_combat_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat_hud_panel.add_theme_stylebox_override("panel",_make_card_style(Color(.08,.11,.16,.82)))
	_combat_hud_label = Label.new()
	_combat_hud_label.add_theme_font_size_override("font_size",14)
	_combat_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combat_hud_panel.add_child(_combat_hud_label)
	add_child(_combat_hud_panel)
	_combat_hud_panel.hide()
	# Nightmare atmosphere vignette (non-strobing, accessibility-scaled)
	_nightmare_vignette = ColorRect.new()
	_nightmare_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nightmare_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nightmare_vignette.color = Color(0.03, 0.05, 0.09, 0.0)
	add_child(_nightmare_vignette)

	# Objective banner (top-right, padded)
	_obj_panel = PanelContainer.new()
	_obj_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_obj_panel.offset_left = -520
	_obj_panel.offset_top = 14
	_obj_panel.offset_right = -16
	_obj_panel.offset_bottom = 58
	_obj_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.82)))
	add_child(_obj_panel)
	var obj_margin := MarginContainer.new()
	obj_margin.add_theme_constant_override("margin_left", 14)
	obj_margin.add_theme_constant_override("margin_right", 14)
	obj_margin.add_theme_constant_override("margin_top", 6)
	obj_margin.add_theme_constant_override("margin_bottom", 6)
	_obj_panel.add_child(obj_margin)
	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective_label.text = "Requiem to Die For — 1976 Puerto Solís"
	obj_margin.add_child(_objective_label)

	# Interaction prompt
	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -260
	_prompt_label.offset_right = 260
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
	_ambient_toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ambient_toast_panel.offset_top = -254
	_ambient_toast_panel.offset_bottom = -194
	_ambient_toast_panel.visible = false
	_ambient_toast_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.88)))
	add_child(_ambient_toast_panel)
	_ambient_toast_label = Label.new()
	_ambient_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ambient_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ambient_toast_label.add_theme_font_size_override("font_size",19)
	_ambient_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ambient_toast_panel.add_child(_ambient_toast_label)
	_ambient_toast_panel.get_theme_stylebox("panel").set_content_margin_all(12)

	# Subtitle panel
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle_panel.offset_left = -460
	_subtitle_panel.offset_right = 460
	_subtitle_panel.offset_top = -110
	_subtitle_panel.offset_bottom = -28
	_subtitle_panel.visible = false
	_subtitle_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.06, 0.08, 0.12, 0.86)))
	add_child(_subtitle_panel)
	_subtitle_label = Label.new()
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_panel.add_child(_subtitle_label)

	# Skip cinematic hint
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

	# Minimal Contextual Exploration & Driving HUD (bottom-left)
	_status_panel = PanelContainer.new()
	_status_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_status_panel.offset_left = 16
	_status_panel.offset_right = 254
	_status_panel.offset_top = -207
	_status_panel.offset_bottom = -16
	_status_panel.visible = false
	_status_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.11, 0.16, 0.82)))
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

	_place_label = Label.new()
	_place_label.text = "Puerto Solís"
	_place_label.add_theme_font_size_override("font_size", 15)
	_place_label.modulate = Color("#f4c95d")
	_status_box.add_child(_place_label)

	_clock_label = Label.new()
	_clock_label.add_theme_font_size_override("font_size", 13)
	_clock_label.text = "02:30 PM · Clear"
	_status_box.add_child(_clock_label)

	_health_value = Label.new()
	_health_value.add_theme_font_size_override("font_size", 13)
	_status_box.add_child(_health_value)
	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.custom_minimum_size = Vector2(180, 10)
	_health_bar.modulate = Color("#d96b5f")
	_status_box.add_child(_health_bar)

	_stamina_value = Label.new()
	_stamina_value.add_theme_font_size_override("font_size", 13)
	_status_box.add_child(_stamina_value)
	_stamina_bar = ProgressBar.new()
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(180, 8)
	_stamina_bar.modulate = Color("#78b89a")
	_status_box.add_child(_stamina_bar)

	_vehicle_hud_label = Label.new()
	_vehicle_hud_label.add_theme_font_size_override("font_size", 13)
	_vehicle_hud_label.visible = false
	_status_box.add_child(_vehicle_hud_label)

	_build_home_screen()
	_build_chapter_select()
	_build_controls_modal()
	_build_credits_modal()
	_build_content_warning()
	_build_accessibility_menu()
	_build_journal_panel()
	_build_morality_notification()
	_build_mission_complete_panel()
	_build_loading_overlay()
	_build_launch_overlay()
	_build_title_card_overlay()


func _build_launch_overlay() -> void:
	_launch_overlay = Control.new()
	_launch_overlay.name = "BrandedLaunchOverlay"
	_launch_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_launch_overlay.visible = false
	add_child(_launch_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.063, 0.078, 0.102, 1.0)
	_launch_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_launch_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	var logo := TextureRect.new()
	logo.custom_minimum_size = Vector2(210, 210)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/ui/requiem_logo_mark.png"):
		logo.texture = load("res://assets/ui/requiem_logo_mark.png")
	vbox.add_child(logo)

	var lbl := Label.new()
	lbl.text = "REQUIEM TO DIE FOR"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 32)
	lbl.modulate = Color(0.92, 0.78, 0.44, 1.0)
	vbox.add_child(lbl)

	var sub := Label.new()
	sub.text = "1976 · PUERTO SOLÍS"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.modulate = Color(0.74, 0.78, 0.84, 0.85)
	vbox.add_child(sub)


func _build_title_card_overlay() -> void:
	_title_card_overlay = Control.new()
	_title_card_overlay.name = "CinematicTitleCard"
	_title_card_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_card_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_overlay.visible = false
	add_child(_title_card_overlay)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.04, 0.06, 0.09, 0.36)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_overlay.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	center.add_child(vbox)

	_title_card_main = Label.new()
	_title_card_main.text = "PRELUDE BEFORE STORM"
	_title_card_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_main.add_theme_font_size_override("font_size", 46)
	_title_card_main.modulate = Color(0.97, 0.94, 0.86, 1.0)
	vbox.add_child(_title_card_main)

	_title_card_sub = Label.new()
	_title_card_sub.text = "Puerto Solís · Spring 1976"
	_title_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_sub.add_theme_font_size_override("font_size", 18)
	_title_card_sub.modulate = Color(0.92, 0.74, 0.38, 1.0)
	vbox.add_child(_title_card_sub)


func _build_home_screen() -> void:
	_home_screen = Control.new()
	_home_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home_screen.visible = false
	add_child(_home_screen)

	# Full-bleed Nano Banana Key Art backdrop (with graceful dark coastal fallback if missing)
	var fallback_bg := ColorRect.new()
	fallback_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	fallback_bg.color = Color(0.08, 0.13, 0.19, 1.0)
	_home_screen.add_child(fallback_bg)

	_home_bg = TextureRect.new()
	_home_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_home_bg.pivot_offset = Vector2(640, 360)
	if ResourceLoader.exists("res://assets/ui/backgrounds/bg_home_screen.png"):
		_home_bg.texture = load("res://assets/ui/backgrounds/bg_home_screen.png")
	_home_screen.add_child(_home_bg)

	# Atmospheric dark left gradient panel for crisp typography legibility
	var left_scrim := ColorRect.new()
	left_scrim.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_scrim.offset_right = 520
	left_scrim.color = Color(0.05, 0.08, 0.13, 0.80)
	_home_screen.add_child(left_scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.offset_right = 500
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_bottom", 42)
	_home_screen.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var era_lbl := Label.new()
	era_lbl.text = "PUERTO SOLÍS · SPRING 1976"
	era_lbl.add_theme_font_size_override("font_size", 13)
	era_lbl.modulate = Color(0.92, 0.72, 0.36, 1.0)
	vbox.add_child(era_lbl)

	var title := Label.new()
	title.text = "REQUIEM\nTO DIE FOR"
	title.add_theme_font_size_override("font_size", 44)
	title.modulate = Color(0.96, 0.94, 0.89, 1.0)
	vbox.add_child(title)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(220, 2)
	divider.color = Color(0.88, 0.62, 0.24, 0.85)
	vbox.add_child(divider)

	var tagline := Label.new()
	tagline.text = "A Cinematic Open-World Narrative · v0.8 (60 FPS Locked)"
	tagline.add_theme_font_size_override("font_size", 13)
	tagline.modulate = Color(0.78, 0.82, 0.86, 0.92)
	vbox.add_child(tagline)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(spacer)

	_add_home_button(vbox, "Start Mission 01: Prelude Before Storm", true, func() -> void:
		_launch_mission_with_loading("MISSION 01: PRELUDE BEFORE STORM", "Arriving at Puerto Solís Coastal Terminal...", func() -> void:
			_home_screen.visible = false
			start_mission_requested.emit()
		)
	)

	_continue_btn = _add_home_button(vbox, "Continue Saved Checkpoint", false, func() -> void:
		_launch_mission_with_loading("RESUMING STORY", "Restoring Puerto Solís checkpoint...", func() -> void:
			_home_screen.visible = false
			continue_requested.emit()
		)
	)
	_continue_btn.disabled = not SaveManager.has_save()

	_add_home_button(vbox, "Chapter Select (Missions 01–02)", false, func() -> void:
		_chapter_panel.visible = true
	)
	_add_home_button(vbox, "Watch Opening Cinematic (Vietnam 1969)", false, func() -> void:
		_home_screen.visible = false
		replay_opening_cinematic_requested.emit()
	)
	_add_home_button(vbox, "Controls & Accessibility", false, func() -> void:
		_controls_panel.visible = true
	)
	_add_home_button(vbox, "Credits & Licenses", false, func() -> void:
		_credits_panel.visible = true
	)

	if not OS.has_feature("web"):
		_add_home_button(vbox, "Quit to Desktop", false, func() -> void:
			get_tree().quit()
		)


func _add_home_button(parent: VBoxContainer, text: String, primary: bool, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = "  " + text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(360, 42)
	btn.add_theme_font_size_override("font_size", 15)
	var normal_bg := Color(0.78, 0.36, 0.18, 0.92) if primary else Color(0.11, 0.16, 0.23, 0.85)
	var hover_bg := Color(0.88, 0.44, 0.22, 1.0) if primary else Color(0.18, 0.27, 0.38, 0.95)
	btn.add_theme_stylebox_override("normal", _make_card_style(normal_bg))
	btn.add_theme_stylebox_override("hover", _make_card_style(hover_bg, Color(0.96, 0.78, 0.42, 0.9)))
	btn.add_theme_stylebox_override("pressed", _make_card_style(hover_bg))
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn


func _launch_mission_with_loading(title_text: String, status_text: String, cb: Callable) -> void:
	show_loading_screen(title_text, status_text, 3.8, cb)


func _build_loading_overlay() -> void:
	_loading_overlay = Control.new()
	_loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_overlay.visible = false
	add_child(_loading_overlay)

	var dark_bg := ColorRect.new()
	dark_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark_bg.color = Color(0.05, 0.07, 0.10, 1.0)
	_loading_overlay.add_child(dark_bg)

	_loading_bg = TextureRect.new()
	_loading_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_loading_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_loading_bg.pivot_offset = Vector2(640, 360)
	if ResourceLoader.exists("res://assets/ui/backgrounds/bg_loading_split_memory.png"):
		_loading_bg.texture = load("res://assets/ui/backgrounds/bg_loading_split_memory.png")
	elif ResourceLoader.exists("res://assets/ui/backgrounds/bg_loading_screen.png"):
		_loading_bg.texture = load("res://assets/ui/backgrounds/bg_loading_screen.png")
	_loading_overlay.add_child(_loading_bg)

	# Top subtle cinematic letterbox bar + bottom deep editorial gradient scrim
	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 44
	top_bar.color = Color(0.03, 0.04, 0.06, 0.72)
	_loading_overlay.add_child(top_bar)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	scrim.offset_top = -236
	scrim.color = Color(0.04, 0.06, 0.09, 0.90)
	_loading_overlay.add_child(scrim)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	m.offset_top = -222
	m.add_theme_constant_override("margin_left", 68)
	m.add_theme_constant_override("margin_right", 68)
	m.add_theme_constant_override("margin_bottom", 26)
	_loading_overlay.add_child(m)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	m.add_child(box)

	_loading_epigraph = Label.new()
	_loading_epigraph.text = "\"Some wars end on paper. Others follow you home.\"  —  Puerto Solís, Spring 1976"
	_loading_epigraph.add_theme_font_size_override("font_size", 13)
	_loading_epigraph.modulate = Color(0.85, 0.82, 0.75, 0.85) # Aged Ivory #D9D2C0
	box.add_child(_loading_epigraph)

	_loading_title = Label.new()
	_loading_title.text = "REQUIEM TO DIE FOR"
	_loading_title.add_theme_font_size_override("font_size", 26)
	_loading_title.modulate = Color(0.93, 0.73, 0.40, 1.0) # Filtered Amber #C68B46
	box.add_child(_loading_title)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color(0.78, 0.55, 0.27, 0.45)
	box.add_child(rule)

	_loading_status = Label.new()
	_loading_status.text = "Preparing 1976 Puerto Solís..."
	_loading_status.add_theme_font_size_override("font_size", 14)
	_loading_status.modulate = Color(0.88, 0.86, 0.81, 0.96)
	box.add_child(_loading_status)

	_loading_bar = ProgressBar.new()
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(0, 10)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.12, 0.14, 0.17, 0.92)
	bar_bg.set_corner_radius_all(3)
	var bar_fg := StyleBoxFlat.new()
	bar_fg.bg_color = Color(0.78, 0.55, 0.27, 0.96)
	bar_fg.set_corner_radius_all(3)
	_loading_bar.add_theme_stylebox_override("background", bar_bg)
	_loading_bar.add_theme_stylebox_override("fill", bar_fg)
	box.add_child(_loading_bar)

	_loading_tip = Label.new()
	_loading_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loading_tip.add_theme_font_size_override("font_size", 13)
	_loading_tip.modulate = Color(0.76, 0.80, 0.84, 0.90)
	box.add_child(_loading_tip)

	_loading_curtain = ColorRect.new()
	_loading_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_curtain.color = Color(0.03, 0.04, 0.06, 0.0)
	_loading_overlay.add_child(_loading_curtain)


func _select_chapter(chapter: Dictionary) -> void:
	_chapter_panel.hide()
	_launch_mission_with_loading(str(chapter.title).to_upper(), "Loading Puerto Solís...", func() -> void:
		_home_screen.hide()
		chapter_requested.emit(chapter.id)
	)


func _build_chapter_select() -> void:
	_chapter_panel = _make_modal("Chapter Select — 16-Mission Campaign", Vector2(560, 360))
	var vbox: VBoxContainer = _chapter_panel.get_node("Margin/Box")

	for chapter in MissionManager.campaign_manifest.missions:
		if chapter.has("runtime"):
			var caption := "Mission %02d: %s (Playable)" % [int(chapter.number), chapter.title]
			_add_home_button(vbox, caption, int(chapter.number) == 1, _select_chapter.bind(chapter))

	var upcoming := Label.new()
	upcoming.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	upcoming.text = "Upcoming Chapters: Mission 03 (Harbor Timetable) through Mission 16 (Warsaw Morning) — tracked in campaign_manifest.json."
	vbox.add_child(upcoming)

	var btn_close := Button.new()
	btn_close.text = "Back"
	btn_close.pressed.connect(func() -> void: _chapter_panel.visible = false)
	vbox.add_child(btn_close)


func _build_controls_modal() -> void:
	_controls_panel = _make_modal("Controls & Accessibility", Vector2(560, 400))
	var vbox: VBoxContainer = _controls_panel.get_node("Margin/Box")

	var txt := Label.new()
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.text = (
		"ON FOOT:  [WASD] Move · [Alt] Walk · [C] Crouch · [Shift] Sprint · [Space] Jump\nCLIMB: [E] Mount/release · [W/S] Up/down · [E] Ride/release zipline\nSWIM: [C] Dive · [Space] Surface\n"
		+ "CAMERA:   [Mouse] Orbit · [Q] Switch Shoulder · [V] First-Person / Cockpit View\n"
		+ "WORLD:    [E] Interact / Talk / Open Door / Enter Car · [F] Exit Car\n"
		+ "VEHICLE:  [Space] Handbrake · [R] 1976 AM Radio · [L] Headlights · [K] Wipers\n"
		+ "SYSTEM:   [Space] Skip Cinematic · [M] Atlas · [J] Journal · [H] Minimal HUD · [Esc] Accessibility · [F3] Diagnostics"
	)
	vbox.add_child(txt)

	var btn_acc := Button.new()
	btn_acc.text = "Open Full Accessibility & Audio Sliders"
	btn_acc.pressed.connect(func() -> void:
		_controls_panel.visible = false
		_accessibility_panel.visible = true
	)
	vbox.add_child(btn_acc)

	var btn_close := Button.new()
	btn_close.text = "Back"
	btn_close.pressed.connect(func() -> void: _controls_panel.visible = false)
	vbox.add_child(btn_close)


func _build_credits_modal() -> void:
	_credits_panel = _make_modal("Credits & Open-Source Licenses", Vector2(560, 380))
	var vbox: VBoxContainer = _credits_panel.get_node("Margin/Box")

	var txt := Label.new()
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.text = (
		"Requiem to Die For — Original 1976 Puerto Solís Narrative Game\n"
		+ "Engine: Godot 4.8.stable (Forward+ Desktop / GL Compatibility WebGL2)\n\n"
		+ "3D Base Human Topology: MakeHuman Community (CC0 1.0 Public Domain)\n"
		+ "PBR Surface Textures: Poly Haven Open API (CC0 1.0 Public Domain)\n"
		+ "Field Audio: Wikimedia Commons Open API (Public Domain / CC BY-SA 3.0)\n"
		+ "Offline Neural Voice Acting: Rhasspy Piper TTS (en_US ONNX) + Web Speech API\n"
		+ "Full provenance manifest: ASSET_REGISTRY.json & LICENSES.md"
	)
	vbox.add_child(txt)

	var btn_close := Button.new()
	btn_close.text = "Back"
	btn_close.pressed.connect(func() -> void: _credits_panel.visible = false)
	vbox.add_child(btn_close)


func _make_modal(title_text: String, sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -sz.x * 0.5
	p.offset_right = sz.x * 0.5
	p.offset_top = -sz.y * 0.5
	p.offset_bottom = sz.y * 0.5
	p.visible = false
	p.add_theme_stylebox_override("panel", _make_card_style(Color(0.06, 0.09, 0.14, 0.96)))
	add_child(p)

	var m := MarginContainer.new()
	m.name = "Margin"
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	p.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.name = "Box"
	vbox.add_theme_constant_override("separation", 12)
	m.add_child(vbox)

	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.modulate = Color(0.95, 0.84, 0.56, 1.0)
	vbox.add_child(title)
	return p


func _build_content_warning() -> void:
	_content_warning_panel = _make_modal("Requiem to Die For — Content & Accessibility Notice", Vector2(640, 340))
	var vbox: VBoxContainer = _content_warning_panel.get_node("Margin/Box")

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
	btn_acc.pressed.connect(func() -> void: _accessibility_panel.visible = true)
	btn_row.add_child(btn_acc)

	var btn_ok := Button.new()
	btn_ok.text = "Continue to Home Screen"
	btn_ok.pressed.connect(func() -> void:
		AccessibilityManager.update_setting("content_warnings_acknowledged", true)
		_content_warning_panel.visible = false
	)
	btn_row.add_child(btn_ok)


func _build_accessibility_menu() -> void:
	_accessibility_panel = _make_modal("Accessibility & Audio Settings", Vector2(560, 490))
	var vbox: VBoxContainer = _accessibility_panel.get_node("Margin/Box")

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
	btn_close.pressed.connect(func() -> void: _accessibility_panel.visible = false)
	vbox.add_child(btn_close)


func _build_mission_complete_panel() -> void:
	_mission_complete_panel = _make_modal("MISSION COMPLETE", Vector2(560, 380))
	_completion.bind(_mission_complete_panel, chapter_requested.emit, replay_prologue_requested.emit, replay_epilogue_requested.emit, show_home)


func show_home() -> void:
	_continue_btn.disabled = not SaveManager.has_save()
	GameState.set_mode(GameState.PlayerMode.MENU)
	_home_screen.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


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
	if text.is_empty() or not _is_gameplay_mode() or CinematicDirector.is_playing or _hud_hidden or _pause_active or navigation.expanded or _journal_panel.visible or _accessibility_panel.visible:
		_prompt_label.text = ""
		_prompt_label.visible = false
		return
	_prompt_label.text = text
	_prompt_label.visible = true


var overheard := false

func context_label(label: Label) -> void:
	add_child(label)
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.offset_left = -342
	label.offset_right = 342
	label.offset_top = 78
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",15)
	label.modulate = Color("#fff2ce")

var _speaker_npc
var _listener
var _answer := ""
var _reply_mood := "thoughtful"

func _end_exchange() -> void:
	for actor in [_speaker_npc,_listener]:
		if is_instance_valid(actor) and actor.get("rig"):
			actor.rig.set_gaze_target(null)
			actor.rig.set_speaking(false)
			if actor!=_speaker_npc or actor.alarm<=0: actor.rig.set_expression("neutral")
	_speaker_npc = null
	_listener = null
	_answer = ""
	_toast_timer = 0
	_ambient_toast_panel.hide()

func _reply() -> void:
	_toast_timer = clampf(_answer.length()/15.0,2.25,7.5)
	_ambient_toast_label.text = "Wilhelm   ·   "+_answer
	_ambient_toast_label.modulate = Color("#ffda98")
	if is_instance_valid(_listener) and _listener.get("rig"):
		_listener.rig.set_expression(_reply_mood)
		_listener.rig.begin_speech(_answer,_toast_timer)
	_answer = ""

func show_overheard(line: String) -> void:
	if not AccessibilityManager.subtitles_enabled or CinematicDirector.is_playing: return
	overheard = true
	_ambient_toast_label.modulate = Color.WHITE
	_ambient_toast_label.text = line
	_ambient_toast_panel.visible = true
	_toast_timer = 3.2

func end_overheard() -> void:
	if overheard:
		overheard = false
		_toast_timer = 0
		_ambient_toast_panel.hide()

func show_ambient_exchange(npc_line: String, wilhelm_reply: String, npc=null, player=null, data: Dictionary={}) -> void:
	if CinematicDirector.is_playing: return
	_end_exchange()
	overheard = false
	_speaker_npc = npc
	_listener = player
	_answer = wilhelm_reply
	_reply_mood = data.get("reply_emotion","thoughtful")
	_toast_timer = clampf(npc_line.length()/15.0,2.25,8)
	_ambient_toast_label.text = npc_line
	_ambient_toast_label.modulate = Color.WHITE
	_ambient_toast_panel.visible = AccessibilityManager.subtitles_enabled
	if npc and npc.rig:
		npc.rig.set_expression(data.get("emotion","calm_polite"))
		npc.rig.set_gaze_target(player)
		npc.rig.begin_speech(npc_line.get_slice(": ",1),_toast_timer)
	if player and player.get("rig"):
		player.rig.set_expression("thoughtful")
		player.rig.set_gaze_target(npc)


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
	if _prompt_label:
		_prompt_label.visible = false
		_prompt_label.text = ""


func _on_cinematic_started(_seq_id: String) -> void:
	_end_exchange()
	_skip_hint_label.visible = true
	_prompt_label.visible = false
	_prompt_label.text = ""
	if _ambient_toast_panel:
		_ambient_toast_panel.visible = false
	_toast_timer = 0.0
	_refresh_navigation()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_cinematic_finished(_seq_id: String, skipped: bool) -> void:
	_skip_hint_label.visible = false
	_prompt_label.visible = false
	_prompt_label.text = ""
	if _ambient_toast_panel:
		_ambient_toast_panel.visible = false
	_toast_timer = 0.0
	if skipped and _subtitle_panel:
		_subtitle_panel.visible = false
		_subtitle_timer = 0.0
	_refresh_navigation()
	set_nightmare_overlay(false)


func _on_health_changed(current: float, _max_v: float, _injury: int) -> void:
	if _health_bar:
		_health_bar.max_value = maxf(_max_v, 1.0)
		_health_bar.value = current
		_health_value.text = "Health  %d / %d" % [roundi(current), roundi(_max_v)]


func _on_stamina_changed(current: float, _max_v: float) -> void:
	if _stamina_bar:
		_stamina_bar.max_value = maxf(_max_v, 1.0)
		_stamina_bar.value = current
		_stamina_value.text = "Stamina  %d / %d" % [roundi(current), roundi(_max_v)]


func _on_time_changed(_h: float, formatted: String) -> void:
	if _clock_label:
		var reg := navigation.region_name() if is_instance_valid(navigation) else "Puerto Solís"
		_clock_label.text = "%s · %s · %s" % [reg, formatted, TimeWeatherManager.get_weather_name()]


func _on_weather_cycled_manually(_w: int, weather_name: String) -> void:
	_on_time_changed(TimeWeatherManager.time_of_day_hours, TimeWeatherManager.get_formatted_clock())
	show_morality_notification("Weather: " + weather_name)


func set_vehicle_camera_hud(is_cockpit: bool, speed_kmh: float, gear: String, dmg: float) -> void:
	_is_cockpit_mode = is_cockpit
	if not _vehicle_hud_label:
		return
	if GameState.player_mode != GameState.PlayerMode.IN_VEHICLE:
		_vehicle_hud_label.visible = false
		return
	if is_cockpit:
		_vehicle_hud_label.visible = dmg > 25.0
		_vehicle_hud_label.text = "Condition: %d%%" % int(100.0 - dmg)
	else:
		_vehicle_hud_label.visible = true
		_vehicle_hud_label.text = "%d km/h · Gear %s · Cond %d%%" % [int(speed_kmh), gear, int(100.0 - dmg)]


func show_completion(mission_id: String, next_id: String) -> void:
	_completion.show_result(mission_id, next_id)


func dismiss_intro() -> void:
	_launch_timer = 0.0
	_loading_active = false
	if _prompt_label:
		_prompt_label.visible = false
		_prompt_label.text = ""
	if _ambient_toast_panel:
		_ambient_toast_panel.visible = false
	_toast_timer = 0.0
	for panel in [_launch_overlay, _loading_overlay, _home_screen, _content_warning_panel]:
		panel.hide()


func _exit_tree() -> void:
	if _pause_active:
		get_tree().paused = false
		_pause_active = false
	if _map_owns_pause:
		get_tree().paused = false
		_map_owns_pause = false
	if MoralityManager.notification_requested.is_connected(show_morality_notification):
		MoralityManager.notification_requested.disconnect(show_morality_notification)
	if MoralityManager.morality_changed.is_connected(_on_morality_state_changed):
		MoralityManager.morality_changed.disconnect(_on_morality_state_changed)
	if MoralityManager.reward_claimed.is_connected(_on_reward_ledger_changed):
		MoralityManager.reward_claimed.disconnect(_on_reward_ledger_changed)
	if MoralityManager.reward_consumed.is_connected(_on_reward_consumed_ui):
		MoralityManager.reward_consumed.disconnect(_on_reward_consumed_ui)


func _build_morality_notification() -> void:
	# Restrained, non-arcade notification bar (no glowing icons, no flashing bars)
	_morality_note_panel = PanelContainer.new()
	_morality_note_panel.name = "MoralityNotificationPanel"
	_morality_note_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_morality_note_panel.offset_left = -210
	_morality_note_panel.offset_top = 112
	_morality_note_panel.offset_right = 210
	_morality_note_panel.offset_bottom = 148
	_morality_note_panel.visible = false
	_morality_note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_morality_note_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.07, 0.09, 0.13, 0.84), Color(0.76, 0.68, 0.52, 0.35)))
	add_child(_morality_note_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	_morality_note_panel.add_child(m)

	_morality_note_label = Label.new()
	_morality_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_morality_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_morality_note_label.modulate = Color(0.90, 0.87, 0.80, 0.96)
	m.add_child(_morality_note_label)


func show_morality_notification(message: String) -> void:
	if message.is_empty() or not _morality_note_panel or not _morality_note_label:
		return
	var font_px := int(round(14.0 * AccessibilityManager.subtitle_scale))
	_morality_note_label.add_theme_font_size_override("font_size", font_px)
	_morality_note_label.text = message
	_morality_note_panel.modulate.a = 1.0
	_morality_note_panel.visible = true
	_morality_note_timer = 4.6


func _build_journal_panel() -> void:
	_journal_panel = _make_modal("Wilhelm's Journal — The War Within (1976)", Vector2(620, 470))
	var vbox: VBoxContainer = _journal_panel.get_node("Margin/Box")

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 300
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	vbox.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(entries)

	_journal_summary_label = Label.new()
	_journal_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal_summary_label.add_theme_font_size_override("font_size", 13)
	entries.add_child(_journal_summary_label)

	var sep := Label.new()
	sep.text = "Physical Gifts & Provisions"
	sep.modulate = Color(0.92, 0.76, 0.42, 1.0)
	sep.add_theme_font_size_override("font_size", 14)
	entries.add_child(sep)

	_journal_rewards_box = VBoxContainer.new()
	_journal_rewards_box.add_theme_constant_override("separation", 6)
	entries.add_child(_journal_rewards_box)

	var btn_close := Button.new()
	btn_close.text = "Close Journal [J]"
	btn_close.pressed.connect(toggle_journal)
	vbox.add_child(btn_close)


func toggle_journal() -> void:
	if navigation.expanded:
		_close_map()
	if not _journal_panel:
		return
	_journal_panel.visible = not _journal_panel.visible
	if _journal_panel.visible:
		if _ambient_toast_panel:
			_ambient_toast_panel.visible = false
		_refresh_journal()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not OS.has_feature("web") and _is_gameplay_mode() and DisplayServer.window_is_focused():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_refresh_navigation()


func _refresh_journal() -> void:
	if not _journal_summary_label or not _journal_rewards_box:
		return
	var s := MoralityManager.get_journal_summary()
	var h_tier: Dictionary = s.get("humanity_tier", {})
	var r_tier: Dictionary = s.get("regression_tier", {})
	var mods: Dictionary = s.get("combat_modifiers", {})
	var choices: Array = s.get("choices", [])
	var cons: Array = s.get("consequences", [])

	var choice_text := "None recorded yet."
	if not choices.is_empty():
		var recent := choices.slice(maxi(0, choices.size() - 5), choices.size())
		choice_text = "• " + "\n• ".join(recent)

	var cons_text := "None." if cons.is_empty() else ", ".join(cons)
	_journal_summary_label.text = (
		"Humanity: %d / 100 — %s\n" % [int(s["humanity"]), str(h_tier.get("label", ""))]
		+ "Regression: %d / 100 — %s\n" % [int(s["regression"]), str(r_tier.get("label", ""))]
		+ "Combat Conditioning (when authorized): Handling +%.0f%% | Reload +%.0f%% | Authorized: %s\n\n" % [
			float(mods.get("weapon_handling_speed_bonus", 0.0)) * 100.0,
			float(mods.get("reload_speed_bonus", 0.0)) * 100.0,
			"Yes" if bool(mods.get("combat_authorized", false)) else "No",
		]
		+ ("%s\n\n" % str(s.get("community_favor","")) if not str(s.get("community_favor","")).is_empty() else "")
		+ "Recent Choices:\n%s\n\n" % choice_text
		+ "Lasting Consequences: %s" % cons_text
	)

	for ch in _journal_rewards_box.get_children():
		_journal_rewards_box.remove_child(ch)
		ch.queue_free()

	var ledger: Dictionary = s.get("reward_ledger", {})
	if ledger.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No gifts or provisions recorded yet."
		empty_lbl.add_theme_font_size_override("font_size", 13)
		_journal_rewards_box.add_child(empty_lbl)
		return

	for rid in ledger.keys():
		var item: Dictionary = ledger[rid]
		var cnt := int(item.get("count", 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.text = "%s (x%d)" % [str(item.get("label", rid)), cnt]
		row.add_child(lbl)
		if str(item.get("type", "")) == "consumable" and cnt > 0:
			var btn := Button.new()
			btn.text = "Consume (+%.0f HP / +%.0f Stam)" % [float(item.get("health_restore", 0.0)), float(item.get("stamina_restore", 0.0))]
			var reward_key := str(rid)
			btn.pressed.connect(func() -> void:
				MoralityManager.consume_reward(reward_key)
				_refresh_journal()
			)
			row.add_child(btn)
		_journal_rewards_box.add_child(row)


func _on_morality_state_changed(_h: int, _r: int, _eid: String, _act: String) -> void:
	if _journal_panel and _journal_panel.visible:
		_refresh_journal()


func _on_reward_ledger_changed(_rid: String, _mode: String) -> void:
	if _journal_panel and _journal_panel.visible:
		_refresh_journal()


func _on_reward_consumed_ui(_rid: String, _hg: float, _sg: float) -> void:
	if _journal_panel and _journal_panel.visible:
		_refresh_journal()


func _refresh_combat_hud() -> void:
	if not is_instance_valid(_combat_hud_panel): return
	_combat_hud_panel.hide()
	if GameState.player_mode != GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing or _hud_hidden or _pause_active or navigation.expanded or _journal_panel.visible or _accessibility_panel.visible or not is_instance_valid(navigation.world): return
	var p: Variant = navigation.world.get("player")
	if not is_instance_valid(p) or not p.get("weapons") or not p.get("melee") or p.get("swimming") or is_instance_valid(p.get("climbing_route")): return
	if p.weapons.index == 0 and p.melee.state == 0 and not is_instance_valid(p.melee.lock_target): return
	_combat_hud_label.text = p.weapons.hud_text()
	_combat_hud_panel.show()
