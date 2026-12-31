extends Control
## Launch sequence controller:
## 1. Full-screen "Retrograde Studios Presents" splash (zero UI clutter; completely freed after).
## 2. Full-page AAA legal & content disclaimer (fictional work + player discretion precaution).
## 3. Clean silent threaded preload into the Nightmare Loading Scene (zero Ready/Menu/Settings UI).
const T := preload("res://scripts/ui/menu_theme.gd")
const SCENE := "res://scenes/main/chapter_one.tscn"
const MENU := "res://scenes/main/title_screen.tscn"
const LOAD_TIMEOUT_MS := 90000
const WARM := [
	SCENE, "res://assets/kits/cast/wilhelm_field.glb", "res://assets/kits/cast/solis_memory_field.glb",
	"res://assets/kits/cast/solis_squad_0_field.glb", "res://assets/kits/cast/solis_squad_1_field.glb",
	"res://assets/kits/cast/solis_squad_2_field.glb", "res://assets/kits/cast/solis_squad_3_field.glb",
	"res://assets/kits/cast/solis_squad_4_field.glb", "res://assets/kits/cast/solis_squad_5_field.glb",
	"res://assets/kits/cast/solis_squad_6_field.glb",
	"res://assets/kits/vehicles/valley_huey.glb", "res://assets/kits/nature/CommonTree_1.gltf",
	"res://assets/kits/coast/PalmTree_4.glb", "res://assets/kits/nature/Fern_1.gltf",
	"res://assets/kits/nature/Bush_Common.gltf", "res://assets/audio/ambience/valley_rain.wav"]

static var confirmed_new_game := false
static var warm_handoff: Array[Resource] = []

var stage := "splash" # "splash" -> "disclaimer" -> "loading"
var _confirmed := false
var _leaving := false
var _failed := false
var _requests: Array[String] = []
var _warm_resources: Array[Resource] = []
var _scene: PackedScene
var _stage_time := 0.0
var _splash_layer: Control = null
var _disclaimer_layer: Control = null
var _disclaimer_prompt: Label = null
var _loading_box: VBoxContainer
var _status: Label
var _deadline_ms: int


