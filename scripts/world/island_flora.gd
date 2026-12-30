extends RefCounted
## One shared set of meshes and obstacle hulls. Each streamed chunk owns
## its batches and collision so unloading never leaves invisible obstacles.
# The headless dummy renderer cannot read MultiMesh transforms back.
signal batch_ready(body: StaticBody3D, kind: int, placements: Array)
const River := preload("res://scripts/world/esperanza.gd")
const Highlands := preload("res://scripts/world/highlands.gd")
const WIND := preload("res://scripts/world/island_wind.gdshader")
const MODELS := [
	preload("res://assets/environment/isla/CommonTree_1.glb"),
	preload("res://assets/environment/isla/CommonTree_4.glb"),
	preload("res://assets/environment/isla/PalmTree_1.glb"),
	preload("res://assets/environment/isla/rock_largeA.glb"),
	preload("res://assets/environment/isla/Bush_1_A_Color1.glb"),
	preload("res://assets/environment/isla/Plant_3.glb")
]
enum { BROAD, SMALL, PALM, ROCK, BUSH, HERB }
var meshes: Array[Mesh] = []
var hulls: Array[Shape3D] = []
var density := FastNoiseLite.new()

func _init() -> void:
	density.seed = 1976
	density.frequency = .008
	for i in MODELS.size():
		var scene: Node = MODELS[i].instantiate()
		var instance := scene as MeshInstance3D
		if not instance:
			instance = scene.find_children("*","MeshInstance3D",true,false)[0]
		var mesh: Mesh = instance.mesh.duplicate()
		scene.free()
		meshes.append(mesh)
		if i == ROCK:
			var stone := StandardMaterial3D.new()
			stone.vertex_color_use_as_albedo = true
			stone.roughness = 1.0
			mesh.surface_set_material(0,stone)
			hulls.append(mesh.create_convex_shape())
			continue
		var leaves := ShaderMaterial.new()
		leaves.shader = WIND
		leaves.set_shader_parameter("height",mesh.get_aabb().size.y)
		mesh.surface_set_material(0,leaves)
		if i < ROCK:
			# Use actual trunk vertices below the first branches, including palm lean.
			var points := PackedVector3Array()
			for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if v.y < (3.8 if i == PALM else 2.1):
					points.append(v)
			var trunk := ConvexPolygonShape3D.new()
			trunk.points = points
			hulls.append(trunk)

# Both triangles share the top-right to bottom-left diagonal in island_terrain.
# Returns the two partial derivatives and the interpolated ground height.
static func sample_ground(local: Vector2, heights: PackedFloat32Array, step: Vector2i, stride: int) -> Vector3:
	var cell := local / Vector2(step)
	var i := floori(cell.y) * stride + floori(cell.x)
	var f := cell - cell.floor()
	var a := heights[i]
	var b := heights[i+1]
	var c := heights[i+stride]
	var d := heights[i+stride+1]
	if f.x + f.y > 1.0:
		return Vector3((d-c)/step.x,d+(1-f.x)*(c-d)+(1-f.y)*(b-d),(d-b)/step.y)
	return Vector3((b-a)/step.x,a+f.x*(b-a)+f.y*(c-a),(c-a)/step.y)

static func protected_site(world: Vector2, geo: RefCounted) -> bool:
	if River.margin(world) < 4 or absf(world.x+River.BRIDGE)<5 and absf(world.y-River.center(River.BRIDGE))<22: return true
	if world.distance_to(Vector2(9,89)) < 62 or Highlands.distance_to_trail(world) < 10:
		return true
	if geo.road_point(world).is_finite(): return true
	for poi in geo.data.pois:
		if world.distance_to(Vector2(poi.position[0],poi.position[1])) < 26: return true
	return false

