extends Node3D
## Island additions use the same terrain sampling, NPC controller and E prompt.
const Decor = preload("res://scripts/world/station_outdoors.gd")
const CANONICAL_MODELS := {
	"Apple": "res://assets/kits/market/Apple.glb",
	"Banana": "res://assets/kits/market/Banana.glb",
	"Bread": "res://assets/kits/market/Bread.glb",
	"Orange": "res://assets/kits/market/Orange.glb",
	"Plate": "res://assets/kits/market/Plate.glb",
	"Bed_Single": "res://assets/kits/home/Bed_Single.glb",
	"Bookcase_Books": "res://assets/kits/home/Bookcase_Books.glb",
	"Carpet_1": "res://assets/kits/home/Carpet_1.glb",
	"Couch_Medium1": "res://assets/kits/home/Couch_Medium1.glb",
	"Desk": "res://assets/kits/home/Desk.glb",
	"Houseplant_1": "res://assets/kits/home/Houseplant_1.glb",
	"Table_RoundSmall": "res://assets/kits/home/Table_RoundSmall.glb",
}
var world
var doors: Array[Node3D] = []
var farm := Vector2(-611,-231)
var inside := false
var interior
var entry_point: Vector3
var previous_view: Array
var parcels := {}
var pets: Array[Node3D] = []

class Action extends Node3D:
	var title: String
	var use: Callable
	var actor
	var indoor := false
	var village
	func can_interact() -> bool:
		if indoor!=village.inside or actor.boarding or GameState.player_mode!=GameState.PlayerMode.ON_FOOT: return false
		var offset: Vector3 = global_position-actor.global_position
		if offset.length_squared()>4: return false
		if indoor and offset.length_squared()>0.01:
			var eye: Vector3 = actor.global_position+Vector3.UP*1.36
			var query := PhysicsRayQueryParameters3D.create(eye,global_position+Vector3.UP*1.36,1)
			if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return false
		return true
	func get_interaction_prompt() -> String:
		return "[E] "+title
	func interact(_player) -> void:
		if can_interact():
			use.call()
			actor.refresh_interaction_prompt()

func _ready() -> void:
	world = get_parent()

func action(parent: Node3D,pos: Vector3,label: String,callback: Callable) -> Action:
	var a := Action.new()
	a.title = label
	a.actor = world.player
	a.village = self
	a.indoor = inside
	a.use = callback
	a.position = pos
	parent.add_child(a)
	world.player.register_interactable(a)
	return a

static func model(parent: Node3D,id: String,pos: Vector3,factor: float,yaw := 0.0) -> Node3D:
	var path: String = CANONICAL_MODELS.get(id, "res://assets/village/"+id+".glb")
	var node: Node3D = load(path).instantiate()
	node.name = id
	node.scale = Vector3.ONE*factor
	node.rotation.y = yaw
	node.position = pos
	parent.add_child(node,true)
	return node

func landmark(id: String, offset: Vector2, factor: float, size: Vector3) -> Node3D:
	var point: Vector3 = world._ground(farm+offset)
	var prop := model(self,id,point,factor)
	var body := StaticBody3D.new()
	add_child(body)
	body.position = point
	var shape := BoxShape3D.new()
	shape.size = size
	world._collision(body,shape,Vector3.UP*size.y*0.5)
	return prop

func populate() -> void:
	var barn := landmark("Barn",Vector2(16,13),1.2,Vector3(8.6,5,9))
	door(barn,Vector3(0,0,4.65),"barn")
	landmark("Silo",Vector2(24,12),1,Vector3(3.4,8,3.4))
	landmark("Windmill",Vector2(30,20),1,Vector3(2,9,2))
	landmark("WaterTower",Vector2(9,23),1,Vector3(2.5,8,2.5))
	landmark("Well",Vector2(6,11),1,Vector3(1.2,1,1.2))
	landmark("ChickenCoop",Vector2(24,23),1.3,Vector3(3,2,2.4))
	for i in 6:
		landmark("Fence",Vector2(5+i*5.86,39),1,Vector3(5.86,1,0.15))
	for x in 5:
		for z in 8:
			var plot := farm+Vector2(32+x*1.22,9+z*1.1)
			var ground: Vector3 = world._ground(plot)
			Decor.part(self,ground,Vector3(0.92,0.14,1.17),Color("#64432d"))
			model(self,"Pumpkin",ground+Vector3.UP*0.07,0.17+0.025*((x+z)%4),x+z)
	for mesh in find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end = 180
	for i in 10:
		animal(["Cow","Horse","Donkey"][i%3],farm+Vector2(5+6*(i%5),29+5*floori(i/5.0)))
	for point in [Vector2(-301,-471),Vector2(319,-471),Vector2(-611,-231)]:
		for i in 3: animal("Deer",point+Vector2(24+i*3,47))
	for point in [Vector2(12,98),Vector2(629,198),Vector2(-605,196),farm+Vector2(8,8)]:
		animal("ShibaInu" if point.x in [12.0,-605.0] else "Husky",point)
		for i in 3: animal("crow",point+Vector2(i,1))
	for stop in world.catalog.pois:
		var place: Vector2 = world.catalog.point(stop,true)
		if stop.category=="nature": continue
		for i in (7 if stop.id=="island_station" else 4):
			var origin := place+Vector2(4+i*2.2,8+float(i%2)*2.4)
			if stop.id=="island_farm": origin = farm+Vector2(3+i*2.5,5)
			world.build_actor(origin,new_neighbor.bind(origin,i,stop.id))

