extends Node3D
## Static scenery in world metres. Local randomness keeps game simulation independent.

const CROSSING = preload("res://assets/kits/downtown/Decal_Crosswalk_Wide.gltf")
const CENTER = preload("res://assets/kits/downtown/Decal_DoubleYellow_Straight.gltf")
const PAINT_START := 32.0
const SEGMENT_LENGTH := 6.0
const GROVE = preload("res://assets/memory/jungle_foliage_cluster.glb")
var grove_origins := PackedVector3Array()
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 1976
	_road_paint()
	_plant_verges()
	_inland_hills()


func _batch(label: String, mesh: Mesh, poses: Array, shadows := false) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _road_paint() -> void:
	# The asphalt is at y=0.05. Both imported meshes have negative local Y offsets.
	var crossing := CROSSING.instantiate()
	crossing.position = Vector3(8.8, 0.205, 26)
	crossing.scale = Vector3(0.67, 1, 0.86)
	crossing.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crossing)
	var stripe := CENTER.instantiate()
	var segments := []
	for index in 30:
		var z := PAINT_START + (index + 0.5) * SEGMENT_LENGTH
		segments.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.168, z)))
	_batch("HighwayPaint", stripe.get_child(0).mesh, segments)
	stripe.free()


func _grove_mesh(poses: Array) -> ArrayMesh:
	# Combine the source cluster's 32 parts once, retaining the three materials.
	var cluster := GROVE.instantiate()
	var trunks := StaticBody3D.new()
	trunks.name = "GroveTrunks"
	add_child(trunks)
	var surfaces := {}
	for part in cluster.get_children():
		if part.name.begins_with("Trunk_"):
			var bounds: AABB = part.mesh.get_aabb()
			for pose in poses:
				var shape := CylinderShape3D.new()
				var size: float = pose.basis.get_scale().x
				shape.radius = bounds.size.x * size * 0.5
				shape.height = bounds.size.y * size
				var collider := CollisionShape3D.new()
				collider.shape = shape
				collider.position = pose * (part.transform * bounds.get_center())
				trunks.add_child(collider)
		var material: Material = part.mesh.surface_get_material(0)
		if not surfaces.has(material):
			surfaces[material] = SurfaceTool.new()
		surfaces[material].append_from(part.mesh, 0, part.transform)
	var combined := ArrayMesh.new()
	for material in surfaces:
		surfaces[material].set_material(material)
		surfaces[material].commit(combined)
	cluster.free()
	return combined


func _mound(color: Color) -> SphereMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.94
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = material
	return mesh


func _plant_verges() -> void:
	var trees := []
	var scrub := []
	var stone := []
	# Inland windbreaks. Leave both sides of the avenue and the service apron accessible.
	for z in range(49, 229, 5):
		var near_shop := z >= 107 and z <= 163
		var edge := 33.0 if near_shop else 16.0 + 2.4 * sin(z * 0.16)
		for row in 2:
			var x := edge + row * 22 + rng.randf_range(-2, 2)
			if (z < 69 and row == 1) or (69 <= z and z <= 99):
				continue # Apartments and Calle Flores
			var scale_factor := rng.randf_range(0.78, 1.64)
			var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * scale_factor)
			trees.append(Transform3D(basis, Vector3(x, -0.07, z + rng.randf_range(-1.8, 1.8))))
		if z < 82 or z > 99:
			_shrub_patch(scrub, Vector3(edge - 3, 0, z))
		if z < 62 or z > 76:
			_shrub_patch(scrub, Vector3(-9.5, 0, z))
		var size := rng.randf_range(1.3, 3.8)
		stone.append(Transform3D(Basis.from_scale(Vector3(size, size * 0.53, size * 1.4)), Vector3(-13, -0.22, z)))
	for spot in [Vector3(46,0,15), Vector3(47,0,38), Vector3(11,0,42), Vector3(18,0,48),
			Vector3(11,0,128), Vector3(19,0,129), Vector3(25,0,162), Vector3(11,0,163)]:
		trees.append(Transform3D(Basis(Vector3.UP, spot.x), spot))
		_shrub_patch(scrub, spot)
	for pose in trees:
		grove_origins.append(pose.origin)
	_batch("Windbreaks", _grove_mesh(trees), trees, true)
	_batch("SeaGrape", _mound(Color("516c35")), scrub.slice(0, scrub.size(), 3))
	_batch("CoastalGrass", _leaf_fan(), scrub)
	_batch("DuneGrass", _leaf_fan(), scrub.slice(1, scrub.size(), 4).map(func(t: Transform3D) -> Transform3D:
		return Transform3D(t.basis.scaled(Vector3.ONE * 0.56), t.origin + Vector3(1.2, 0, -0.55))
	))
	_batch("ShoreRocks", _mound(Color("847966")), stone)


func _leaf_fan() -> ArrayMesh:
	# Bent, tapered leaves with darker bases. One shared mesh for both verges.
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.9
	blades.set_material(material)
	for i in 19:
		var angle := i * 2.4
		var radial := Vector3(cos(angle), 0, sin(angle))
		var width := radial.cross(Vector3.UP) * rng.randf_range(0.04, 0.095)
		var base := radial * 0.08 - Vector3.UP * 0.12
		var bend := radial * 0.31 + Vector3.UP * rng.randf_range(0.24, 0.45)
		var tip := radial * rng.randf_range(0.42, 0.78) + Vector3.UP * rng.randf_range(0.12, 0.69)
		var tint := Color("648335").lerp(Color("a69c4c"), rng.randf())
		for vertex in [base, bend - width, bend + width, bend + width, bend - width, tip]:
			blades.set_color(tint.darkened(0.6) if vertex == base else tint)
			blades.add_vertex(vertex)
	blades.generate_normals()
	return blades.commit()


func _shrub_patch(poses: Array, center: Vector3) -> void:
	for i in 8:
		var s := rng.randf_range(0.58, 1.55)
		var offset := Vector3(rng.randf_range(-1.1, 1.1), 0.05, rng.randf_range(-2.6, 2.6))
		poses.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(s, s * 0.88, s * 1.28)), center + offset))


func _inland_hills() -> void:
	# Backdrop begins beyond the ground collider at x=110, leaving the western ocean open.
	for row in 2:
		var hills := []
		for z in range(-120, 380, 27):
			var height := rng.randf_range(36, 77) + row * 38
			var size := Vector3(100 + row * 45, height, rng.randf_range(75, 138))
			hills.append(Transform3D(Basis.from_scale(size), Vector3(161 + row * 64, -2, z)))
		_batch("Ridge%d" % row, _mound(Color("537356") if row == 0 else Color("46656a")), hills)
