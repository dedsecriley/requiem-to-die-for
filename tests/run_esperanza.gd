extends SceneTree
const River := preload("res://scripts/world/esperanza.gd")
const Water := preload("res://scripts/world/water_volume.gd")
var checks := 0
var failures := 0

func _init() -> void: call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 10: printerr("FAIL ",label)

func _run() -> void:
	change_scene_to_file("res://scenes/main/island_exploration.tscn")
	await scene_changed
	for i in 10: await physics_frame
	var terrain: Node = current_scene.terrain
	var actor: CharacterBody3D = current_scene.player
	var reach: Node3D = terrain.get_node("RioEsperanza")
	var start := Time.get_ticks_msec()
	terrain.stream_at(Vector2(-325,-748),Vector2(9,89))
	print("River streaming ",Time.get_ticks_msec()-start," ms")
	await physics_frame
	await physics_frame
	var space := actor.get_world_3d().direct_space_state
	var previous := INF
	for s in range(34,721):
		var row := River.section(s)
		var pos := Vector3(-s,row.y,River.center(s))
		var y: float = reach.surface_at(pos)
		if s != 65:
			check(is_finite(y) and y <= previous+.0001,"downhill %d" % s)
			previous = y
		check(not reach.contains_horizontal(pos+Vector3.BACK*(row.z+1)),"dry bank %d" % s)
		if s == 65: continue
		check(reach.flow_at(pos).x <= 0,"current %d" % s)
		if abs(s-River.BRIDGE) <= 2: continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*10,pos-Vector3.UP*10,1))
		check(not hit.is_empty() and absf(hit.position.y-reach.bed_at(Vector2(pos.x,pos.z)))<.02,"bed %d" % s)
	check(River.section(64).y-River.section(68).y == 14,"drop")
	check(not reach.contains_horizontal(Vector3(-65,20,-744)),"air under crest")
	var bridge := Vector3(-364,4,River.center(364))
	var deck := space.intersect_ray(PhysicsRayQueryParameters3D.create(bridge,bridge-Vector3.UP*7,1))
	check(not deck.is_empty() and deck.collider.name == "TimberFootbridge","solid crossing")
	check(Water.at(self,Vector3(-212,0,River.center(212))) == reach,"lake over ocean")
	check(Water.at(self,Vector3(-760,0,-810)) != reach,"mouth")
	var log_start: Vector3 = reach.drift[0].position
	actor.global_position = Vector3(-320,.63-1.12,River.center(320))
	actor.velocity = Vector3.ZERO
	for i in 150: await physics_frame
	check(actor.swimming and actor.position.x < -321,"passive drift")
	check(reach.drift[0].position.x < log_start.x,"driftwood")
	var before := actor.position.x
	actor.face_destination(actor.position+Vector3.RIGHT*10)
	Input.action_press("move_forward")
	for i in 120: await physics_frame
	Input.action_release("move_forward")
	check(actor.position.x > before+1,"upstream control")
	actor.global_position = Vector3(-480,.2,River.center(480))
	actor.velocity = Vector3.ZERO
	for i in 55: await physics_frame
	check(not actor.swimming and actor.is_on_floor(),"ford wading")
	actor.global_position = Vector3(-212,-.36,River.center(212))
	actor.velocity = Vector3.ZERO
	for i in 40: await physics_frame
	check(actor.swimming,"lake swimming")
	# Traverse the entire deck with movement input and no position correction.
	var approach := Vector2(-364,River.center(364)-16)
	actor.global_position = current_scene._ground(approach,.2)
	actor.velocity = Vector3.ZERO
	actor.face_destination(actor.position+Vector3.BACK*35)
	for i in 25: await physics_frame
	var wet := false
	Input.action_press("move_forward")
	for i in 1100:
		await physics_frame
		wet = wet or actor.swimming
		if actor.position.z > approach.y+31: break
	Input.action_release("move_forward")
	print("Bridge progress ",actor.position.z-approach.y)
	check(not wet and actor.position.z > approach.y+31,"continuous dry bridge crossing")
	var view := Camera3D.new()
	root.add_child(view)
	view.make_current()
	view.position = Vector3(-212,-1,River.center(212))
	await process_frame
	await process_frame
	check(view.environment == reach.fog,"freshwater visibility")
	view.position.y = 5
	await process_frame
	await process_frame
	check(view.environment == null,"dry camera restored")
	view.queue_free()
	if "--export-relief" in OS.get_cmdline_user_args():
		var file := FileAccess.open("/tmp/river.bin",FileAccess.WRITE)
		var arrays: Array = reach.get_node("RiverAndFalls").mesh.surface_get_arrays(0)
		for i in arrays[Mesh.ARRAY_INDEX]:
			var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
			var foam: float = arrays[Mesh.ARRAY_TEX_UV2][i].y
			file.store_buffer(PackedFloat32Array([v.x,-v.z,v.y,foam]).to_byte_array())
		file.close()
	print("Esperanza ",checks-failures,"/",checks)
	quit(1 if failures else 0)
