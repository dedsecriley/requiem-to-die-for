extends SceneTree
# Export the actual runtime cabin dimensions and material assignments for offline look development.
func _initialize() -> void:
	call_deferred("export_cabins")

func export_cabins() -> void:
	for kind in ["train","bus"]:
		var cabin = load("res://scripts/world/transit_cabin.gd").new()
		root.add_child(cabin)
		cabin.build(kind=="train")
		var data := []
		for n in cabin.find_children("*","MeshInstance3D",true,false):
			if not n is MeshInstance3D:
				continue
			var cylinder := n.mesh is CylinderMesh
			var size: Vector3 = Vector3(n.mesh.height,n.mesh.top_radius*2,n.mesh.top_radius*2) if cylinder else n.mesh.size
			var p: Vector3 = n.global_position
			data.append([[p.x,-p.z,p.y],[size.x,size.z,size.y],n.rotation.x,cabin.fabrics.find_key(n.material_override),cylinder])
		var file := FileAccess.open("/tmp/"+kind+".json",FileAccess.WRITE)
		file.store_string(JSON.stringify(data))
		file.close()
		cabin.free()
	quit()
