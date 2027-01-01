extends Node3D
## Active 1976 Inter-Island Bus & Coastal Train Transit between Puerto Solís and Isla Libre.
## Strictly hidden and non-interactable until Mission 1 is completed (GameState.is_isla_libre_unlocked()).

var mission_world: Node3D
var player: CharacterBody3D
var hud: CanvasLayer
var bus_node: Node3D
var train_node: Node3D
var rail_root: Node3D
var stops: Array[Node3D] = []
var _unlocked := false
class TransitBoardAction extends Node3D:
	var host: Node3D
	var mode_kind: String
	var index: int
	func can_interact() -> bool:
		return GameState.is_isla_libre_unlocked() and GameState.player_mode==GameState.PlayerMode.ON_FOOT and not CinematicDirector.is_playing and not GameState.combat_authorized and global_position.distance_squared_to(host.player.global_position)<=9.0
	func get_interaction_prompt() -> String:
		return "[E] %s · Tickets and departures" % mode_kind.capitalize()
	func interact(_p) -> void:
		if can_interact():
			host.board_transit(mode_kind,index)


func setup(world_node: Node3D, hud_node: CanvasLayer) -> void:
	name = "InterIslandTransit"
	mission_world = world_node
	player = world_node.player if is_instance_valid(world_node) else null
	hud = hud_node


func _ready() -> void:
	_build_rail_and_platforms()
	bus_node = Cabin.new()
	add_child(bus_node)
	bus_node.build(false)
	train_node = Cabin.new()
	add_child(train_node)
	train_node.build(true)
	_build_stops()
	GameState.flag_changed.connect(_on_flag_changed)
	_sync_unlock_state()


func _on_flag_changed(flag_name: String, _val: Variant) -> void:
	if flag_name in ["isla_libre_unlocked", "mission_01_completed"]:
		_sync_unlock_state()


func _sync_unlock_state() -> void:
	_unlocked = GameState.is_isla_libre_unlocked()
	visible = _unlocked
	set_physics_process(_unlocked)
	for kind in ["bus","train"]:
		var coach := bus_node if kind=="bus" else train_node
		coach.set_service_active(false)
		coach.visible = false
		if _unlocked:
			_scheduled(kind,0.0,true)
	for body in platforms:
		body.collision_layer = 1 if _unlocked else 0


func _box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, roughness := 0.75, metallic := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = roughness
	mat.metallic = metallic
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


const Cabin := preload("res://scripts/world/transit_cabin.gd")
const NAMES := ["Puerto Solís","Mirador","Isla Libre"]
const DWELL := 6.0
var platforms: Array[StaticBody3D] = []
var vehicle: Node3D
var denied := false
var selected := ""
var origin := 0
var destination := -1
var direction := 1
var segment := 0
var elapsed := 0.0
var dwell := 0.0
var riding := false
var paused_trip := false
var previous_mouse := 0
var previous_layer := 0
var previous_mask := 0
var travel_cam: Camera3D
var look := 0.0
var tilt := 0.0
var panel: Label
var staff_time := 0.0
var phase := {"train":8.0,"bus":14.0}
var island_height := 0.0
const RAIL_BATCH_METRES := 100.0
var _rail_batches := {}
var rail_segment_count := 0
var rail_batch_count := 0

func _z(kind: String, index: int) -> float:
	return (18.0 if kind=="train" else 4.5) if index==0 else (219.0 if index==1 else 788.0)

func _height(z: float) -> float:
	return lerpf(0.0,island_height,smoothstep(235,788,z))

func _track(z: float) -> Vector3:
	# Swing west of Navarro's market, then rejoin the causeway.
	var offset := 11.0*(smoothstep(19,66,z)-smoothstep(159,216,z))
	return Vector3(-12.5-offset,_height(z)+0.16,z)

