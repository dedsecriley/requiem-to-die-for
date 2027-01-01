extends "res://cinematics/opening/cinematic_timeline.gd"

static var island_launch_used := false
var opening_pause: Control
var opening_pause_layer: CanvasLayer
# Resolve the gameplay script graph before the threaded scene request.
const ARRIVAL_SCRIPT := preload("res://scripts/main/chapter_play.gd")
const ARRIVAL_SCENE := "res://scenes/main/chapter_play.tscn"
var _arrival_requested := false
var _arrival_chosen := false
var _arrival_error := false

func _ready() -> void:
	AudioManager.stop_all()
	if not island_launch_used and not SaveManager.cli_island_used and "--island" in OS.get_cmdline_user_args():
		island_launch_used = true
		SaveManager.cli_island_used = true
		get_tree().change_scene_to_file.call_deferred("res://scenes/main/island_exploration.tscn")
		return
	if not SaveManager.cli_resume_used and "--resume" in OS.get_cmdline_user_args() and SaveManager.valid_checkpoint(SaveManager.CHAPTER_AUTOSAVE):
		get_tree().change_scene_to_file.call_deferred(ARRIVAL_SCENE)
		return
	opening_finished.connect(_enter_airport.unbind(1), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	GameState.set_mode(GameState.PlayerMode.CINEMATIC)
	super()
	preload("res://scripts/main/opening_gate.gd").warm_handoff = []
	opening_pause_layer = CanvasLayer.new()
	opening_pause_layer.layer = 30
	opening_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(opening_pause_layer)
	opening_pause = preload("res://scripts/ui/pause_menu.gd").new()
	opening_pause_layer.add_child(opening_pause)
	opening_pause.resume_requested.connect(_resume_opening)
	opening_pause.leave_requested.connect(func(destination: String): opening_pause.leave(get_tree(), destination))
	_title_ui.pause_requested.connect(_pause_opening)
	_title_ui.exploration_requested.connect(_enter_island)

func _enter_island() -> void:
	island_launch_used = true
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/island_exploration.tscn")


func _enter_sequence_6() -> void:
	super()
	if not _arrival_requested and not _arrival_error:
		_arrival_requested = OpeningLoads.request(ARRIVAL_SCENE)
		_arrival_error = not _arrival_requested

func _enter_airport() -> void:
	if _arrival_chosen: return
	_arrival_chosen = true
	if not _arrival_requested and not _arrival_error:
		_arrival_requested = OpeningLoads.request(ARRIVAL_SCENE)
		_arrival_error = not _arrival_requested
	_title_ui.set_arrival_status("Preparing Puerto Solís…")

func _process(delta: float) -> void:
	if _title_ui == null: return
	super(delta)
	if not _arrival_chosen: return
	var state := OpeningLoads.status(ARRIVAL_SCENE)
	if _arrival_error or state in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
		_arrival_chosen = false
		_title_ui.set_arrival_status("Arrival could not load. Please return to the main menu.",true)
	elif state == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := OpeningLoads.take(ARRIVAL_SCENE) as PackedScene
		_arrival_chosen = false
		_arrival_requested = false
		if packed == null:
			_title_ui.set_arrival_status("Arrival could not load. Please return to the main menu.",true)
		else:
			get_tree().change_scene_to_packed(packed)

func _exit_tree() -> void:
	OpeningLoads.abandon([ARRIVAL_SCENE])
	super()

func _pause_opening() -> void:
	get_tree().paused = true
	opening_pause.show_section()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume_opening() -> void:
	opening_pause.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if current_sequence >= 6 else Input.MOUSE_MODE_CAPTURED
