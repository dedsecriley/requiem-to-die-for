extends SceneTree
## Linux preview exporter. No gameplay or saved state changes.
const Terrain := preload("res://scripts/world/island_terrain.gd")

func _init() -> void: call_deferred("_export")

func _export() -> void:
	var terrain := Terrain.new()
	root.add_child(terrain)
	var plants := FileAccess.open("/tmp/coast.csv",FileAccess.WRITE)
	terrain.flora.batch_ready.connect(func(body: StaticBody3D,kind: int,batch: Array) -> void:
		for pose: Transform3D in batch:
			var t := body.transform*pose
			var row := PackedStringArray([str(kind)])
			for v in [t.origin,t.basis.x,t.basis.y,t.basis.z]:
				row.append_array([str(v.x),str(v.y),str(v.z)])
			plants.store_csv_line(row)
	)
	for x in range(3,6):
		for z in range(-1,3):
			terrain._make_chunk(Vector2i(x,z))
	plants.close()
	var file := FileAccess.open("/tmp/coast.bin",FileAccess.WRITE)
	for body: Node3D in terrain.chunks.values():
		var arrays: Array = body.get_child(0).mesh.surface_get_arrays(0)
		for i in arrays[Mesh.ARRAY_INDEX]:
			var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]+body.position
			var c: Color = arrays[Mesh.ARRAY_COLOR][i]
			file.store_buffer(PackedFloat32Array([v.x,-v.z,v.y,c.r,c.g,c.b,c.a]).to_byte_array())
	file.close()
	var ocean := terrain.get_node("IslandOceanVolume")
	var sea := FileAccess.open("/tmp/surf.bin",FileAccess.WRITE)
	for z in range(-32,608,2):
		for x in range(1024,1664,2):
			var p := Vector3(x,0,z)
			var y: float = ocean.surface_at(p)
			sea.store_buffer(PackedFloat32Array([x,-z,y,y-terrain.geography.height(Vector2(x,z))]).to_byte_array())
	sea.close()
	quit()