func _build_rail_and_platforms() -> void:
	rail_root = Node3D.new()
	rail_root.name = "CoastalRailLine"
	add_child(rail_root)
	island_height = preload("res://scripts/world/island_geography.gd").base_height(Vector2(0,-620))-1.0
	var ties := MultiMesh.new()
	ties.transform_format = MultiMesh.TRANSFORM_3D
	var timber := BoxMesh.new()
	timber.size = Vector3(2.46,0.1,0.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("594635")
	timber.material = mat
	ties.mesh = timber
	ties.instance_count = 1000
	var sleepers := MultiMeshInstance3D.new()
	sleepers.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sleepers.multimesh = ties
	for i in 1000:
		var z := 5.0+0.8*i
		ties.set_instance_transform(i,Transform3D(Basis.looking_at(_track(z+0.2)-_track(z)),_track(z)-Vector3.UP*0.15))
	rail_root.add_child(sleepers)
	var z := 5.0
	while z < 805:
		var next := minf(805,z+(4.0 if z<220 else 20.0))
		var a := _track(z)
		var b := _track(next)
		var basis := Basis.looking_at(b-a)
		for side in [-1,0,1]:
			var size := Vector3(3.2,0.32,a.distance_to(b)+0.03) if side==0 else Vector3(0.10,0.11,a.distance_to(b)+0.025)
			var p: Vector3 = (a+b)*0.5+basis.x*side*0.72-Vector3.UP*(0.36 if side==0 else 0.055)
			_rail_piece(p,size,basis,"bed" if side==0 else "rail")
		if z>220:
			_rail_piece(a-Vector3.UP*5.52,Vector3(1.1,10,1.2),Basis.IDENTITY,"pier")
		z = next
	_flush_rail_batches()
	for i in 3:
		var p := _track(_z("train",i))
		var platform := _box(rail_root,p+Vector3(-3.35,0.13,0),Vector3(3.5,0.4,17),Color("bcb09b"))
		_support(platform)
		for end in [-1,1]:
			var ramp := _box(rail_root,p+Vector3(-3.35,-0.01,end*9.75),Vector3(3.5,0.18,2.56),Color("bcb09b"))
			ramp.rotation.x = end*0.194
			_support(ramp)
		_box(rail_root,p+Vector3(-1.8,0.345,0),Vector3(0.17,0.03,17),Color("e8be57"))
		_box(rail_root,p+Vector3(-3.4,3.34,0),Vector3(3.7,0.18,14),Color("255754"))
		for dz in [-6,0,6]:
			_box(rail_root,p+Vector3(-4.6,1.83,dz),Vector3(0.15,3,0.16),Color("595248"))
			_box(rail_root,p+Vector3(-3.3,3.19,dz),Vector3(1.1,0.12,0.2),Color("fff2bf"))
		_box(rail_root,p+Vector3(-4.0,0.76,3),Vector3(0.52,0.16,3.0),Color("67442a"))
		for dz in [2,4]:
			_box(rail_root,p+Vector3(-4,0.53,dz),Vector3(0.33,0.4,0.16),Color("494438"))
		_sign(p+Vector3(-3.4,2.65,0),"FERROCARRIL COSTERO   /   "+NAMES[i].to_upper())
		if i!=2:
			continue
		var bus := Vector3(-4.5,_height(_z("bus",i)),_z("bus",i))
		_box(rail_root,bus+Vector3.LEFT*0.55+Vector3.UP*1.25,Vector3(0.08,2.5,0.08),Color("3f4948"))
		_sign(bus+Vector3(-0.55,2.32,0),"BUS   /   "+NAMES[i].to_upper())

# These are visual-only static boxes, never platform colliders. Batch by
# material and 100m length to reduce submissions while retaining culling.
func _rail_piece(pos: Vector3, size: Vector3, basis: Basis, kind: String) -> void:
	var key := "%s/%d" % [kind, floori(pos.z/RAIL_BATCH_METRES)]
	if not _rail_batches.has(key):
		_rail_batches[key] = {"kind":kind,"transforms":[]}
	_rail_batches[key].transforms.append(Transform3D(basis.scaled_local(size),pos))
	rail_segment_count += 1

func _flush_rail_batches() -> void:
	for batch in _rail_batches.values():
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		var mat := StandardMaterial3D.new()
		match batch.kind:
			"bed": mat.albedo_color = Color("756e61")
			"rail": mat.albedo_color = Color("696969")
			"pier": mat.albedo_color = Color("8a8272")
		mat.roughness = 0.75 if batch.kind=="pier" else 0.48
		mat.metallic = 0.0 if batch.kind=="pier" else 0.5
		mesh.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = batch.transforms.size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batch.transforms[i])
		var group := MultiMeshInstance3D.new()
		group.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		group.multimesh = mm
		rail_root.add_child(group)
		rail_batch_count += 1
	_rail_batches.clear()


