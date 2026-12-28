extends "res://cinematics/opening/cinematic_timeline.gd"

func _ready() -> void:
	AudioManager.stop_music()
	if "--resume" in OS.get_cmdline_user_args() and SaveManager.has_save("chapter_one_preview"):
		_enter_airport.call_deferred()
		return
	opening_finished.connect(_enter_airport.unbind(1), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	super()


func _enter_airport() -> void:
	get_tree().change_scene_to_file("res://scenes/main/airport_preview.tscn")
