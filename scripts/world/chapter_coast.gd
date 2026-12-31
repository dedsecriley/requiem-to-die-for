extends "res://scripts/world/island_settlement.gd"
## Keep the chapter's X/Z coordinates fixed. Island files retain local metres.
const Terrain = preload("res://scripts/world/island_terrain.gd")
const SHIFT := Vector2(0, 1408)
const START := Vector2(0, 235)
const NORTH := Vector2(0, -620)
const END := SHIFT + NORTH
const WORLD := Rect2(-1536, -100, 3072, 2532)
var hud: CanvasLayer
var _focus := Vector2.INF
var _parked := Vector2.INF
var _rescan := 0.0
var _safe := Vector3(0, 0.8, 232)
var _isla_sign: Node3D = null
var _causeway_gate: Node3D = null

static func connect_roads(network, island):
	var first: int = network.nodes.size()
	for point in island.nodes:
		network.nodes.append(point + SHIFT)
	for edge in island.edges:
		network.edges.append([first + edge[0], first + edge[1]])
	network.edges.append([network.nodes.find(START), network.nodes.find(END)])

static func extend_catalog(town, island):
	town.categories.merge(island.categories)
	town.regions.append({"id":"isla_libre", "name":"Isla Libre", "center":[0,SHIFT.y], "height":2400})
	for source in island.pois:
		var poi: Dictionary = source.duplicate(true)
		poi.position[1] += SHIFT.y
		poi.region = "isla_libre"
		poi.chapter_only = true
		town.pois.append(poi)

func _ready():
	var chapter = get_parent()
	player = chapter.player
	mateo_car = chapter.sedan
	hud = chapter.hud
	terrain = Terrain.new()
	terrain.position = Vector3(0, -1, SHIFT.y)
	terrain.geography.connect_highway(START - SHIFT, NORTH)
	add_child(terrain)
	# The far shore is visible looking north. Keep the ground and sea, but
	# stop submitting town detail hundreds of metres beyond the causeway.
	for mesh: MeshInstance3D in chapter._mission_scene.find_children("*", "MeshInstance3D", true, false):
		if mesh.visibility_range_end > 0 or mesh.mesh == null:
			continue
		var size := mesh.get_aabb().size * mesh.global_basis.get_scale().abs()
		var extent := size[size.max_axis_index()]
		if extent < 60:
			mesh.visibility_range_end = 350 if extent < 8 else 480
			mesh.visibility_range_end_margin = 12
	_bridge(chapter._mission_scene)
	_update_stream()

func _ground(p: Vector2, offset := 0.0) -> Vector3:
	return super(p, offset) + terrain.position

func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) - SHIFT

func _bridge(town):
	var concrete = town._make_mat(Color("b4aa92"))
	var paint = town._make_mat(Color("dfba61"))
	var start := int(START.y)
	var stop := int(END.y)
	for z in range(start, stop, 20):
		var length := mini(stop - z, 20)
		var a := Vector3(0, terrain.geography.deck(z - SHIFT.y) - 0.82, z)
		var b := Vector3(0, terrain.geography.deck(z + length - SHIFT.y) - 0.82, z + length)
		var mid := (a + b) * 0.5
		var slope := -atan2(b.y-a.y,b.z-a.z)
		for side in [-1,1]:
			var rail = town._add_static_box(self, mid + Vector3(3.87 * side,0.4,0), Vector3(0.25,0.88,a.distance_to(b)+0.05),concrete)
			rail.rotation.x = slope
			if z < 560:
				town._add_static_box(self, mid + Vector3(3.3 * side,-mid.y * 0.5 - 1.3,0), Vector3(0.65,mid.y + 2,1.4),concrete,false)
		var stripe = town._add_static_box(self, mid + Vector3.UP * 0.035,Vector3(0.14,0.02,4),paint,false)
		stripe.rotation.x = slope
		if z < 560:
			var slab = town._add_static_box(self,mid - Vector3.UP * 0.27,Vector3(7.7,0.46,a.distance_to(b)+0.1),concrete,false)
			slab.rotation.x = slope
	for side in [-1,1]:
		var sign_holder := Node3D.new()
		add_child(sign_holder)
		var sign := Label3D.new()
		sign.text = "ISLA LIBRE" if side == 1 else "PUERTO SOLÍS"
		sign.position = Vector3(4.9 * side, 2.4, 240)
		sign.rotation.y = PI if side == 1 else 0.0
		sign.font_size = 64
		sign.pixel_size = 0.005
		sign.outline_size = 8
		sign_holder.add_child(sign)
		town._add_static_box(sign_holder,sign.position - Vector3.UP * 1.2,Vector3(0.12,2.4,0.12),concrete)
		town._add_static_box(sign_holder,sign.position + Vector3(0,0,0.09 * side),Vector3(3,0.7,0.12),town._make_mat(Color("20554a")))
		if side == 1:
			_isla_sign = sign_holder
	_causeway_gate = town._add_static_box(self, Vector3(0.0, 0.9, 236.0), Vector3(8.2, 1.8, 0.35), town._make_mat(Color("#7a5c3c")))
	_sync_isla_gate()
	GameState.flag_changed.connect(func(f: String, _v: Variant):
		if f in ["isla_libre_unlocked", "mission_01_completed"]:
			_sync_isla_gate()
	)