func _support(item: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	item.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = item.mesh.size
	collision.shape = shape
	body.add_child(collision)
	platforms.append(body)

func _sign(pos: Vector3, title: String) -> void:
	_box(rail_root,pos,Vector3(0.09,0.55,4.4),Color("173e41"))
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 36
	sign.pixel_size = 0.005
	sign.position = pos+Vector3.RIGHT*0.06
	sign.rotation.y = PI/2
	sign.modulate = Color("ffedbf")
	rail_root.add_child(sign)

func _build_stops() -> void:
	for i in 3:
		for kind in ["train","bus"]:
			if kind=="bus" and i<2:
				continue
			var st := TransitBoardAction.new()
			st.name = ["SolisTrainStop","MiradorTrainStop","IslaTrainStop"][i] if kind=="train" else "IslaBusStop"
			st.host = self
			st.mode_kind = kind
			st.index = i
			st.position = _platform(kind,i)
			add_child(st)
			stops.append(st)
			player.register_interactable(st)
	panel = Label.new()
	hud.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -335
	panel.offset_right = 335
	panel.offset_top = -147
	panel.offset_bottom = -34
	panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color("102829ed")
	style.border_width_top = 2
	style.border_color = Color("d9ab65")
	panel.add_theme_stylebox_override("normal",style)
	panel.add_theme_color_override("font_color",Color("ffebc3"))
	panel.add_theme_font_size_override("font_size",18)
	panel.hide()

func _platform(kind: String,i: int) -> Vector3:
	var z := _z(kind,i)
	return Vector3(-15.1 if kind=="train" else -4.5,_height(z)+(0.5 if kind=="train" else 0.12),z)

func _duration(kind: String, a: int,b: int) -> float:
	return absf(_z(kind,b)-_z(kind,a))/(17.0 if kind=="train" else 12.0)+5.0

func _fare(kind: String,a: int,b: int) -> int:
	return 5*ceili(absf(_z(kind,b)-_z(kind,a))/(65.0 if kind=="train" else 90.0))

func _motion(kind: String,a: int,b: int,t: float) -> float:
	# Five seconds of constant acceleration, cruise, then matching braking.
	var total := _duration(kind,a,b)
	var u := clampf(t,0,total)
	var travel := minf(u,total-u)
	var d := (travel*travel/10.0 if travel<5 else travel-2.5)/(total-5.0)
	return lerpf(_z(kind,a),_z(kind,b),d if u<=total/2 else 1.0-d)

func _service_pose(kind: String,z: float,dir: int) -> Transform3D:
	var p := _track(z) if kind=="train" else Vector3(-1.85*dir,_height(z)+0.06,z)
	var ahead := _track(z+dir) if kind=="train" else Vector3(p.x,_height(z+dir)+0.06,z+dir)
	return Transform3D(Basis.looking_at(ahead-p),p)

func _place_service(kind: String,z: float,dir: int,seek := false) -> bool:
	var node := train_node if kind=="train" else bus_node
	var pose := _service_pose(kind,z,dir)
	var excluded: Array[RID] = []
	if riding and kind==selected:
		excluded.append(player.get_rid())
	if not node.clear_to(global_transform * pose,excluded,seek or node.hull.collision_layer==0):
		return false
	if node.hull.collision_layer==0:
		node.set_service_active(true)
		node.visible = true
	var distance: float = node.position.distance_to(pose.origin)
	# Timetable seeks can reposition a service; the visible rotation is
	# modulo one turn rather than accumulated unbounded angles.
	node.roll_wheels(distance)
	node.transform = pose
	return true

func _departures(kind: String) -> Array:
	var times := []
	var t := 0.0
	for i in [0,1,2,1]:
		var dir := 1 if times.size()<2 else -1
		times.append([i,dir,t])
		t += DWELL+_duration(kind,i,i+dir)
	times.append([0,1,t])
	return times

func _scheduled(kind: String,delta: float,seek := false) -> void:
	var times := _departures(kind)
	var upcoming := fposmod(phase[kind]+delta,times[-1][2])
	for i in 4:
		if upcoming<times[i+1][2]:
			var a: int = times[i][0]
			var dir: int = times[i][1]
			var local_time: float = upcoming-times[i][2]
			if not _place_service(kind,_motion(kind,a,a+dir,local_time-DWELL),dir,seek):
				return
			phase[kind] = upcoming
			var coach := train_node if kind=="train" else bus_node
			coach.slide(smoothstep(0,0.65,minf(local_time,DWELL-local_time)))
			break

func _wait_for(to: int) -> float:
	var times := _departures(selected)
	for row in times:
		if row[0]==origin and row[1]==signi(to-origin):
			var diff: float = row[2]-phase[selected]
			return 0.0 if diff>=-DWELL and diff<=0 else fposmod(diff,times[-1][2])
	return 0

func board_transit(kind: String, index: int) -> void:
	if not _unlocked or selected!="" or GameState.player_mode!=GameState.PlayerMode.ON_FOOT or CinematicDirector.is_playing or GameState.combat_authorized or CinematicDirector.is_previewing() or player.swimming or player._active_anchor or is_instance_valid(player.climbing_route):
		return
	if index<0 or index>2 or kind not in ["train","bus"] or player.global_position.distance_to(_platform(kind,index))>3.5:
		return
	denied = false
	selected = kind
	origin = index
	previous_mouse = Input.mouse_mode
	GameState.set_mode(GameState.PlayerMode.CINEMATIC)
	panel.show()
	_menu()

func _menu() -> void:
	panel.text = "%s    /    %s     ·     $%.2f     ·     Esc  Cancel" % [selected.to_upper(),NAMES[origin],GameState.wallet_cents()/100.0]
	var key := 1
	for i in 3:
		if i!=origin:
			panel.text += "\n[%d]  %s    $%.2f    ·    departs in %ds" % [key,NAMES[i],_fare(selected,origin,i)/100.0,ceili(_wait_for(i)+DWELL)]
			key += 1

func _buy(to: int) -> bool:
	if selected=="" or riding or to==origin or to<0 or to>2:
		return false
	var coach := train_node if selected=="train" else bus_node
	var pose := _service_pose(selected,_z(selected,origin),signi(to-origin))
	var no_exclusions: Array[RID] = []
	if not coach.clear_to(global_transform * pose,no_exclusions,true):
		denied = true
		panel.text = "Stop obstructed.   [Esc] Cancel and try again"
		return false
	var old_wallet: Dictionary = GameState.get_flag("personal_wallet", {"balance":1800,"paid":{}}).duplicate(true)
	var old_serial := int(GameState.get_flag("coastal_ticket",0))
	var serial := old_serial+1
	if not GameState.pay_once("coastal_%d"%serial,_fare(selected,origin,to)):
		denied = true
		panel.text = "Not enough cash for this fare.   [Esc]  Cancel"
		return false
	GameState.set_flag("coastal_ticket",serial)
	var scene := get_parent()
	# Persist the fare and a safe platform before hiding the player. On an
	# interrupted trip the passenger resumes on foot, not inside a moving coach.
	if scene.get("stage") == "complete" and not scene._save_stage(_platform(selected, origin)):
		GameState.set_flag("personal_wallet", old_wallet)
		GameState.set_flag("coastal_ticket", old_serial)
		denied = true
		panel.text = "Ticket could not be saved. No fare charged.   [Esc] Cancel"
		return false
	destination = to
	direction = signi(to-origin)
	segment = origin
	var wait := _wait_for(to)
	_scheduled(selected,wait,true)
	TimeWeatherManager.advance_time(wait*TimeWeatherManager.time_scale_hours_per_sec)
	vehicle = train_node if selected=="train" else bus_node
	_place_service(selected,_z(selected,origin),direction,true)
	vehicle.occupy()
	vehicle.reset_physics_interpolation()
	riding = true
	elapsed = 0
	dwell = DWELL
	staff_time = 0
	previous_layer = player.collision_layer
	previous_mask = player.collision_mask
	player.collision_layer = 0
	player.collision_mask = 0
	player.hide()
	player.velocity = Vector3.ZERO
	travel_cam = Camera3D.new()
	vehicle.add_child(travel_cam)
	travel_cam.fov = 76
	travel_cam.near = 0.045
	travel_cam.position = Vector3(-0.85 if selected=="train" else -0.71,vehicle.floor_y+1.27,-vehicle.half+2.25+2.32)
	travel_cam.current = true
	look = 0.45
	tilt = -0.06
	AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-6)
	_ride(0)
	return true

