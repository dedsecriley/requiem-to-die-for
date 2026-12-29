extends "res://cinematics/opening/cinematic_timeline.gd"

static var island_launch_used := false
var opening_pause: Control
var opening_pause_layer: CanvasLayer

func _ready() -> void:
	AudioManager.stop_music()
	if not island_launch_used and not SaveManager.cli_island_used and "--island" in OS.get_cmdline_user_args():
		island_launch_used = true
		SaveManager.cli_island_used = true
		get_tree().change_scene_to_file.call_deferred("res://scenes/main/island_exploration.tscn")
		return
	if not SaveManager.cli_resume_used and "--resume" in OS.get_cmdline_user_args() and SaveManager.valid_checkpoint(SaveManager.CHAPTER_AUTOSAVE):
		_enter_airport.call_deferred()
		return
	opening_finished.connect(_enter_airport.unbind(1), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	super()
	opening_pause_layer = CanvasLayer.new()
	opening_pause_layer.layer = 30
	opening_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(opening_pause_layer)
	opening_pause = preload("res://scripts/ui/pause_menu.gd").new()
	opening_pause_layer.add_child(opening_pause)
	opening_pause.resume_requested.connect(_resume_opening)
	opening_pause.leave_requested.connect(func(destination: String): opening_pause.leave(get_tree(), destination))
	_title_ui.pause_requested.connect(_pause_opening)
	_title_ui.enable_exploration()
	_title_ui.exploration_requested.connect(_enter_island)

func _enter_island() -> void:
	island_launch_used = true
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/island_exploration.tscn")


func _enter_airport() -> void:
	get_tree().change_scene_to_file("res://scenes/main/chapter_play.tscn")

func _pause_opening() -> void:
	get_tree().paused = true
	opening_pause.show_section()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _resume_opening() -> void:
	opening_pause.hide()
	get_tree().paused = false
