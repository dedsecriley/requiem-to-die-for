extends Node3D
## Bounded, deterministic chunk streaming. Shared edge samples, physical near chunks.
const Geo := preload("res://scripts/world/island_geography.gd")
const CHUNK := 256
const STEP := 8
var geography := Geo.new()
var chunks: Dictionary = {}
var _stone := StandardMaterial3D.new()
var _material := StandardMaterial3D.new()
var _road_material := StandardMaterial3D.new()
var _tree_trunk := CylinderMesh.new()
var _tree_canopy := SphereMesh.new()
var _rock := SphereMesh.new()

func _ready() -> void:
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 1.0
	_stone.albedo_texture = preload("res://assets/textures/pbr/rock_face/Diffuse.jpg")
	_stone.normal_enabled = true
	_stone.normal_texture = preload("res://assets/textures/pbr/rock_face/nor_gl.jpg")
	_stone.roughness_texture = preload("res://assets/textures/pbr/rock_face/Rough.jpg")
	_stone.uv1_triplanar = true
	_stone.uv1_world_triplanar = true
	_stone.uv1_scale = Vector3.ONE * .15
	Geo.Highlands.mark_trail(self,geography)
	_road_material.albedo_color = Color("#817c6e")
	_road_material.roughness = 1.0
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8000,8000)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#327b90")
	mat.roughness = 0.35
	plane.material = mat
	water.mesh = plane
	water.position.y = 0.0
	add_child(water)
	var volume := preload("res://scripts/world/water_volume.gd").new()
	volume.name = "IslandOceanVolume"
	volume.extent = plane.size
	add_child(volume)
	_tree_trunk.top_radius = 0.15
	_tree_trunk.bottom_radius = 0.23
	_tree_trunk.height = 3.0
	_tree_trunk.radial_segments = 6
	_tree_canopy.radius = 1.7
	_tree_canopy.height = 3.0
	_tree_canopy.radial_segments = 7
	_tree_canopy.rings = 3
	_rock.radius = 0.65
	_rock.height = 0.8
	_rock.radial_segments = 6
	_rock.rings = 3
	for entry in [[_tree_trunk,"#765742"],[_tree_canopy,"#44653f"],[_rock,"#8a8578"]]:
		var mat_decor := StandardMaterial3D.new()
		mat_decor.albedo_color = Color(entry[1])
		entry[0].material = mat_decor
	_build_roads()

func _key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))

func stream_at(p: Vector2, parked: Vector2) -> void:
	var needed := {}
	for focus in [p, parked]:
		var c := _key(focus)
		var radius := 2 if focus == p else 1
		for x in range(-radius, radius + 1):
			for z in range(-radius, radius + 1):
				var k := c + Vector2i(x,z)
				if Geo.BOUNDS.intersects(Rect2(Vector2(k * CHUNK), Vector2(CHUNK,CHUNK))):
					needed[k] = true
	for k in chunks.keys():
		if not needed.has(k):
			remove_child(chunks[k])
			chunks[k].queue_free()
			chunks.erase(k)
	for k in needed:
		if not chunks.has(k):
			_make_chunk(k)

func _make_chunk(k: Vector2i) -> void:
	var origin := Vector2(k * CHUNK)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cliffs := SurfaceTool.new()
	cliffs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rocky := false
	var heights := PackedFloat32Array()
	var count := CHUNK / STEP + 1
	for z in count:
		for x in count:
			heights.append(geography.height(origin + Vector2(x * STEP,z * STEP)))
	for z in count - 1:
		for x in count - 1:
			var j := z*count+x
			var grade := Vector2(heights[j+1]-heights[j],heights[j+count]-heights[j]).length()/STEP
			var stone := heights[j] > 36 and grade > .78 and origin.y < -256
			var builder := cliffs if stone else st
			rocky = rocky or stone
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var coord: Vector2i = Vector2i(x,z) + corner
				var h := heights[coord.y * count + coord.x]
				var color := Geo.tint(h)
				var world := origin + Vector2(coord * STEP)
				if world.y < -580 and Geo.Highlands.distance_to_trail(world) < 4.1:
					color = Color("c79d67")
				builder.set_color(color)
				builder.add_vertex(Vector3(coord.x * STEP,h,coord.y * STEP))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0,_material)
	if rocky:
		cliffs.generate_normals()
		cliffs.commit(mesh)
		mesh.surface_set_material(1,_stone)
	var body := StaticBody3D.new()
	body.position = Vector3(origin.x,0,origin.y)
	body.set_meta("surface_type","grass")
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	add_child(body)
	chunks[k] = body
	_decorate(body,k,origin)

func _build_roads() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for edge in geography.roads.edges:
		var a: Vector2 = geography.roads.nodes[edge[0]]
		var b: Vector2 = geography.roads.nodes[edge[1]]
		var w := (b-a).normalized().orthogonal() * 3.8
		var n := ceili(a.distance_to(b) / 5.0)
		for i in n:
			var q := a.lerp(b,float(i)/n)
			var r := a.lerp(b,float(i+1)/n)
			for p in [q-w,q+w,r-w,q+w,r+w,r-w]:
				st.add_vertex(Vector3(p.x,geography.height(p)+0.18,p.y))
	st.generate_normals()
	var visual := MeshInstance3D.new()
	visual.mesh = st.commit()
	visual.material_override = _road_material
	_road_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := StaticBody3D.new()
	body.set_meta("surface_type","dry_asphalt")
	var col := CollisionShape3D.new()
	col.shape = visual.mesh.create_trimesh_shape()
	body.add_child(col)
	body.add_child(visual)
	add_child(body)

func _decorate(body: Node3D, key: Vector2i, origin: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 1976
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	for i in 55:
		var local := Vector2(rng.randf_range(5,CHUNK-5),rng.randf_range(5,CHUNK-5))
		var world := origin+local
		var h := geography.height(world)
		if h > 160 or Geo.Highlands.distance_to_trail(world)<6.0: continue
		if h < 3.0 or geography.roads.snap(world).distance < 17.0: continue
		var occupied := false
		for p in geography.data.pois:
			if world.distance_to(Vector2(p.position[0],p.position[1])) < 22.0:
				occupied = true
				break
		if occupied: continue
		var scale_factor := rng.randf_range(0.7,1.45)
		var basis := Basis.from_scale(Vector3.ONE * scale_factor)
		if h < 7.0 or rng.randf() < 0.22:
			rocks.append(Transform3D(basis,Vector3(local.x,h+0.2,local.y)))
		else:
			trunks.append(Transform3D(basis,Vector3(local.x,h+1.5*scale_factor,local.y)))
			crowns.append(Transform3D(basis,Vector3(local.x,h+3.2*scale_factor,local.y)))
	_batch(body,_tree_trunk,trunks)
	_batch(body,_tree_canopy,crowns)
	_batch(body,_rock,rocks)

func _batch(parent: Node3D, mesh: Mesh, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	parent.add_child(instance)