func _input(event: InputEvent) -> void:
	if selected=="":
		return
	if event is InputEventMouseMotion and riding and not paused_trip:
		look = clampf(look-event.relative.x*0.004,-1.75,1.75)
		tilt = clampf(tilt-event.relative.y*0.003,-0.7,0.55)
	elif event is InputEventKey and event.pressed and not event.echo:
		if not riding:
			if event.keycode==KEY_ESCAPE:
				_finish(origin)
			elif event.keycode in [KEY_1,KEY_2]:
				var options := [0,1,2]
				options.erase(origin)
				_buy(options[event.keycode-KEY_1])
		elif event.keycode==KEY_ESCAPE:
			paused_trip = not paused_trip
			panel.text = "Journey paused   ·   [Esc] Resume"
		elif not paused_trip and event.keycode==KEY_E and dwell>0 and segment!=origin:
			_finish(segment)
	get_viewport().set_input_as_handled()

func _ride(dt: float) -> void:
	if dwell>0:
		var spent := minf(dt,dwell)
		dwell -= spent
		dt -= spent
	var next_stop := segment+direction
	var next_z := _motion(selected,segment,next_stop,elapsed+dt)
	if not _place_service(selected,next_z,direction):
		panel.text = "Waiting for the route to clear   ·   Esc pauses"
		return
	elapsed += dt
	staff_time += dt
	vehicle.perform(staff_time)
	vehicle.slide(smoothstep(0,0.65,dwell))
	var stop := segment+direction
	var duration := _duration(selected,segment,stop)
	if elapsed>=duration:
		segment = stop
		if segment==destination:
			_finish(segment)
			return
		dwell = DWELL
		elapsed = 0
		var scene := get_parent()
		if scene.get("stage") == "complete":
			scene._save_stage(_platform(selected, segment))
		stop = segment+direction
		duration = _duration(selected,segment,stop)
	var z := _motion(selected,segment,stop,elapsed)
	player.global_position = vehicle.global_position+Vector3.UP*vehicle.floor_y
	travel_cam.rotation = Vector3(tilt,look,0)
	var status := "Next · %s    %d m    ·    %ds" % [NAMES[stop],ceili(absf(z-_z(selected,stop))),ceili(duration-elapsed)]
	if dwell>0:
		status = "%s    ·    Leaving in %ds" % [NAMES[segment],ceili(dwell)]
		if segment!=origin:
			status += "    [E] Get off"
	var message := "Look with mouse   ·   Esc pauses"
	if staff_time<4:
		message = "Conductor   /   Tickets, please." if selected=="train" else "Driver   /   Keep the aisle clear, please."
	elif staff_time<9 and selected=="train":
		message = "Vendor   /   Oranges, sweet as the afternoon!"
	panel.text = "%s   →   %s\n%s\n%s" % [selected.to_upper(),NAMES[destination],status,message]

