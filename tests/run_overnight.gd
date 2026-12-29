extends SceneTree

var failures := 0
var checks := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func _run() -> void:
	var state = root.get_node("GameState")
	var hp = root.get_node("HealthSystem")
	state.set_mode(state.PlayerMode.ON_FOOT)
	var player = load("res://scripts/character/player_controller.gd").new()
	var npc = load("res://scripts/npc/ambient_npc.gd").new()
	npc.npc_id = "npc_neighbor_01"
	root.add_child(player)
	root.add_child(npc)
	player.register_interactable(npc)
	player.refresh_interaction_prompt()
	for key in [KEY_B, KEY_B, KEY_T, KEY_B]:
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = key
		player._unhandled_input(event)
	check(state.get_flag("practice_best", 0) == 3, "practice best")
	check(hp.stamina == 88.0 and not state.combat_authorized, "stamina and authorization")
	player._practice_step(KEY_B)
	player._practice_step(KEY_T)
	check(player._window == 0 and hp.stamina == 88.0, "miss cancels")
	player._practice_step(KEY_B)
	state.deserialize(state.serialize())
	check(player._window == 0 and state.get_flag("practice_best") == 3, "restore")
	player._practice_step(KEY_B)
	state.set_mode(state.PlayerMode.MENU)
	check(player._window == 0, "mode exit")
	player.free()
	npc.free()
	print("Overnight checks ", checks, ", failures ", failures)
	quit(1 if failures else 0)
