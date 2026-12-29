extends CanvasLayer
## Interactive Distressed Serif Title Screen (Sequence 6: 52-60s+) & Skip Prompt.
## Supports keyboard, mouse, gamepad, and touch (displays TAP TO START on mobile,
## PRESS ANY BUTTON TO START on desktop/controllers) with input debouncing.

signal start_requested
signal skip_requested
signal exploration_requested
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
	_skip_lbl.text = "[SPACE / ESC] Skip Opening Cinematic"
	add_child(_skip_lbl)

	# 3. Sequence 6 Interactive Title Screen (Smoke Charcoal #1E2022 + Aged Ivory #D9D2C0 + Dried Crimson #7A1F1F)
	_title_root = Control.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.visible = false
	_title_root.modulate.a = 0.0
	add_child(_title_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.085, 0.092, 0.10, 1.0)
	_title_root.add_child(bg)

	# Subtle 35mm film grain & vignette shader overlay
	var grain_rect := ColorRect.new()
	grain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grain_mat = ShaderMaterial.new()
	_grain_mat.shader = load("res://cinematics/opening/vfx/film_grain_ash.gdshader")
	grain_rect.material = _grain_mat
	_title_root.add_child(grain_rect)

	# Drifting glowing ash & smoke embers
	_ash_particles = CPUParticles2D.new()
	_ash_particles.position = Vector2(640, 740)
	_ash_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ash_particles.emission_rect_extents = Vector2(680, 40)
	_ash_particles.direction = Vector2(0.18, -1.0)
	_ash_particles.spread = 22.0
	_ash_particles.gravity = Vector2(4.0, -6.0)
	_ash_particles.initial_velocity_min = 24.0
	_ash_particles.initial_velocity_max = 68.0
	_ash_particles.scale_amount_min = 2.0
	_ash_particles.scale_amount_max = 5.5
	_ash_particles.amount = 42
	_ash_particles.lifetime = 9.0
	_ash_particles.color = Color(0.78, 0.55, 0.28, 0.42)
	_title_root.add_child(_ash_particles)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var title_top := Label.new()
	title_top.text = "REQUIEM"
	title_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_top.add_theme_font_size_override("font_size", 68)
	title_top.modulate = Color(0.851, 0.824, 0.753, 1.0) # Aged Ivory #D9D2C0
	vbox.add_child(title_top)

	var title_bot := Label.new()
	title_bot.text = "TO DIE FOR"
	title_bot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_bot.add_theme_font_size_override("font_size", 46)
	title_bot.modulate = Color(0.851, 0.824, 0.753, 0.94)
	vbox.add_child(title_bot)

	var crimson_rule := ColorRect.new()
	crimson_rule.custom_minimum_size = Vector2(280, 3)
	crimson_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crimson_rule.color = Color(0.478, 0.122, 0.122, 0.95) # Dried Crimson #7A1F1F
	vbox.add_child(crimson_rule)

	var tagline := Label.new()
	tagline.text = "A WAR NEVER REALLY ENDS."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 16)
	tagline.modulate = Color(0.776, 0.545, 0.275, 0.92) # Filtered Amber #C68B46
	vbox.add_child(tagline)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 68)
	vbox.add_child(sp)

	_prompt_lbl = Label.new()
	_prompt_lbl.text = "TAP TO START" if OS.has_feature("mobile") else "PRESS ANY BUTTON TO START"
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 18)
	_prompt_lbl.modulate = Color(0.851, 0.824, 0.753, 0.88)
	vbox.add_child(_prompt_lbl)
	_explore_button = Button.new()
	_explore_button.text = "Explore Isla Libre [I]"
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
		_title_fade = minf(1.0, _title_fade + delta * 0.55)
		_title_root.modulate.a = _title_fade
		_pulse_time += delta * 2.1
		if _prompt_lbl:
			_prompt_lbl.modulate.a = 0.35 + 0.55 * (0.5 + 0.5 * sin(_pulse_time))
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
		if event.is_action_pressed("cinematic_skip") or event.is_action_pressed("pause_menu"):
			skip_requested.emit()
			get_viewport().set_input_as_handled()
