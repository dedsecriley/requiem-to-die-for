extends Control
## First launch / confirmed New Game: real threaded resource preparation, no simulated progress.
## Only the main thread instantiates the scene; a held input cannot leak into the next scene.
const T := preload("res://scripts/ui/menu_theme.gd")
const SCENE := "res://scenes/main/chapter_one.tscn"
const MENU := "res://scenes/main/title_screen.tscn"
const WARM := [
	SCENE, "res://assets/kits/cast/wilhelm_field.glb", "res://assets/kits/cast/solis_memory_field.glb",
	"res://assets/kits/cast/solis_squad_0_field.glb", "res://assets/kits/cast/solis_squad_1_field.glb",
	"res://assets/kits/cast/solis_squad_2_field.glb", "res://assets/kits/cast/solis_squad_3_field.glb",
	"res://assets/kits/cast/solis_squad_4_field.glb", "res://assets/kits/cast/solis_squad_5_field.glb",
	"res://assets/kits/cast/solis_squad_6_field.glb",
	"res://assets/kits/vehicles/valley_huey.glb", "res://assets/kits/nature/CommonTree_1.gltf",
	"res://assets/kits/coast/PalmTree_4.glb", "res://assets/kits/nature/Fern_1.gltf",
	"res://assets/kits/nature/Bush_Common.gltf", "res://assets/audio/ambience/valley_rain.wav",
	"res://assets/audio/sfx/field_breathing.wav"]
static var confirmed_new_game := false
static var warm_handoff: Array[Resource] = []
var _confirmed := false
var _leaving := false
var _failed := false
var _requests: Array[String] = []
var _warm_resources: Array[Resource] = []
var _scene: PackedScene
var _elapsed := 0.0
var _fade := 0.0
var _presentation_skipped := false
var _status: Label
var _begin: Button
var _back: Button
var _progress: ProgressBar
var _card: VBoxContainer
var _curtain: ColorRect

func _ready() -> void:
	_confirmed = confirmed_new_game
	confirmed_new_game = false
	if not _confirmed and (not SaveManager.latest_checkpoint().is_empty() or "--resume" in OS.get_cmdline_user_args() or "--island" in OS.get_cmdline_user_args()):
		_go_menu.call_deferred()
		return
	AudioManager.stop_all()
	GameState.set_mode(GameState.PlayerMode.MENU)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = T.make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#101413")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_card = VBoxContainer.new()
	_card.custom_minimum_size.x = 370
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_theme_constant_override("separation", 9)
	center.add_child(_card)
	var emblem := TextureRect.new()
	emblem.texture = preload("res://assets/ui/identity/retrograde_emblem.svg")
	emblem.custom_minimum_size = Vector2(144,144)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card.add_child(emblem)
	_card.add_child(_label("Retrograde Studio", 53, T.IVORY))
	_card.add_child(_label("presents", 22, T.COPPER))
	var line := ColorRect.new()
	line.color = Color(T.COPPER,0.55)
	line.custom_minimum_size = Vector2(98,1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card.add_child(line)
	_status = _label("Preparing the nightmare…", 19, T.MUTED)
	_card.add_child(_status)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size.y = 5
	_progress.show_percentage = false
	_progress.add_theme_stylebox_override("background", T.style(Color("#27312f")))
	_progress.add_theme_stylebox_override("fill", T.style(T.COPPER))
	_card.add_child(_progress)
	_begin = T.button("Begin Chapter I", _confirm, 25)
	_begin.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_begin.disabled = true
	_begin.visible = not _confirmed
	_card.add_child(_begin)
	_back = T.button("Main menu / Settings", _go_menu, 21)
	_back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_back)
	if _confirmed:
		_card.add_child(_label("E · Skip studio presentation", 18, T.MUTED))
	if not _confirmed:
		_card.add_child(_label("Contains fictional war imagery and sudden sounds.", 18, T.MUTED))
		_back.grab_focus()
	_curtain = ColorRect.new()
	_curtain.color = Color("#101413")
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_curtain)
	for path in WARM:
		if OpeningLoads.request(path):
			_requests.append(path)
		else:
			_fail("Unable to prepare the opening. Return to the main menu and retry.")
			break

func _label(value: String, px: int, tint: Color) -> Label:
	var label := T.label(value,px,tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func _process(delta: float) -> void:
	if _leaving or _card == null:
		return
	_elapsed += delta
	_curtain.color.a = 0.0 if AccessibilityManager.reduced_motion else 1.0-smoothstep(0.0,0.65,_elapsed)
	if _failed:
		return
	if _scene == null:
		var progress := 0.0
		var all_ready := true
		for path in _requests:
			var reported: Array = []
			var state := OpeningLoads.status(path,reported)
			if state in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
				_fail("Opening assets could not be loaded. Return to the main menu and retry.")
				return
			if state != ResourceLoader.THREAD_LOAD_LOADED:
				all_ready = false
			progress += 1.0 if state == ResourceLoader.THREAD_LOAD_LOADED else (float(reported[0]) if not reported.is_empty() else 0.0)
		_progress.value = 100.0*progress/maxi(1,_requests.size())
		if all_ready:
			for path in _requests:
				var loaded := OpeningLoads.take(path)
				if loaded == null:
					_fail("An opening asset could not be read. Return to the main menu and retry.")
					return
				_warm_resources.append(loaded)
				if path == SCENE:
					_scene = loaded as PackedScene
			_requests.clear()
			if _scene == null:
				_fail("Opening scene is unavailable. Return to the main menu and retry.")
				return
			_status.text = "Ready" if not _confirmed else "Entering the nightmare…"
			_begin.disabled = false
			if not _confirmed and not _begin.has_focus():
				_begin.grab_focus()
	if _scene != null and _confirmed and (_elapsed >= 1.8 or _presentation_skipped):
		# Short creative studio beat, not a fabricated loading duration; E can bypass it.
		_fade += delta
		_curtain.color.a = 1.0 if AccessibilityManager.reduced_motion else smoothstep(0.0,0.48,_fade)
		if AccessibilityManager.reduced_motion or _fade >= 0.48:
			_enter()

func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("cinematic_skip") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E)) and _begin != null:
		if _confirmed:
			_presentation_skipped = true
		elif not _begin.disabled:
			_confirm()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_go_menu()
		get_viewport().set_input_as_handled()

func _confirm() -> void:
	if _scene == null or _leaving or _confirmed:
		return
	AccessibilityManager.update_setting("content_warnings_acknowledged",true)
	SaveManager.reset_campaign()
	_confirmed = true
	_presentation_skipped = true
	_begin.hide()
	_status.text = "Entering the nightmare…"

func _enter() -> void:
	if _leaving:
		return
	_leaving = true
	# Keep resource references alive until the deferred scene transition completes.
	warm_handoff = _warm_resources
	var err := get_tree().change_scene_to_packed(_scene)
	if err != OK:
		warm_handoff = []
		_leaving = false
		_fail("Opening could not start. Return to the main menu and retry.")

func _fail(message: String) -> void:
	_failed = true
	_status.text = message
	_progress.hide()
	_begin.disabled = true
	_back.grab_focus()

func _go_menu() -> void:
	if _leaving: return
	_leaving = true
	get_tree().change_scene_to_file.call_deferred(MENU)


func _exit_tree() -> void:
	OpeningLoads.abandon(_requests)
