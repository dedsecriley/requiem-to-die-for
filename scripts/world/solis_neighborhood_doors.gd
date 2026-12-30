extends Node3D
## Walkable furnished household interiors (fridge, stove/soup, AC, plumbing, shower,
## toilet, 4-stage kitchen fire + F extinguisher, 2h rest) for Puerto Solís neighborhood
## residences — leaving Wilhelm's canonical story bungalow, clinic, and workshop untouched.
const Village := preload("res://scripts/world/village.gd")
const HomeInterior := preload("res://scripts/world/home_interior.gd")

var world: Node
var player: CharacterBody3D
var hud: CanvasLayer
var inside := false
var interior: Node3D = null
var entry_point := Vector3.ZERO
var previous_view: Array = []
var parcels := {}
var doors: Array[Node3D] = []
var supplies := {"bite": 3, "sip": 3, "medicine": 1}


class SolisDoorAction extends Node3D:
	var title: String
	var use: Callable
	var actor: CharacterBody3D
	var indoor := false
	var host
	func can_interact() -> bool:
		if indoor != host.inside or actor.boarding or GameState.player_mode != GameState.PlayerMode.ON_FOOT:
			return false
		if CinematicDirector.is_playing:
			return false
		var offset: Vector3 = global_position - actor.global_position
		if offset.length_squared() > 4.5:
			return false
		return true
	func get_interaction_prompt() -> String:
		return "[E] " + title
	func interact(_player) -> void:
		if can_interact():
			use.call()
			actor.refresh_interaction_prompt()


func setup(mission_world: Node3D, hud_node: CanvasLayer) -> void:
	name = "SolisNeighborhoodDoors"
	world = mission_world
	player = mission_world.player
	hud = hud_node


func _ready() -> void:
	if not is_instance_valid(player):
		return
	# Adjacent Puerto Solís neighborhood residences (clear of Wilhelm's house, clinic, and workshop)
	var sites := [
		[Vector3(36.0, 0.0, 74.0), "home"],
		[Vector3(36.0, 0.0, 96.0), "home"],
		[Vector3(36.0, 0.0, 118.0), "lodge"],
	]
	for s in sites:
		var a := action(self, s[0], "Enter neighborhood " + s[1], Callable())
		a.use = enter.bind(a, s[1])
		doors.append(a)


func action(parent: Node3D, pos: Vector3, label: String, callback: Callable) -> SolisDoorAction:
	var a := SolisDoorAction.new()
	a.title = label
	a.actor = player
	a.host = self
	a.indoor = inside
	a.use = callback
	a.position = pos
	parent.add_child(a)
	player.register_interactable(a)
	return a


static func model(parent: Node3D, id: String, pos: Vector3, factor: float, yaw := 0.0) -> Node3D:
	return Village.model(parent, id, pos, factor, yaw)


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	mi.add_child(sb)


func _collision(body: Node3D, shape: Shape3D, offset: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = offset
	body.add_child(cs)


func enter(a: Node3D, type: String) -> void:
	if inside or player._active_anchor:
		return
	if is_instance_valid(hud):
		hud._end_exchange()
	entry_point = player.global_position
	previous_view = player.view_state()
	inside = true
	# Share supplies with SolisDailyLife if present
	var host_root: Node = get_parent() if is_instance_valid(get_parent()) else get_tree().current_scene
	var daily: Node = host_root.get_node_or_null("SolisDailyLife") if is_instance_valid(host_root) else null
	if daily and daily.get("supplies") != null:
		supplies = daily.get("supplies")
	interior = HomeInterior.new()
	add_child(interior)
	interior.position = Vector3(a.global_position.x, 140.0, a.global_position.z)
	var key := a.get_instance_id()
	if not parcels.has(key):
		parcels[key] = {}
	# Provide self as both district and world adapter for home_interior.gd
	var saved_world := world
	world = self
	interior.build(self, type, parcels[key])
	world = saved_world
	player.global_position = interior.position + Vector3(0.0, 0.07, 3.6)
	player.velocity = Vector3.ZERO
	player.restore_view([0.0, -0.15, true])
	AudioManager.play_sfx("res://assets/audio/sfx/wood_door_open.wav", false, -10.0)


func leave() -> void:
	if not inside:
		return
	if is_instance_valid(hud):
		hud._end_exchange()
	inside = false
	for item in player._interactables.duplicate():
		if is_instance_valid(item) and is_instance_valid(interior) and interior.is_ancestor_of(item):
			player._interactables.erase(item)
	if is_instance_valid(interior):
		interior.queue_free()
		interior = null
	player.global_position = entry_point
	player.velocity = Vector3.ZERO
	player.restore_view(previous_view)
	AudioManager.play_sfx("res://assets/audio/sfx/wood_door_close.wav", false, -11.0)
