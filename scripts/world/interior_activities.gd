extends Node
## Chapter-owned interactions. No input polling while the director owns the actors.
const Door := preload("res://scripts/world/hinged_door.gd")
const Anchor := preload("res://scripts/world/interaction_anchor.gd")

class Station extends Node3D:
	var activities
	var key: String
	var caption: String
	func get_interaction_prompt() -> String:
		if activities.shutters.has(key):
			return "[E] Close louvers" if activities.state.get(key,false) else "[E] Open louvers"
		if key == "glasses":
			return "[E] Wardrobe · Put away glasses" if activities.state.get(key,false) else "[E] Wardrobe · Wear glasses"
		return "[E] "+caption
	func can_interact() -> bool:
		if key.begins_with("eat"):
			return activities.state.get(key,false)
		if key.begins_with("cook"):
			return not activities.state.get(key.replace("cook","eat"),false)
		return true
	func interact(_actor: Node3D) -> void:
		activities.use(self)

var game
var world
var state := {}
var doors := {}
var shutters := {}
var food := {}
var routine_time := 0.0
var routine_step := -1
var message: Label
var message_time := 0.0

func install(chapter: Node) -> void:
	game = chapter
	world = game._mission_scene
	state = game.saved_chapter.get("interiors",{}).duplicate()
	shutters.merge(world.story_rooms.shutters)
	shutters.merge(game.sets.rooms.shutters)
	message = Label.new()
	game.hud.add_child(message)
	message.set_anchors_preset(Control.PRESET_CENTER)
	message.position = Vector2(-300,62)
	message.size = Vector2(600,65)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_color_override("font_outline_color",Color("202623"))
	message.add_theme_constant_override("outline_size",5)
	message.hide()
	for key in shutters:
		station(key,shutters[key].position+Vector3(0.55,0,0),"")
	door("ClinicDoor",Vector3(69.2,0.1,4),1.6,-90)
	door("MateoDoor",Vector3(11.2,0.1,112.5),1.6,90)
	door("GuestDoor",Vector3(13.95,0.1,117.5),1.6,-175,180)
	door("WashDoor",Vector3(14.4,0.1,115.8),1.5,90)
	door("HomeBath",Vector3(41.5,0.1,0.55),1.5,90,-90)
	doors.home = game.sets.door
	game.sets.door.open_angle_deg = 90
	game.sets.door.changed = _door_changed.bind("home")
	game.sets.door.set_meta("indoor",true)
	game.player.register_interactable(game.sets.door)
	world.get_node("LivingRoomSofaAnchor").set_meta("indoor",true)
	anchor("Reading sofa",Vector3(9.7,0.1,120.72),Vector3(0,0,-1.1))
	anchor("Waiting room",Vector3(73,0.1,3.1),Vector3(0,0,-1.15))
	anchor("Wilhelm’s bed",Vector3(39.4,0.1,-1.6),Vector3(0,0,1.57),true)
	anchor("Guest bed",Vector3(14,0.1,119),Vector3(-1.35,0,0),true)
	station("glasses",Vector3(38.85,1,-3.12),"")
	station("wash_home",Vector3(43.8,1,0.38),"Wash hands")
	station("wash_guest",Vector3(15.7,1,113.8),"Wash hands")
	station("read",Vector3(67.34,1,2.7),"Read clinic hours")
	station("book",Vector3(36.72,1,2.2),"Read a page")
	station("cook_home",Vector3(29.8,1,-2.38),"Toast bread and slice fruit")
	station("cook_guest",Vector3(9,1,113.65),"Toast bread and slice fruit")
	meal("eat_home",Vector3(30.2,0.82,1.2))
	meal("eat_guest",Vector3(10,0.86,118))
	game.player.story_priority = _reserved
	apply_state()

func _reserved() -> bool:
	if not game.replay_state.is_empty() or CinematicDirector.is_playing:
		return true
	if game.stage == "complete":
		return false
	if not game.TASKS.has(game.stage):
		return true
	return game.stage not in ["street","rooms","hall","bedroom","exit","beach","road","return"] and game._near(2.1)

func station(key: String, pos: Vector3, caption: String) -> void:
	var item := Station.new()
	item.name = key
	item.activities = self
	item.key = key
	item.caption = caption
	register(item,pos)

func register(item: Node3D, pos: Vector3) -> void:
	item.position = pos
	item.set_meta("indoor",true)
	world.add_child(item)
	game.player.register_interactable(item)

