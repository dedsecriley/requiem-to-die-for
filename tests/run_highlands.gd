extends SceneTree
const Geo := preload("res://scripts/world/island_geography.gd")
const Terrain := preload("res://scripts/world/island_terrain.gd")
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1
func _init() -> void: call_deferred("_run")
func _run() -> void:
	var terrain := Terrain.new()
	root.add_child(terrain)
	terrain.stream_at(Vector2(240,-704),Vector2(0,80))
	await physics_frame
	await physics_frame
	var space := terrain.get_world_3d().direct_space_state
	var max_grade := 0.0
	for x in range(40,441,2):
		var p := Vector3(x,340,Geo.Highlands.trail_z(x))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*400,1))
		check(not hit.is_empty(),"trail collision %d" % x)
		if hit.is_empty(): continue
		max_grade = maxf(max_grade,rad_to_deg(hit.normal.angle_to(Vector3.UP)))
		check(hit.normal.y > cos(deg_to_rad(42.0)),"trail slope %d" % x)
		if x==440: check(hit.position.y>220,"summit elevation")
	for edge in terrain.geography.roads.edges:
		for i in 51:
			var a: Vector2 = terrain.geography.roads.nodes[edge[0]]
			var b: Vector2 = terrain.geography.roads.nodes[edge[1]]
			check(Geo.Highlands.relief(a.lerp(b,i/50.0))<0.001,"road clearance")
	print("Highlands ",checks-failures,"/",checks," max trail slope ",max_grade)
	if "--export-relief" in OS.get_cmdline_user_args():
		var file := FileAccess.open("/tmp/viento.bin",FileAccess.WRITE)
		for key in terrain.chunks:
			var body: StaticBody3D = terrain.chunks[key]
			var mesh: Mesh = body.get_child(0).mesh
			for surface in mesh.get_surface_count():
				var arrays := mesh.surface_get_arrays(surface)
				for j in arrays[Mesh.ARRAY_VERTEX].size():
					var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][j]+body.position
					var c: Color = arrays[Mesh.ARRAY_COLOR][j]
					file.store_buffer(PackedFloat32Array([v.x,-v.z,v.y,c.r,c.g,c.b,surface]).to_byte_array())
		file.close()
	quit(1 if failures else 0)
