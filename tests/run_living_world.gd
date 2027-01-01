extends SceneTree
var failed := 0
func _init() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL ",label)
func run() -> void:
	var state = root.get_node("GameState")
	state.set_mode(state.PlayerMode.ON_FOOT)
	var player := Node3D.new()
	root.add_child(player)
	player.position = Vector3(8,0,0)
	var npc = load("res://scripts/npc/ambient_npc.gd").new()
	root.add_child(npc)
	npc.start_day(player,Vector3(0,0,4))
	npc._rest = 0
	npc._physics_process(0.1)
	check(npc.position.z > 0,"walk")
	player.position.x = 2
	npc._physics_process(0.1)
	check(npc.activity == "Converse","approach")
	player.set_meta("armed",true)
	npc._physics_process(0.4)
	check(npc.alarm > 0 and npc.position.x < 0 and not npc.can_interact(),"withdraw")
	player.set_meta("armed",false)
	npc._physics_process(8.0)
	check(npc.can_interact(),"recovery")
	npc.hear_danger(Vector3(100,0,0),10)
	check(npc.alarm == 0,"distance")
	npc.free()
	player.free()
	print("Living world failures: ",failed)
	quit(1 if failed else 0)