func _finish(index: int) -> void:
	if riding:
		_place_service(selected,_z(selected,index),direction)
		for row in _departures(selected):
			if row[0]==index and (index!=1 or row[1]==direction):
				phase[selected] = row[2]
				break
		vehicle.vacate()
		travel_cam.queue_free()
		travel_cam = null
		player.global_position = _platform(selected,index)
		if selected=="bus" and index!=2:
			player.global_position.z += 1.15
		player.collision_layer = previous_layer
		player.collision_mask = previous_mask
		player.show()
		player.reset_physics_interpolation()
		GameState.active_region = "isla_libre" if index==2 else "puerto_solis"
		AudioManager.play_sfx("res://assets/audio/sfx/door_latch.wav",false,-6)
		origin = index
	var paid := riding
	selected = ""
	riding = false
	paused_trip = false
	panel.hide()
	GameState.set_mode(GameState.PlayerMode.ON_FOOT)
	player.activate_camera()
	Input.mouse_mode = previous_mouse
	var scene := get_parent()
	if paid and scene.get("stage")=="complete" and scene.has_method("_save_stage"):
		scene._save_stage()

func _physics_process(delta: float) -> void:
	if not _unlocked or paused_trip:
		return
	for kind in ["bus","train"]:
		if kind!=selected or not riding:
			_scheduled(kind,delta)
	if selected!="" and not riding and not denied:
		_menu()
	if riding:
		TimeWeatherManager.advance_time(delta*TimeWeatherManager.time_scale_hours_per_sec)
		_ride(delta)
