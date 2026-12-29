extends CanvasLayer
## Shared Requiem identity at the end of the opening cinematic.
## Supports keyboard, mouse, gamepad, and touch with input debouncing.

signal start_requested
signal skip_requested
signal exploration_requested
signal pause_requested
var _explore_button: Button

var is_title_active: bool = false
var _eyelid_rect: ColorRect = null
var _eyelid_mat: ShaderMaterial = null
var _title_root: Control = null
var _grain_mat: ShaderMaterial = null
var _prompt_lbl: Label = null
var _skip_lbl: Label = null
var _ash_particles: CPUParticles2D = null
var _pulse_time: float = 0.0
var _debounce_timer: float = 0.0
var _title_fade: float = 0.0


func _ready() -> void:
	layer = 20
	_build_layers()


func _build_layers() -> void:
	# 1. Eyelid Vignette & Blackout Curtain Shader
	_eyelid_rect = ColorRect.new()
	_eyelid_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eyelid_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyelid_mat = ShaderMaterial.new()
	_eyelid_mat.shader = load("res://cinematics/opening/vfx/eyelid_vignette.gdshader")
	_eyelid_mat.set_shader_parameter("eyelid_open", 0.0)
	_eyelid_mat.set_shader_parameter("vignette_strength", 0.55)
	_eyelid_mat.set_shader_parameter("blackout_alpha", 0.0)
	_eyelid_rect.material = _eyelid_mat
	add_child(_eyelid_rect)

	# 2. Skip Cinematic Hint (Sequences 1-5)
	_skip_lbl = Label.new()
	_skip_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_lbl.offset_left = -360
	_skip_lbl.offset_right = -28
	_skip_lbl.offset_top = -42
	_skip_lbl.offset_bottom = -16
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_lbl.add_theme_font_size_override("font_size", 13)
	_skip_lbl.modulate = Color(0.85, 0.82, 0.75, 0.75)
	_skip_lbl.text = "[SPACE] Skip  ·  [ESC] Pause"
	add_child(_skip_lbl)

	# 3. Sequence 6 Interactive Title Screen (Smoke Charcoal #1E2022 + Aged Ivory #D9D2C0 + Dried Crimson #7A1F1F)
	_title_root = Control.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.visible = false
	_title_root.modulate.a = 0.0
	add_child(_title_root)

	var theme_helper := preload("res://scripts/ui/menu_theme.gd")
	_title_root.theme = theme_helper.make_theme()
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/ui/identity/long_way_home.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(bg)
	var wash := ColorRect.new()
	wash.color = Color(0.04,0.07,0.07,0.55)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_root.add_child(wash)
	var vbox := VBoxContainer.new()
	vbox.anchor_left = 0.065
	vbox.anchor_right = 0.52
	vbox.anchor_top = 0.15
	vbox.anchor_bottom = 0.88
	_title_root.add_child(vbox)
	var mark := theme_helper.wordmark()
	mark.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(mark)
	_prompt_lbl = theme_helper.label("PRESS ANY KEY TO CONTINUE",26)
	vbox.add_child(_prompt_lbl)
	_explore_button = theme_helper.button("Explore Isla Libre [I]",func(): exploration_requested.emit())
	_explore_button.hide()
	vbox.add_child(_explore_button)

func enable_exploration() -> void:
	_explore_button.show()


func set_eyelid_state(open_amount: float, vignette: float = 0.55, blackout: float = 0.0) -> void:
	if _eyelid_mat:
		_eyelid_mat.set_shader_parameter("eyelid_open", clampf(open_amount, 0.0, 1.0))
		_eyelid_mat.set_shader_parameter("vignette_strength", clampf(vignette, 0.0, 1.0))
		_eyelid_mat.set_shader_parameter("blackout_alpha", clampf(blackout, 0.0, 1.0))


func show_title_screen() -> void:
	is_title_active = true
	_debounce_timer = 0.35
	_title_fade = 0.0
	_skip_lbl.visible = false
	_title_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	if _debounce_timer > 0.0:
		_debounce_timer = maxf(0.0, _debounce_timer - delta)
	if is_title_active and _title_root.visible:
		_title_fade = 1.0 if AccessibilityManager.reduced_motion else minf(1.0, _title_fade + delta * 0.55)
		_title_root.modulate.a = _title_fade
		_pulse_time += delta * 2.1
		if _prompt_lbl:
			_prompt_lbl.modulate.a = 1.0 if AccessibilityManager.reduced_motion else 0.80 + 0.20 * (0.5 + 0.5 * sin(_pulse_time))
		if _grain_mat:
			_grain_mat.set_shader_parameter("time_seed", _pulse_time)


func _input(event: InputEvent) -> void:
	if not visible or _debounce_timer > 0.0:
		return
	if is_title_active:
		if _explore_button.visible:
			var select_island: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I
			if event is InputEventMouseButton or event is InputEventScreenTouch:
				select_island = event.pressed and _explore_button.get_global_rect().has_point(event.position)
			if select_island:
				is_title_active = false
				get_viewport().set_input_as_handled()
				exploration_requested.emit()
				return
		var pressed := false
		if event is InputEventKey and event.pressed and not event.echo:
			pressed = true
		elif event is InputEventMouseButton and event.pressed:
			pressed = true
		elif event is InputEventJoypadButton and event.pressed:
			pressed = true
		elif event is InputEventScreenTouch and event.pressed:
			pressed = true
		if pressed:
			is_title_active = false
			start_requested.emit()
			get_viewport().set_input_as_handled()
	else:
		if event.is_action_pressed("pause_menu"):
			pause_requested.emit()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("cinematic_skip"):
			skip_requested.emit()
			get_viewport().set_input_as_handled()