func _sync_isla_gate() -> void:
	var unlocked := GameState.is_isla_libre_unlocked()
	if is_instance_valid(_isla_sign):
		_isla_sign.visible = unlocked
	if is_instance_valid(_causeway_gate):
		_causeway_gate.visible = not unlocked
		# _add_static_box creates an unnamed StaticBody3D; its generated
		# node name is not guaranteed to be "StaticBody3D".
		for child in _causeway_gate.get_children():
			if child is StaticBody3D:
				child.collision_layer = 0 if unlocked else 1
				child.collision_mask = 0 if unlocked else 1

# Keep collision and doors synchronous on restore. Instantiate each resident or
# animal once, ahead of the player's arrival, one rig per process frame.
var _waiting: Array[Dictionary] = []

func build_actor(point: Vector2, action: Callable) -> void:
	_waiting.append({"point":point, "spawn":action})

func _process(delta):
	_rescan -= delta
	if not build_queue.is_empty():
		build_queue.pop_front().call()
	_update_stream()

func _update_stream():
	var actor: Node3D = player.active_vehicle if is_instance_valid(player.active_vehicle) else player
	var p := _xz(actor.global_position)
	var c := _xz(mateo_car.global_position)
	# A diver below sea level is still inside the playable world. Keep
	# emergency recovery for missing water and falls below the seabed.
	if actor.global_position.z > 255 and actor.global_position.y < -2.0:
		var water := preload("res://scripts/world/water_volume.gd").at(get_tree(),actor.global_position)
		if water == null or actor.global_position.y < terrain.global_position.y + Geo.base_height(p) - 4.0:
			_recover_actor(actor)
			return
	if actor.global_position.z > END.y and Geo.is_land(p) and actor.global_position.y > 0:
		_safe = _ground(p, 1)
	if not _focus.is_finite() or terrain._key(p) != terrain._key(_focus) or terrain._key(c) != terrain._key(_parked):
		terrain.stream_at(p,c,true)
		_focus = p
		_parked = c
	if village == null and actor.global_position.z > 430:
		village = preload("res://scripts/world/village.gd").new()
		add_child(village)
		# Spread the approach over frames. Restore nearby interiors synchronously.
		deferred_build = actor.global_position.z < 500
		_build_landmarks(false)
		build_part(village.populate)
	if _rescan <= 0:
		_rescan = 0.45
		for i in range(_waiting.size()-1,-1,-1):
			if p.distance_squared_to(_waiting[i].point) <= 180.0 * 180.0:
				build_queue.append(_waiting[i].spawn)
				_waiting.remove_at(i)
		for npc in residents:
			npc.visible = npc.position.distance_squared_to(actor.position) < 10000
			npc.process_mode = Node.PROCESS_MODE_INHERIT if npc.visible else Node.PROCESS_MODE_DISABLED

func _recover_actor(actor: Node3D) -> void:
	actor.global_position = _safe
	if actor is VehicleBody3D:
		actor.linear_velocity = Vector3.ZERO
		actor.angular_velocity = Vector3.ZERO
	else:
		player.velocity = Vector3.ZERO
