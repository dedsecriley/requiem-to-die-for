extends SceneTree
var bad := 0
func _init() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL ",label)
func run() -> void:
	var effects = load("res://scripts/world/impact_effects.gd")
	var state = root.get_node("GameState")
	var access = root.get_node("AccessibilityManager")
	var hp = root.get_node("HealthSystem")
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	await physics_frame
	var island = current_scene
	var point: Vector3 = island.player.global_position + Vector3.UP
	var n: int = island.get_child_count()
	access.blood_effects = false
	effects.burst(island,point,true)
	effects.blast(island,point,5)
	check(island.get_child_count() == n and hp.health == 100,"gates")
	access.blood_effects = true
	effects.burst(island,point,true)
	check(island.get_child_count() == n+1,"blood enabled")
	state.combat_authorized = true
	effects.blast(island,point+Vector3.RIGHT,5)
	check(hp.health < 100,"blast injury")
	var citizen = island.get_node("luz")
	effects.blast(island,citizen.position+Vector3.UP*1.25,5)
	check(citizen.injury>=55 and citizen.down>0 and citizen.alarm>0,"civilian blast response")
	effects.blast(island,island.mateo_car.global_position+Vector3.UP,5)
	check(island.mateo_car.damage_pct > 0,"car damage")
	await create_timer(1.6).timeout
	check(island.get_child_count() == n,"cleanup")
	root.get_node("AudioManager").stop_all()
	island.queue_free()
	await process_frame
	check(not state.combat_authorized,"campaign restored")
	var deadline := Time.get_ticks_msec()+250
	while Time.get_ticks_msec() < deadline: await process_frame
	print("Impact failures: ",bad)
	quit(1 if bad else 0)
