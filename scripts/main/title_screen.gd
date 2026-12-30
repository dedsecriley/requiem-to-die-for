extends Control
const T := preload("res://scripts/ui/menu_theme.gd")
const Pages := preload("res://scripts/ui/menu_pages.gd")
const Backdrop := preload("res://scripts/main/title_backdrop.gd")
const ART := preload("res://assets/ui/identity/long_way_home.webp")
var body: VBoxContainer
var content: VBoxContainer
var heading: Label
var status: Label
var brand: TextureRect
var prompt: Button
var title_panel: Control
var menu_panel: Control
var live: SubViewportContainer
var section := "title"
var continue_button: Button
var previous := "main"
var _elapsed := 0.0
var _leaving := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	GameState.set_mode(GameState.PlayerMode.MENU)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.stop_all()
	AudioManager.play_music("res://assets/audio/music/warsaw_main_theme.wav",-10.0)
	theme = T.make_theme()
	var background := TextureRect.new()
	background.texture = ART
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var checkpoint := SaveManager.latest_checkpoint()
	if not checkpoint.is_empty():
		var saved := SaveManager.read_payload(checkpoint)
		if str(saved.world_state.get("stage","")) == "complete":
			background.self_modulate = Color(1.0,0.97,0.87)
	live = SubViewportContainer.new()
	live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	live.stretch = true
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(live)
	_apply_background()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.04,0.07,0.07,0.89),Color(0.04,0.07,0.07,0.48),Color(0.04,0.07,0.07,0.0)])
	gradient.offsets = PackedFloat32Array([0,0.45,0.83])
	var grad := GradientTexture2D.new()
	grad.gradient = gradient
	var shade := TextureRect.new()
	shade.texture = grad
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	title_panel = Control.new()
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(title_panel)
	brand = T.wordmark()
	brand.anchor_left = 0.055
	brand.anchor_right = 0.52
	brand.anchor_top = 0.16
	brand.anchor_bottom = 0.61
	title_panel.add_child(brand)
	var subtitle := T.label("PUERTO SOLÍS  ·  1976", 24,T.COPPER)
	subtitle.anchor_left = 0.075
	subtitle.anchor_top = 0.62
	subtitle.anchor_right = 0.48
	subtitle.anchor_bottom = 0.68
	title_panel.add_child(subtitle)
	prompt = T.button("PRESS ANY KEY TO START",open_main_menu,26)
	prompt.anchor_left = 0.065
	prompt.anchor_right = 0.48
	prompt.anchor_top = 0.73
	prompt.anchor_bottom = 0.81
	title_panel.add_child(prompt)
	menu_panel = Control.new()
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu_panel)
	content = VBoxContainer.new()
	content.anchor_left = 0.055
	content.anchor_top = 0.05
	content.anchor_right = 0.49
	content.anchor_bottom = 0.95
	content.add_theme_constant_override("separation",6)
	menu_panel.add_child(content)
	var small_logo := T.wordmark()
	small_logo.custom_minimum_size.y = 116
	content.add_child(small_logo)
	heading = T.label("",31,T.COPPER)
	content.add_child(heading)
	status = T.label("",19,T.MUTED)
	content.add_child(status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",5)
	scroll.add_child(body)
	menu_panel.hide()
	AccessibilityManager.settings_changed.connect(_apply_background)
	if not SaveManager.cli_island_used and "--island" in OS.get_cmdline_user_args():
		SaveManager.cli_island_used = true
		launch_island.call_deferred()
	elif not SaveManager.cli_resume_used and "--resume" in OS.get_cmdline_user_args():
		SaveManager.cli_resume_used = true
		if SaveManager.valid_checkpoint(SaveManager.CHAPTER_AUTOSAVE):
			load_record.call_deferred(SaveManager.CHAPTER_AUTOSAVE)

func _apply_background() -> void:
	var enabled := AccessibilityManager.title_live_background
	live.visible = enabled
	if enabled and live.get_child_count() == 0:
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		live.add_child(viewport)
		viewport.add_child(Backdrop.new())
	elif not enabled:
		for child in live.get_children():
			live.remove_child(child)
			child.queue_free()

func _process(delta: float) -> void:
	if section == "title":
		_elapsed += delta
		prompt.modulate.a = 1.0 if AccessibilityManager.reduced_motion else 0.86 + 0.14 * sin(_elapsed * 2.0)

func _input(event: InputEvent) -> void:
	if _leaving:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if section == "title" and pressed:
		open_main_menu()
		get_viewport().set_input_as_handled()
	elif section != "title" and (event.is_action_pressed("pause_menu") or event.is_action_pressed("ui_cancel")):
		if section == "main":
			section = "title"
			title_panel.show()
			menu_panel.hide()
		else:
			show_page(previous if section == "confirm" else "main")
		get_viewport().set_input_as_handled()

func open_main_menu() -> void:
	title_panel.hide()
	menu_panel.show()
	show_page("main")

func add_action(caption: String, callback: Callable, enabled := true) -> Button:
	var b := T.button(caption,callback)
	b.disabled = not enabled
	body.add_child(b)
	return b

func clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()

func show_page(page: String, message := "") -> void:
	section = page
	clear_body()
	heading.text = "" if page == "main" else page.to_upper()
	status.text = message if not message.is_empty() else "1976  ·  PUERTO SOLÍS"
	match page:
		"main":
			var latest := SaveManager.latest_checkpoint()
			continue_button = add_action("Continue",load_record.bind(latest),not latest.is_empty())
			add_action("New game",new_game_confirmation)
			add_action("Load game",show_page.bind("load"))
			add_action("Settings",show_page.bind("settings"))
			add_action("Credits",show_page.bind("credits"))
			add_action("Quit game",func(): confirm("QUIT GAME?","Return to desktop?",func(): get_tree().quit()))
		"load":
			Pages.saves(body,func(slot: String): confirm("LOAD RECORD?",SaveManager.slot_description(slot),load_record.bind(slot)))
		"settings":
			Pages.settings(body)
			body.get_child(0).custom_minimum_size.y = 360
		"credits": Pages.credits(body)
	if page != "main":
		add_action("Back",show_page.bind("main"))
	T.focus_first(body)

func confirm(title_text: String, detail: String, action: Callable) -> void:
	previous = section
	section = "confirm"
	clear_body()
	heading.text = title_text
	Pages.text(body,detail)
	add_action("Cancel",func(): show_page(previous))
	add_action("Confirm",action)
	T.focus_first(body)

func new_game_confirmation() -> void:
	var description := "Begin Wilhelm's story. Chapter I includes war imagery, trauma and violence. Sensory intensity and subtitles are adjustable in Settings."
	if SaveManager.has_save(SaveManager.CHAPTER_AUTOSAVE):
		description += "\nThe next campaign checkpoint will replace the autosave; manual records remain untouched."
	confirm("BEGIN CHAPTER I?",description,launch_new_game)

func launch_new_game() -> void:
	AccessibilityManager.update_setting("content_warnings_acknowledged",true)
	SaveManager.reset_campaign()
	preload("res://scripts/main/opening_gate.gd").confirmed_new_game = true
	go("res://scenes/main/opening_gate.tscn")

func load_record(slot: String) -> void:
	if SaveManager.request_resume(slot):
		var target_scene := SaveManager.resume_scene_for_slot(slot)
		SaveManager.pending_island_campaign = target_scene.ends_with("island_exploration.tscn")
		go(target_scene)
	else:
		show_page("main","The selected checkpoint is unavailable.")

func launch_island() -> void:
	SaveManager.pending_island_campaign = false
	go("res://scenes/main/island_exploration.tscn")

func go(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file.call_deferred(path)