func populate(body: StaticBody3D, key: Vector2i, geo: RefCounted, heights: PackedFloat32Array, step: Vector2i, stride: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + 1976
	var origin := Vector2(body.position.x,body.position.z)
	var batches: Array = []
	for i in meshes.size(): batches.append([])
	# Jittered cells preserve at least ten metres between major plants,
	# including across independently seeded chunk boundaries.
	for z in 16:
		for x in 16:
			var p := Vector2(x*16+8,z*16+8) + Vector2(rng.randf_range(-3,3),rng.randf_range(-3,3))
			var ground := sample_ground(p,heights,step,stride)
			var grade := Vector2(ground.x,ground.z).length()
			var intertidal := origin.x+p.x > 1100 and ground.y >= .65 and ground.y < 2.3
			if (ground.y < 1.6 and not intertidal) or ground.y > 205 or grade > .85: continue
			var world := origin+p
			var cover := density.get_noise_2dv(world)
			if rng.randf() > .62 + cover*.74 or protected_site(world,geo): continue
			var kind := SMALL if rng.randf() < .55 else BROAD
			if ground.y < 7: kind = PALM
			if intertidal or grade > .53 or ground.y > 140 or rng.randf() < .11: kind = ROCK
			var size := rng.randf_range(.78,1.13)
			var sink := .09 + grade*.49
			if kind == ROCK:
				size *= .78
				sink = .33 + grade*.48
			var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size)
			var at := Transform3D(basis,Vector3(p.x,ground.y-sink*size,p.y))
			batches[kind].append(at)
			var shape := CollisionShape3D.new()
			shape.shape = hulls[kind]
			shape.transform = at
			body.add_child(shape)
			if kind == ROCK or ground.y < 4: continue
			for j in rng.randi_range(1,4):
				var q := p + Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.6,4.8)
				var soil := sample_ground(q,heights,step,stride)
				if soil.y < 2 or protected_site(origin+q,geo): continue
				var up := Vector3(-soil.x,1,-soil.z).normalized()
				if up.y < .78: continue
				var tilt := Basis(Quaternion(Vector3.UP,up))
				var form := tilt * Basis(Vector3.UP,rng.randf()*TAU)
				form = form.scaled(Vector3.ONE*rng.randf_range(.62,1.25))
				batches[BUSH if j == 0 else HERB].append(Transform3D(form,Vector3(q.x,soil.y-.09,q.y)))
	# Close-set soft plants along damp silt, clear of the bridge approaches.
	if key.y <= -3 and key.x >= -3 and key.x < 0:
		for x in range(2,256,2):
			var s := -(origin.x+x)
			if s < 42 or s > 705 or absf(s-River.BRIDGE)<6: continue
			for side in [-1,1]:
				var shore: float = River.center(s)+side*River.section(s).z
				var thicket := density.get_noise_2d(s*6,shore*4)
				var ledge := s >= 46 and s < 108 and x % 4 == 2
				if not ledge and thicket < -.05: continue
				for n in (1 if ledge else rng.randi_range(1,4)):
					var z: float = shore+side*rng.randf_range(4.3,8.0 if ledge else 15.0)-origin.y
					if z < 0 or z >= 256: continue
					var q := Vector2(x+rng.randf_range(-.85,.85),z)
					var pos := origin+q
					if protected_site(pos,geo): continue
					var soil := sample_ground(q,heights,step,stride)
					var grade := Vector2(soil.x,soil.z).length()
					if soil.y < .6 or grade > (1.35 if ledge else .6): continue
					var size := rng.randf_range(.72,1.36)
					var kind := ROCK if ledge else BUSH if thicket > .15 and n == 0 else HERB
					var up := Vector3(-soil.x,1,-soil.z).normalized()
					var basis := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,rng.randf()*TAU)
					basis = basis.scaled(Vector3.ONE*size)
					var at := Transform3D(basis,Vector3(q.x,soil.y-(.4 if ledge else .12),z))
					batches[kind].append(at)
					if ledge:
						var stone := CollisionShape3D.new()
						stone.shape = hulls[ROCK]
						stone.transform = at
						body.add_child(stone)
	for i in meshes.size():
		if batches[i].is_empty(): continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[i]
		mm.instance_count = batches[i].size()
		for j in mm.instance_count: mm.set_instance_transform(j,batches[i][j])
		batch_ready.emit(body,i,batches[i])
		var instance := MultiMeshInstance3D.new()
		instance.name = "Flora%d" % i
		instance.multimesh = mm
		instance.visibility_range_end = 560 if i < ROCK else 300 if i == ROCK else 145
		instance.visibility_range_end_margin = 18
		body.add_child(instance)
