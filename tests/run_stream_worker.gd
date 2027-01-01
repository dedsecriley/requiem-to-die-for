extends SceneTree
## Exercise cancellation, deterministic publication and joining during teardown.
func _init(): call_deferred("run")

func run():
	var terrain = load("res://scripts/world/island_terrain.gd").new()
	root.add_child(terrain)
	terrain.set_process(false)
	var a := Vector2(-100,-700)
	var b := Vector2(1300,760)
	terrain.stream_at(a,a,true)
	terrain._process(0)
	var stale: Vector2i = terrain._building
	terrain.stream_at(b,b,true)
	var center: Vector2i = terrain._key(b)
	if not terrain.chunks.has(center) or stale in terrain.pending:
		quit(1)
		return
	var wanted: Vector2i = terrain.pending.front()
	var limit := Time.get_ticks_msec()+15000
	while not terrain.chunks.has(wanted) and Time.get_ticks_msec() < limit:
		terrain._process(0)
		OS.delay_msec(2)
		await process_frame
	if terrain.chunks.has(stale) or not terrain.chunks.has(wanted):
		quit(1)
		return
	var body: StaticBody3D = terrain.chunks[wanted]
	var mesh: ArrayMesh = body.get_child(0).mesh
	var actual := mesh.surface_get_arrays(0)
	var expected: Array = terrain._sample_chunk(wanted, terrain.geography)[0]
	var ok: bool = actual[Mesh.ARRAY_VERTEX] == expected[Mesh.ARRAY_VERTEX] and body.get_child(1).shape != null
	terrain.free()
	print("Stream worker passed ", ok)
	quit(0 if ok else 1)