func _ready() -> void:
	_confirmed = confirmed_new_game
	confirmed_new_game = false
	if not _confirmed and ("--resume" in OS.get_cmdline_user_args() or "--island" in OS.get_cmdline_user_args()):
		_go_menu.call_deferred()
		return
	AudioManager.stop_all()
	GameState.set_mode(GameState.PlayerMode.MENU)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = T.make_theme()

	var bg := ColorRect.new()
	bg.color = Color("#0c0f0e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_build_splash()


func _label(value: String, px: int, tint: Color) -> Label:
	var label := T.label(value, px, tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _build_splash() -> void:
	stage = "splash"
	_stage_time = 0.0
	_splash_layer = CenterContainer.new()
	_splash_layer.name = "RetrogradeStudiosSplash"
	_splash_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash_layer.modulate.a = 1.0 if AccessibilityManager.reduced_motion else 0.0
	add_child(_splash_layer)

	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 620
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	_splash_layer.add_child(box)

	var emblem := TextureRect.new()
	emblem.texture = preload("res://assets/ui/identity/retrograde_emblem.svg")
	emblem.custom_minimum_size = Vector2(168, 168)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(emblem)

	box.add_child(_label("Retrograde Studios", 58, T.IVORY))
	var rule := ColorRect.new()
	rule.color = Color(T.COPPER, 0.65)
	rule.custom_minimum_size = Vector2(128, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(rule)
	box.add_child(_label("Presents", 25, T.COPPER))


func _show_disclaimer() -> void:
	# Completely unload the studio splash so it can never remain visible or reappear.
	if is_instance_valid(_splash_layer):
		_splash_layer.queue_free()
		_splash_layer = null
	if _confirmed:
		_begin_loading()
		return
	# An unreadable record also needs the menu so only a confirmed new game
	# can start over. The title chooses the latest usable checkpoint.
	if _has_chapter_record():
		_go_menu()
		return
	stage = "disclaimer"
	_stage_time = 0.0

	_disclaimer_layer = CenterContainer.new()
	_disclaimer_layer.name = "LegalDisclaimerScreen"
	_disclaimer_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_disclaimer_layer.modulate.a = 1.0 if AccessibilityManager.reduced_motion else 0.0
	add_child(_disclaimer_layer)

	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(780, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 20)
	_disclaimer_layer.add_child(col)

	col.add_child(_label("NOTICE & CONTENT DISCLAIMER", 34, T.COPPER))
	var rule := ColorRect.new()
	rule.color = Color(T.COPPER, 0.45)
	rule.custom_minimum_size = Vector2(220, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(rule)

	var fiction := T.label(
		"Requiem to Die For is a work of fiction set in a fictional 1976 coastal setting. "
		+ "All characters, organizations, locations, and events depicted in this game are entirely fictional. "
		+ "Any resemblance to real persons, living or dead, places, organizations, or actual events is purely coincidental.",
		21, T.IVORY
	)
	fiction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fiction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(fiction)

	var precaution := T.label(
		"PLAYER DISCRETION ADVISED: This experience contains mature dramatic themes, fictional wartime memories, "
		+ "sudden audio and visual effects, and depictions of combat stress. Please play at your own precaution.",
		20, Color("#d9c2a3")
	)
	precaution.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	precaution.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(precaution)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 18
	col.add_child(spacer)

	_disclaimer_prompt = _label("Click Anywhere or Press Any Key to Continue", 22, T.IVORY)
	col.add_child(_disclaimer_prompt)


func _has_chapter_record() -> bool:
	return SaveManager.checkpoint_slots().any(SaveManager.has_save)


func acknowledge_disclaimer() -> void:
	if stage != "disclaimer" or _leaving:
		return
	AccessibilityManager.update_setting("content_warnings_acknowledged", true)
	# On a genuinely fresh profile initialize the canonical campaign defaults.
	# Recheck in case a record appeared while the notice was visible.
	if not _confirmed:
		if _has_chapter_record():
			_go_menu()
			return
		SaveManager.reset_campaign()
	if is_instance_valid(_disclaimer_layer):
		_disclaimer_layer.queue_free()
		_disclaimer_layer = null
		_disclaimer_prompt = null
	_begin_loading()


func _begin_loading() -> void:
	stage = "loading"
	_stage_time = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_deadline_ms = Time.get_ticks_msec() + LOAD_TIMEOUT_MS
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_loading_box = VBoxContainer.new()
	_loading_box.custom_minimum_size.x = 480
	_loading_box.add_theme_constant_override("separation", 16)
	center.add_child(_loading_box)
	var logo := T.wordmark()
	logo.custom_minimum_size.y = 128
	_loading_box.add_child(logo)
	_status = _label("Loading Chapter I…", 20, T.MUTED)
	_loading_box.add_child(_status)
	for path in WARM:
		if OpeningLoads.request(path):
			_requests.append(path)
		else:
			_fail("Unable to prepare the opening.")
			break


func _process(delta: float) -> void:
	if _leaving or _failed:
		return
	_stage_time += delta
	match stage:
		"splash":
			if is_instance_valid(_splash_layer):
				if AccessibilityManager.reduced_motion:
					_splash_layer.modulate.a = 1.0
					if _stage_time >= 1.6:
						_show_disclaimer()
				else:
					if _stage_time < 0.55:
						_splash_layer.modulate.a = smoothstep(0.0, 0.55, _stage_time)
					elif _stage_time < 2.25:
						_splash_layer.modulate.a = 1.0
					elif _stage_time < 2.8:
						_splash_layer.modulate.a = 1.0 - smoothstep(2.25, 2.8, _stage_time)
					else:
						_show_disclaimer()
		"disclaimer":
			if is_instance_valid(_disclaimer_layer):
				_disclaimer_layer.modulate.a = 1.0 if AccessibilityManager.reduced_motion else smoothstep(0.0, 0.5, _stage_time)
			if is_instance_valid(_disclaimer_prompt):
				_disclaimer_prompt.modulate.a = 0.65 + 0.35 * sin(_stage_time * 2.6) if not AccessibilityManager.reduced_motion else 1.0
		"loading":
			if Time.get_ticks_msec() >= _deadline_ms:
				_fail("Chapter I took too long to load.")
				return
			if _scene == null:
				var all_ready := true
				for path in _requests:
					var state := OpeningLoads.status(path)
					if state in [ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
						_fail("Opening assets could not be loaded.")
						return
					if state != ResourceLoader.THREAD_LOAD_LOADED:
						all_ready = false
				if all_ready:
					for path in _requests:
						var loaded := OpeningLoads.take(path)
						if loaded == null:
							_fail("An opening asset could not be read.")
							return
						_warm_resources.append(loaded)
						if path == SCENE:
							_scene = loaded as PackedScene
					_requests.clear()
					if _scene == null:
						_fail("Opening scene is unavailable.")
						return
					_enter()


func _input(event: InputEvent) -> void:
	if _leaving or _failed:
		return
	var triggered := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		triggered = true
	elif event is InputEventKey and event.pressed and not event.echo:
		triggered = true
	elif event is InputEventJoypadButton and event.pressed:
		triggered = true
	if not triggered:
		return
	if stage == "disclaimer" and _stage_time >= 0.35:
		acknowledge_disclaimer()
		get_viewport().set_input_as_handled()


func _enter() -> void:
	if _leaving:
		return
	_leaving = true
	warm_handoff = _warm_resources
	var err := get_tree().change_scene_to_packed(_scene)
	if err != OK:
		warm_handoff = []
		_leaving = false
		_fail("Opening could not start.")


func _fail(message: String) -> void:
	_failed = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	OpeningLoads.abandon(_requests)
	_requests.clear()
	_warm_resources.clear()
	_scene = null
	_status.text = message
	var back := T.button("Return to menu", _go_menu)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_loading_box.add_child(back)
	back.grab_focus()


func _go_menu() -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().change_scene_to_file.call_deferred(MENU)


func _exit_tree() -> void:
	OpeningLoads.abandon(_requests)
