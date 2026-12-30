extends CanvasLayer
## Cinematic aperture, bounded player observation, explicit title actions and contributor credits.
signal start_requested
signal skip_requested
signal exploration_requested
signal pause_requested
const T := preload("res://scripts/ui/menu_theme.gd")
const HOLD_SECONDS := 0.65
var is_title_active := false
var _eyelid_rect: ColorRect
var _eyelid_mat: ShaderMaterial
var _title_root: Control
var _skip_lbl: Label
var _look_lbl: Label
var _hold_bar: ProgressBar
var _explore_button: Button
var _start_button: Button
var _arrival_status: Label
var _debounce_timer := 0.0
var _hold := 0.0
var _hold_blocked := false
var _title_fade := 0.0

func _ready() -> void:
	layer = 20
	var screen := Control.new()
	screen.theme = T.make_theme()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	_eyelid_rect = ColorRect.new()
	_eyelid_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eyelid_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyelid_mat = ShaderMaterial.new()
	_eyelid_mat.shader = preload("res://cinematics/opening/vfx/eyelid_vignette.gdshader")
	_eyelid_rect.material = _eyelid_mat
	screen.add_child(_eyelid_rect)
	var hints := VBoxContainer.new()
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hints.offset_left = -342
	hints.offset_right = -28
	hints.offset_top = -83
	hints.offset_bottom = -20
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(hints)
	_look_lbl = T.label("Mouse / right stick · Look around", 19, T.IVORY)
	_look_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hints.add_child(_look_lbl)
	var key_hint := "E"
	for binding in InputMap.action_get_events("cinematic_skip"):
		if binding is InputEventKey and binding.physical_keycode == KEY_SPACE:
			key_hint = "E / Space"
	_skip_lbl = T.label("Hold "+key_hint+" / X · Skip     Esc · Pause", 18, T.MUTED)
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hints.add_child(_skip_lbl)
	_hold_bar = ProgressBar.new()
	_hold_bar.custom_minimum_size.y = 4
	_hold_bar.show_percentage = false
	_hold_bar.add_theme_stylebox_override("background",T.style(Color("#27312f")))
	_hold_bar.add_theme_stylebox_override("fill",T.style(T.COPPER))
	_hold_bar.hide()
	hints.add_child(_hold_bar)
	_title_root = Control.new()
	_title_root.theme = T.make_theme()
	_title_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_root.hide()
	screen.add_child(_title_root)
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/ui/identity/long_way_home.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(bg)
	var wash := ColorRect.new()
	wash.color = Color(0.025,0.045,0.044,0.63)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_root.add_child(wash)
	var vbox := VBoxContainer.new()
	vbox.anchor_left = 0.07
	vbox.anchor_right = 0.48
	vbox.anchor_top = 0.14
	vbox.anchor_bottom = 0.86
	vbox.add_theme_constant_override("separation", 10)
	_title_root.add_child(vbox)
	var mark := T.wordmark()
	mark.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(mark)
	vbox.add_child(T.label("Retrograde Studio",27,T.COPPER))
	vbox.add_child(T.label("dedsecriley  ·  yahiko",23,T.IVORY))
	vbox.add_child(T.label("CHAPTER I  ·  THE WAR WITHIN",20,T.MUTED))
	_start_button = T.button("Continue to Puerto Solís",_start,26)
	vbox.add_child(_start_button)
	_explore_button = T.button("Explore Isla Libre",_explore,21)
	_explore_button.hide()
	vbox.add_child(_explore_button)
	_arrival_status = T.label("",21,T.MUTED)
	_arrival_status.hide()
	vbox.add_child(_arrival_status)

func enable_exploration() -> void:
	_explore_button.show()

func set_observation_enabled(enabled: bool) -> void:
	_look_lbl.visible = enabled and not is_title_active

func set_eyelid_state(open_amount: float, vignette: float = 0.55, blackout: float = 0.0) -> void:
	_eyelid_mat.set_shader_parameter("eyelid_open",clampf(open_amount,0,1))
	_eyelid_mat.set_shader_parameter("vignette_strength",clampf(vignette,0,1))
	_eyelid_mat.set_shader_parameter("blackout_alpha",clampf(blackout,0,1))

func set_arrival_status(message: String, failed := false) -> void:
	_arrival_status.text = message
	_arrival_status.show()
	_title_root.modulate.a = 1.0
	_start_button.hide()
	_explore_button.hide()
	if failed:
		_start_button.text = "Return to main menu"
		_start_button.show()
		_start_button.pressed.disconnect(_start)
		_start_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main/title_screen.tscn"))
		_start_button.grab_focus()

func reset_title() -> void:
	is_title_active = false
	_title_root.hide()
	_skip_lbl.show()
	_hold = 0.0
	_hold_blocked = true
	_hold_bar.hide()
	_debounce_timer = 0.2

func show_title_screen() -> void:
	is_title_active = true
	_debounce_timer = 0.45
	_title_fade = 0.0
	_skip_lbl.hide()
	_look_lbl.hide()
	_hold_bar.hide()
	_title_root.modulate.a = 0.0
	_title_root.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	_debounce_timer = maxf(0.0,_debounce_timer-delta)
	if is_title_active:
		_title_fade = 1.0 if AccessibilityManager.reduced_motion else minf(1.0,_title_fade+delta*1.25)
		_title_root.modulate.a = _title_fade
		if _debounce_timer <= 0 and not _start_button.has_focus() and not _explore_button.has_focus():
			_start_button.grab_focus()
		return
	var pressed := Input.is_action_pressed("cinematic_skip") or Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(0,JOY_BUTTON_X)
	if not pressed:
		_hold = 0.0
		_hold_blocked = false
	elif not _hold_blocked and _debounce_timer <= 0:
		_hold = minf(HOLD_SECONDS,_hold+delta)
		if _hold >= HOLD_SECONDS:
			_hold_blocked = true
			skip_requested.emit()
	_hold_bar.visible = not is_title_active and _hold > 0 and not _hold_blocked
	_hold_bar.value = 100.0*_hold/HOLD_SECONDS

func _start() -> void:
	if not is_title_active or _debounce_timer > 0: return
	is_title_active = false
	start_requested.emit()

func _explore() -> void:
	if not is_title_active or _debounce_timer > 0: return
	is_title_active = false
	exploration_requested.emit()

func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("pause_menu") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
	elif is_title_active and _debounce_timer <= 0:
		# Only explicit actions; mouse and gamepad also activate the focused buttons.
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I and _explore_button.visible:
			_explore()
			get_viewport().set_input_as_handled()
		elif (event.is_action_pressed("ui_accept") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A)) and not _explore_button.has_focus():
			_start()
			get_viewport().set_input_as_handled()
