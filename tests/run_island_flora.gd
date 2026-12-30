extends SceneTree
const Terrain := preload("res://scripts/world/island_terrain.gd")
const Flora := preload("res://scripts/world/island_flora.gd")
var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if failures < 6: printerr("FAIL ",label)
		failures += 1

func _init() -> void: call_deferred("_run")

func _run() -> void:
	var terrain := Terrain.new()
	root.add_child(terrain)
	terrain.flora.batch_ready.connect(func(body: StaticBody3D, kind: int, placements: Array) -> void:
		body.set_meta("batch%d" % kind, placements)
	)
	var start := Time.get_ticks_msec()
	terrain.stream_at(Vector2(240,-704),Vector2(0,80))
	print("Stream ",terrain.chunks.size()," chunks in ",Time.get_ticks_msec()-start," ms")
	await physics_frame
	await physics_frame
	# Remove only the obstacle hulls for the soil probe. The triangles
	# beneath them must still intersect every root or rock footprint.
	var space := terrain.get_world_3d().direct_space_state
	for body: StaticBody3D in terrain.chunks.values():
		for child in body.get_children():
			if child is CollisionShape3D and child.shape is ConvexPolygonShape3D:
				child.set_deferred("disabled",true)
	await physics_frame
	await physics_frame
	var counts := [0,0,0,0,0,0]
	var file: FileAccess
	if "--export-relief" in OS.get_cmdline_user_args():
		file = FileAccess.open("/tmp/flora.csv",FileAccess.WRITE)
	for body: StaticBody3D in terrain.chunks.values():
		var solids := 0
		var shapes := 0
		for node in body.get_children():
			if node is CollisionShape3D and node.shape is ConvexPolygonShape3D:
				shapes += 1
			if not node is MultiMeshInstance3D: continue
			var kind := int(node.name.trim_prefix("Flora"))
			var mm: MultiMesh = node.multimesh
			counts[kind] += mm.instance_count
			if kind <= Flora.ROCK: solids += mm.instance_count
			for i in mm.instance_count:
				var t: Transform3D = body.transform * body.get_meta("batch%d" % kind)[i]
				var p := Vector2(t.origin.x,t.origin.z)
				check(not Flora.protected_site(p,terrain.geography),"clearance "+str(p))
				check(t.origin.y > 0 and t.basis.determinant() > 0,"dry ground")
				var ray := PhysicsRayQueryParameters3D.create(t.origin+Vector3.UP*2,t.origin-Vector3.UP,1)
				var hit := space.intersect_ray(ray)
				check(not hit.is_empty() and hit.position.y >= t.origin.y-.001 and hit.position.y < t.origin.y+1.1,"soil contact "+str(t.origin))
				if file:
					var row := PackedStringArray([str(kind)])
					for v in [t.origin,t.basis.x,t.basis.y,t.basis.z]:
						row.append_array([str(v.x),str(v.y),str(v.z)])
					file.store_csv_line(row)
		check(solids == shapes,"matching obstacle hulls")
	if file: file.close()
	for count in counts: check(count > 0,"missing biome")
	var grid := PackedFloat32Array([0,2,4,10])
	check(Flora.sample_ground(Vector2(1,2),grid,Vector2i(4,8),2).is_equal_approx(Vector3(.5,1.5,.5)),"first face")
	check(Flora.sample_ground(Vector2(3,6),grid,Vector2i(4,8),2).is_equal_approx(Vector3(1.5,6.5,1)),"second face")
	for edge in terrain.geography.roads.edges:
		var a: Vector2 = terrain.geography.roads.nodes[edge[0]]
		var b: Vector2 = terrain.geography.roads.nodes[edge[1]]
		for i in 17:
			for offset in [-19,-12,0,12,19]:
				var pos: Vector2 = a.lerp(b,i/16.0)+(b-a).normalized().orthogonal()*offset
				var snap: Dictionary = terrain.geography.roads.snap(pos)
				var expected: Vector2 = snap.point if snap.distance < 18 else Vector2.INF
				var actual := terrain.geography.road_point(pos)
				check(actual == expected or actual.is_equal_approx(expected),"road spatial index")
	var key := Vector2i(0,-3)
	var before: StaticBody3D = terrain.chunks[key]
	var first: Transform3D = before.get_meta("batch0")[0]
	terrain.stream_at(Vector2(1100,600),Vector2(1100,600))
	await process_frame
	check(not is_instance_valid(before),"unload old colliders")
	terrain.stream_at(Vector2(240,-704),Vector2(0,80))
	check(first == terrain.chunks[key].get_meta("batch0")[0],"repeatable placement")
	print("Flora ",checks-failures,"/",checks," counts ",counts)
	quit(1 if failures else 0)