func meal(key: String, pos: Vector3) -> void:
	station(key,pos,"Eat toast and fruit")
	var plate := Node3D.new()
	world.add_child(plate)
	plate.position = pos
	food[key] = plate
	for item in ["Plate","Bread","Orange"]:
		var offset := Vector3.ZERO if item=="Plate" else Vector3(0.09 if item=="Bread" else -0.1,0.055,0)
		world._add_prop(plate,"res://assets/kits/market/"+item+".glb",offset,0,0.18)

func anchor(title: String, pos: Vector3, exit: Vector3, bed := false) -> void:
	var seat := Anchor.new()
	seat.prompt_label = title
	seat.anchor_kind = Anchor.AnchorKind.BED if bed else Anchor.AnchorKind.SOFA
	seat.heals_on_rest = bed
	seat.rotation.y = PI if bed else 0
	seat.sit_offset = Vector3(0,0.59,-0.85) if bed else Vector3(0,0,-0.28)
	seat.exit_offset = -exit if bed else exit
	register(seat,pos)

func door(key: String, hinge: Vector3, width: float, angle: float, yaw := 0.0) -> void:
	var leaf := Door.new()
	leaf.name = key
	leaf.width = width-0.04
	leaf.rotation_degrees.y = yaw
	leaf.open_angle_deg = angle
	leaf.changed = _door_changed.bind(key)
	register(leaf,hinge)
	doors[key] = leaf
	leaf.restore(state.get(key,true))

func _door_changed(key: String) -> void:
	state[key] = doors[key].is_open
	if game.TASKS.has(game.stage) or game.stage == "complete":
		game._save_stage()

func apply_state() -> void:
	for key in shutters:
		for slat in shutters[key].get_children():
			slat.rotation_degrees.x = 72 if state.get(key,false) else 0
	for key in food:
		food[key].visible = state.get(key,false)
	GameState.set_flag("wilhelm_glasses_equipped", state.get("glasses",false))
	world.wilhelm_rig.set_glasses_visible(state.get("glasses",false))

func use(item: Station) -> void:
	var key := item.key
	var text := ""
	if shutters.has(key):
		state[key] = not state.get(key,false)
		AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-10)
	elif key == "glasses":
		state.glasses = not state.get(key,false)
		text = "Glasses on" if state.glasses else "Glasses put away"
	elif key.begins_with("wash"):
		text = "Washed hands"
		var spout := Vector3(44.47,1.04,0.38) if key=="wash_home" else item.position+Vector3(0.72,0.14,0)
		var water: Node3D = world._add_static_box(world,spout,Vector3(0.03,0.24,0.03),world._make_mat(Color("79d3dc")),false)
		get_tree().create_timer(1.3).timeout.connect(water.queue_free)
	elif key.begins_with("cook"):
		state[key.replace("cook","eat")] = true
		text = "Toast and fruit are ready at the table."
	elif key.begins_with("eat"):
		state[key] = false
		HealthSystem.recover_stamina(30,1)
		text = "Finished the meal."
	elif key == "read":
		text = "Dra. Elena Ruiz   ·   Consultas\nLunes a viernes, 9 a.m. – 5 p.m."
	else:
		var pages := ["By dawn the boats had slipped beyond the reef.","On the quay, a boy waited with a coil of rope."]
		var page := int(state.get("page",0))%pages.size()
		text = pages[page]
		state.page = float((page+1)%pages.size())
	message.text = text
	message_time = 3.5
	world.wilhelm_rig.play_animation("Interact")
	apply_state()
	game._save_stage()

func _process(delta: float) -> void:
	var active: bool = GameState.player_mode == GameState.PlayerMode.ON_FOOT and not CinematicDirector.is_playing and game.replay_state.is_empty()
	message_time = maxf(0,message_time-delta) if active else 0.0
	message.visible = message_time>0 and not game.hud.navigation.expanded
	if not active:
		routine_step = -1
		return
	routine_time += delta
	var step := int(routine_time/4.0)%2
	if step == routine_step:
		return
	routine_step = step
	if game.stage in ["clinic","exit","complete"]:
		game._place(game.E,Vector3(67.1,0.1,-1.95),0 if step==0 else -45)
		game.actors[game.E].play_animation("Interact" if step==0 else "Idle")
	if game.stage in ["spare","complete"]:
		game._place(game.M,Vector3(8.25,0.1,114.35),0 if step==0 else 155)
		game.actors[game.M].play_animation("Interact" if step==0 else "Idle")
