extends "res://cinematics/opening/cinematic_timeline.gd"

static var island_launch_used := false

func _ready() -> void:
	AudioManager.stop_music()
	if not island_launch_used and "--island" in OS.get_cmdline_user_args():
		island_launch_used = true
		get_tree().change_scene_to_file.call_deferred("res://scenes/main/island_exploration.tscn")
		return
	if "--resume" in OS.get_cmdline_user_args() and SaveManager.has_save("chapter_one_preview"):
		_enter_airport.call_deferred()
		return
	opening_finished.connect(_enter_airport.unbind(1), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	super()
	_title_ui.enable_exploration()
	_title_ui.exploration_requested.connect(_enter_island)

func _enter_island() -> void:
	island_launch_used = true
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/island_exploration.tscn")


func _enter_airport() -> void:
	get_tree().change_scene_to_file("res://scenes/main/chapter_play.tscn")
