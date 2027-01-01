extends Node3D
## Bounded, deterministic chunk streaming. Shared edge samples, physical near chunks.
const Geo := preload("res://scripts/world/island_geography.gd")
const CHUNK := 256
const STEP := 8
var geography := Geo.new()
var chunks: Dictionary = {}
var _material := ShaderMaterial.new()
var _road_material := StandardMaterial3D.new()
var flora := preload("res://scripts/world/island_flora.gd").new()

func _ready() -> void:
	_material.shader = preload("res://scripts/world/island_ground.gdshader")
	_material.set_shader_parameter("cliff",preload("res://assets/textures/pbr/rock_face/Diffuse.jpg"))
	_material.set_shader_parameter("rock_normal",preload("res://assets/textures/pbr/rock_face/nor_gl.jpg"))
	_material.set_shader_parameter("rock_roughness",preload("res://assets/textures/pbr/rock_face/Rough.jpg"))
	Geo.Highlands.mark_trail(self,geography)
	_road_material.albedo_color = Color("#817c6e")
	_road_material.roughness = 1.0
	var volume := preload("res://scripts/world/island_ocean.gd").new()
	volume.name = "IslandOceanVolume"
	volume.ground = _material
	add_child(volume)
	_build_roads()
	add_child(preload("res://scripts/world/river_reach.gd").new())

func _key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))

var pending: Array[Vector2i] = []

# Only packed arrays cross threads. Geography is read-only after world setup.
# Leave the active key in pending so a changed focus can cancel its publication.
var _builder := Thread.new()
var _building: Vector2i

func _exit_tree() -> void:
	if _builder.is_started():
		_builder.wait_to_finish()

func _process(_delta: float) -> void:
	if _builder.is_started():
		if _builder.is_alive():
			return
		var sample: Array = _builder.wait_to_finish()
		if _building in pending:
			pending.erase(_building)
			_publish_chunk(_building, sample)
	if not pending.is_empty():
		_building = pending.front()
		if _builder.start(_sample_chunk.bind(_building, geography)) != OK:
			_make_chunk(pending.pop_front())

func stream_at(p: Vector2, parked: Vector2, incremental := false) -> void:
	pending.clear()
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
		if chunks.has(k): continue
		# Keep collision under both bodies synchronous, including checkpoint restores.
		if incremental and k != _key(p) and k != _key(parked):
			pending.append(k)
		else:
			_make_chunk(k)

func _make_chunk(k: Vector2i) -> void:
	_publish_chunk(k, _sample_chunk(k, geography))

static func _sample_chunk(k: Vector2i, geo: Geo) -> Array:
	var origin := Vector2(k * CHUNK)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var moisture := PackedVector2Array()
	var indices := PackedInt32Array()
	var heights := PackedFloat32Array()
	# Refine independent world axes so both sides of every seam have
	# identical vertices, even where the neighbouring chunk is coarser.
	var dx := 2 if k.x == -1 else 4 if (k.x >= -3 and k.x <= 2) or k.x >= 4 else STEP
	var dz := 2 if k.y <= -3 else STEP
	var count := floori(float(CHUNK) / dx) + 1
	var rows := floori(float(CHUNK) / dz) + 1
	for z in rows:
		for x in count:
			heights.append(geo.height(origin + Vector2(x * dx,z * dz)))
	for z in rows:
		for x in count:
			var j := z*count+x
			var h := heights[j]
			var world := origin + Vector2(x*dx,z*dz)
			# Central differences at shared boundaries use a fixed world offset
			# on both sides even when the grid spacing changes.
			var gx := (heights[j+1]-heights[j-1])/(2*dx) if x > 0 and x < count-1 else (geo.height(world+Vector2(4,0))-geo.height(world-Vector2(4,0)))/8
			var gz := (heights[j+count]-heights[j-count])/(2*dz) if z > 0 and z < rows-1 else (geo.height(world+Vector2(0,4))-geo.height(world-Vector2(0,4)))/8
			var grade := Vector2(gx,gz).length()
			var color := Geo.tint(h)
			if h > 6.0:
				color = color.lerp(Color("9d8b68"),smoothstep(.37,.89,grade)*.68)
				color = color.darkened(.12*(1.0+sin(world.x*.11)*cos(world.y*.14)))
			var trail := 1.0-smoothstep(1,4.5,Geo.Highlands.distance_to_trail(world)) if world.y < -580 else 0.0
			color = color.lerp(Color("bd915e"),trail)
			var bank := Geo.River.margin(world)
			moisture.append(Vector2(1.0-smoothstep(.2,3.5,bank),float(bank > 12.0)))
			if bank < 40 and world.x > -600 and h > .45:
				var growth := smoothstep(1,7,bank)*(1.0-smoothstep(20,40,bank))
				color = color.lerp(Color("728447"),growth*.78*(1.0-smoothstep(5,16,h)))
			if bank < 5:
				color = Color("645442").lerp(color,smoothstep(-1,5,bank))
			color.a = smoothstep(.55,1.25,grade)*smoothstep(22,50,h)*(1.0-trail)
			if bank < 28 and world.x > -110 and world.x < -32:
				color.a = maxf(color.a,smoothstep(.25,.82,grade)*(1.0-smoothstep(12,28,bank)))
			if world.x > 1100 and h > -.5:
				color.a = maxf(color.a,smoothstep(.25,.75,grade))
			vertices.append(Vector3(x*dx,h,z*dz))
			normals.append(Vector3(-gx,1,-gz).normalized())
			colors.append(color)
			if x+1 < count and z+1 < rows:
				indices.append_array(PackedInt32Array([j,j+1,j+count,j+1,j+count+1,j+count]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = moisture
	arrays[Mesh.ARRAY_INDEX] = indices
	return [arrays, heights, Vector2i(dx,dz), count]

func _publish_chunk(k: Vector2i, sample: Array) -> void:
	var origin := Vector2(k * CHUNK)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,sample[0])
	mesh.surface_set_material(0,_material)
	var body := StaticBody3D.new()
	body.position = Vector3(origin.x,0,origin.y)
	body.set_meta("surface_type","grass")
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	flora.populate(body,k,geography,sample[1],sample[2],sample[3])
	add_child(body)
	chunks[k] = body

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

