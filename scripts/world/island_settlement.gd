extends Node3D
## Shared local-coordinate island settlement used by both world entry points.
const Geo := preload("res://scripts/world/island_geography.gd")
const Catalog := preload("res://scripts/ui/atlas_catalog.gd")
const Rig := preload("res://scripts/character/character_rig.gd")
const RegionalCoachStopScript := preload("res://scripts/world/regional_coach_stop.gd")
var player: CharacterBody3D
var mateo_car: VehicleBody3D
var terrain: Node3D
var catalog := Catalog.new(Geo.PATH)
var village
var residents: Array[Node3D] = []
var supplies := {"bite":3,"sip":3,"medicine":1}
var street
var serving

func _collision(parent: Node3D, shape: Shape3D, offset: Vector3) -> void:
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = offset
	parent.add_child(col)

func _ground(p: Vector2, offset := 0.0) -> Vector3:
	return Vector3(p.x,terrain.geography.height(p)+offset,p.y)

func _xz(p: Vector3) -> Vector2: return Vector2(p.x,p.z)

var deferred_build := false
var build_queue: Array[Callable] = []

func build_part(action: Callable) -> void:
	if deferred_build:
		build_queue.append(action)
	else:
		action.call()

func build_actor(_point: Vector2, action: Callable) -> void:
	build_part(action)

func _build_landmarks(include_coaches := true) -> void:
	_roadside()
	for p in catalog.pois:
		build_part(_landmark.bind(p, include_coaches))

func _landmark(p: Dictionary, include_coaches: bool) -> void:
	var at := catalog.point(p,true)
	var base := Node3D.new()
	base.position = _ground(at + Vector2(5,3))
	add_child(base)
	var color := catalog.category_color(p.category)
	_box(base,Vector3(0,1.5,0),Vector3(0.3,3,0.3),Color("#e2d2ab"))
	_box(base,Vector3(0,2.75,0),Vector3(3.8,0.8,0.18),color)
	var sign_text := Label3D.new()
	sign_text.text = p.name
	sign_text.position = Vector3(0,2.75,0.11)
	sign_text.font_size = 48
	sign_text.visibility_range_end = 95
	sign_text.pixel_size = 0.008
	sign_text.modulate = Color.WHITE
	sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	base.add_child(sign_text)
	if p.category in ["transport","service"]:
		var models := {"island_market":"market_rosa","island_workshop":"warsaw_garage","island_station":"cafe_solis","island_crossroads":"clinic_ruiz"}
		if models.has(p.id):
			var block: Node3D = load("res://assets/architecture/bldg_%s.glb"%models[p.id]).instantiate()
			var center: Vector2 = at+Vector2(16,13)
			block.position = _ground(center)
			block.rotation.y = PI
			for mesh in block.find_children("*","MeshInstance3D",true,false):
				mesh.visibility_range_end = 240
			add_child(block)
			village.door(block,Vector3(0,0,4.2),"café" if p.id=="island_station" else ("workshop" if p.id=="island_workshop" else ("market" if p.id=="island_market" else "clinic")))
			var shape := BoxShape3D.new()
			shape.size = Vector3(13 if p.id=="island_workshop" else 8,4,4.4)
			var wall := StaticBody3D.new()
			block.add_child(wall)
			_collision(wall,shape,Vector3.UP*2)
			return
		base.set_meta("shop",true)
		village.door(base,Vector3(4,0,2.12),"supper club" if p.id=="island_harbor" else "café")
		if p.id=="island_harbor": village.model(base,"Decoration_Fish",Vector3(4,2.3,1.63),0.45)
		_box(base,Vector3(4,1.4,0),Vector3(4,2.8,3),Color("#bfad88"))
		_box(base,Vector3(4,2.95,0),Vector3(4.6,0.35,3.6),Color("#a06647"))
	elif p.category=="landmark" and p.id!="island_farm":
		village.door(base,Vector3(4,0,2.2),"lodge")
		_box(base,Vector3(4,2,0),Vector3(2,4,2),Color("#d7c29a"))
		_box(base,Vector3(4,4.3,0),Vector3(2.5,0.6,2.5),color)
	if include_coaches and p.id in ["island_station", "island_harbor"]:
		var coach := Node3D.new()
		coach.name = "ReturnCoach_" + str(p.id)
		coach.set_script(RegionalCoachStopScript)
		coach.set("destination_region", "puerto_solis")
		coach.set("destination_stop", "terminal")
		coach.set("prompt_label", "Board 1976 Coach back to Puerto Solís")
		coach.position = _ground(at + Vector2(2, 1.5))
		add_child(coach)
		player.register_interactable(coach)

func _box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh.visibility_range_end = 220 if dimensions.y > 1 else 150
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mesh.mesh = box
	body.add_child(mesh)
	var shape := BoxShape3D.new()
	shape.size = dimensions
	_collision(body,shape,Vector3.ZERO)
	parent.add_child(body)

func _roadside() -> void:
	var roads = terrain.geography.roads
	var rng := RandomNumberGenerator.new()
	rng.seed = 1976
	var paints := ["#e0ae74","#cbdbbc","#c1785b","#e4d1ac","#91bdb7"]
	for edge in roads.edges:
		build_part(_road_segment.bind(edge, rng, paints))

func _road_segment(edge: Array, rng: RandomNumberGenerator, paints: Array) -> void:
	var roads = terrain.geography.roads
	var a: Vector2 = roads.nodes[edge[0]]
	var b: Vector2 = roads.nodes[edge[1]]
	var axis := a.direction_to(b)
	var normal := axis.orthogonal()
	for n in range(36,int(a.distance_to(b))-32,36):
		var side := 1 if n%72==0 else -1
		var plot := a+axis*n+normal*side*17
		if roads.snap(plot).distance<13 or not Geo.is_land(plot): continue
		if n%108==0 or plot.y < -320:
			var palm = preload("res://assets/architecture/prop_palm_realistic.glb").instantiate()
			palm.position = _ground(plot)
			palm.rotation.y = rng.randf()*TAU
			palm.scale = Vector3.ONE*rng.randf_range(0.75,1.22)
			for mesh in palm.find_children("*","MeshInstance3D",true,false):
				mesh.visibility_range_end = 190
			add_child(palm)
			continue
		var house := Node3D.new()
		house.position = _ground(plot)
		house.rotation.y = atan2(-normal.x*side,-normal.y*side)
		add_child(house)
		village.door(house,Vector3(0,0,3.25),"home")
		var width := rng.randf_range(5.4,8.2)
		var height := 3.25 if rng.randf()<0.75 else 5.9
		_box(house,Vector3(0,height/2-0.4,0),Vector3(width,height+0.8,5),Color(paints[rng.randi()%paints.size()]))
		_box(house,Vector3(0,height+0.14,0),Vector3(width+0.72,0.3,6),Color("#914c39"))
		var art = preload("res://scripts/world/station_outdoors.gd")
		art.part(house,Vector3(0,1.08,2.53),Vector3(1.12,2.23,0.1),Color("#664332"))
		art.part(house,Vector3(0,2.45,3),Vector3(2.25,0.1,1.3),Color("#486459")).rotation.x = 0.19
		for floor_index in (2 if height>5 else 1):
			for x in [-1.7,1.7]:
				var glass = art.part(house,Vector3(x,1.5+floor_index*2.55,2.53),Vector3(1.1,1.25,0.09),Color("#263f45"))
				glass.add_to_group("island_windows")
		for node in house.find_children("*","MeshInstance3D",true,false):
			node.visibility_range_end = 220 if node.get_parent() is StaticBody3D else 100