func animal(species: String, point: Vector2) -> void:
	world.build_actor(point,_spawn_animal.bind(species,point))

func _spawn_animal(species: String, point: Vector2) -> void:
	var a = preload("res://scripts/world/station_animal.gd").new()
	a.kind = species
	a.spot = point
	a.roost = point+Vector2(2,1)
	world.add_child(a)
	a.build(Decor.part)
	if species in ["ShibaInu","Husky"]:
		pets.append(a)
		action(a,Vector3.ZERO,"Pet dog",a.pet)

func new_neighbor(point: Vector2,index: int,stop: String) -> void:
	var npc = preload("res://scripts/npc/ambient_npc.gd").new()
	var job: String = ["Worker","Casual","Formal","Farmer"][index%4]
	var id := "neighbor_"+stop+"_"+str(index)
	npc.name = id
	npc.display_name = ["Dani","Marta","Isabel","Andrés","Paco","Rita","Ana"][index]
	npc.npc_id = id
	npc.position = world._ground(point)
	world.add_child(npc)
	var actor = world.Rig.new()
	actor.character_id = id
	actor.model_path = "res://assets/village/"+job+".glb"
	npc.add_child(actor)
	npc.rig = actor
	npc.pastime = "local"
	npc.start_day(world.player,Vector3(-1.4,0,-3.5))
	world.player.register_interactable(npc)
	actor.add_child(preload("res://scripts/character/daily_gestures.gd").new())
	actor.get_child(-1).name = "Gestures"
	world.residents.append(npc)
	npc.hide()
	npc.process_mode = Node.PROCESS_MODE_DISABLED

func door(parent: Node3D,pos: Vector3,type: String) -> void:
	var a := action(parent,pos,"Enter "+type,Callable())
	doors.append(a)
	a.use = enter.bind(a,type)

func enter(a: Node3D,type: String) -> void:
	if inside or world.player._active_anchor: return
	world.hud._end_exchange()
	world.hud.end_overheard()
	if world.has_node("Practice"): world.get_node("Practice").stop()
	if world.street and world.street.enabled: world.street.enable(false)
	if world.serving: world.serving.cancel()
	entry_point = world.player.position
	previous_view = world.player.view_state()
	inside = true
	interior = preload("res://scripts/world/home_interior.gd").new()
	add_child(interior)
	interior.position = Vector3(a.global_position.x,140,a.global_position.z)
	var key := a.get_instance_id()
	if not parcels.has(key): parcels[key] = {}
	interior.build(self,type,parcels[key])
	world.player.position = interior.position+Vector3(0,0.07,3.6)
	world.player.velocity = Vector3.ZERO
	world.player.restore_view([0.0,-0.15,true])
	AudioManager.play_sfx("res://assets/audio/sfx/wood_door_open.wav",false,-10)

func leave() -> void:
	if not inside: return
	world.hud._end_exchange()
	inside = false
	world.sound_tick = 0.0
	for item in world.player._interactables.duplicate():
		if is_instance_valid(item) and interior.is_ancestor_of(item): world.player._interactables.erase(item)
	interior.queue_free()
	interior = null
	world.player.position = entry_point
	world.player.velocity = Vector3.ZERO
	world.player.restore_view(previous_view)
	AudioManager.play_sfx("res://assets/audio/sfx/wood_door_close.wav",false,-11)
