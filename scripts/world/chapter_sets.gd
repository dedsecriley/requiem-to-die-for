extends Node3D
## Chapter I locations in the Puerto Solís world coordinate system.

const HOME := "res://assets/kits/home/"
const CAST := "res://assets/kits/cast/"
const RIG := preload("res://scripts/character/character_rig.gd")
const Cars := preload("res://scripts/vehicle/period_car.gd")
var world: Node
var mateo: Node3D
var visitor: Node3D
var customer: Node3D
var taxi: Node3D
var bag: Node3D
var wrench: Node3D
var door: Node3D
var photo: Node3D
var shutter: Node3D
var visitor_car: Node3D
var customer_car: Node3D
var storm: GPUParticles3D
var supper: Node3D
var shopkeeper: Node3D
var night_light: OmniLight3D


var rooms := preload("res://scripts/world/story_rooms.gd").new()

func build(level: Node) -> void:
	world = level
	mateo = world.mateo_companion.rig
	visitor = _actor("char_antagonist", "solis_visitor")
	customer = _actor("char_graviera_customer", "solis_customer")
	door = world.get_node("WilhelmDoor")
	taxi = world.get_node("CoastalTerminal/ArrivalTaxi")
	bag = world.wilhelm_rig.get_node("CanvasDuffel")
	photo = _photograph()
	_build_coast()
	rooms.build(world,true)
	_build_hospital()
	visitor_car = world.street_car(self, Cars.SEDAN, Vector3(3, 0.05, 137), 180)
	customer_car = world.street_car(self, Cars.SEDAN, Vector3(8, 0.05, 149), 90)
	shutter = _box(Vector3(13.4, 2.0, 145), Vector3(0.15, 4, 13), Color("647678"))
	wrench = Node3D.new()
	add_child(wrench)
	var steel := Color("89979c")
	for part in [[Vector3(0,0.19,0), Vector3(0.035,0.38,0.024)],
			[Vector3(0,0.38,0), Vector3(0.11,0.04,0.024)],
			[Vector3(-0.043,0.42,0), Vector3(0.025,0.06,0.024)],
			[Vector3(0.043,0.42,0), Vector3(0.025,0.06,0.024)]]:
		var mesh := _box(part[0],part[1],steel)
		mesh.reparent(wrench, false)
	storm = GPUParticles3D.new()
	storm.amount = 1400
	storm.lifetime = 1.4
	storm.position = Vector3(9, 9, 145)
	var rain := ParticleProcessMaterial.new()
	rain.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(10, 1, 12)
	rain.gravity = Vector3(0, -17, 0)
	storm.process_material = rain
	var drop := BoxMesh.new()
	drop.size = Vector3(0.009, 0.16, 0.009)
	drop.material = world._make_mat(Color("b6cbd9"))
	storm.draw_pass_1 = drop
	add_child(storm)
	storm.emitting = false
	visitor.hide()
	customer.hide()
	visitor_car.hide()
	customer_car.hide()
	shutter.hide()
	wrench.hide()


func _actor(id: String, outfit: String) -> Node3D:
	var actor := RIG.new()
	actor.character_id = id
	actor.model_path = CAST + outfit + ".glb"
	add_child(actor)
	return actor


func _box(pos: Vector3, size: Vector3, shade: Color, solid := false) -> MeshInstance3D:
	return world._add_static_box(self, pos, size, world._make_mat(shade), solid)


func _photograph() -> Node3D:
	var image: Node3D = world._add_prop(self, "res://assets/memory/damaged_photograph_prop.glb", Vector3(35.15, 1.02, -3.14), 0, 1.5)
	image.rotation_degrees.x = 90
	var portrait := Sprite3D.new()
	portrait.texture = load("res://assets/ui/backgrounds/bg_home_screen.png")
	portrait.pixel_size = 0.14 / portrait.texture.get_width()
	portrait.rotation_degrees.x = -90
	portrait.position = Vector3(0,0.014,0)
	portrait.modulate = Color("e0c5a1")
	image.add_child(portrait)
	return image


func _build_coast() -> void:
	# Shop and spare room sit off the coastal road. The beach path follows its western verge.
	_build_shop()
	for z in [55, 75, 96, 120]:
		world._add_prop(self,"res://assets/kits/coast/PalmTree_4.glb",Vector3(-18,0,z),z,2.2)
	_box(Vector3(-12,0.02,97), Vector3(8,0.04,60), Color("d9bd8a"))
	for z in range(75,121,5):
		world._plant(self,"Fern_1",Vector3(-15.4,0.05,z),0.7,z*12)
		world._plant(self,"Grass_Common_Short",Vector3(-13.4,0.05,z+1),0.45,z*16)
	_box(Vector3(-25,0.02,97), Vector3(18,0.04,60), Color("3c959c"))
	_box(Vector3(12,0.05,117),Vector3(10,0.1,9),Color("ba986f"),true)
	_box(Vector3(12,1.6,121.4),Vector3(10,3.2,0.2),Color("e1c99e"),true)
	_box(Vector3(16.9,1.6,117),Vector3(0.2,3.2,9),Color("e1c99e"),true)
	_box(Vector3(7.1,1.6,117),Vector3(0.2,3.2,9),Color("e1c99e"),true)
	_box(Vector3(12,3.25,117),Vector3(10.5,0.2,9.5),Color("ae5737"),true)
	world._add_prop(self,HOME+"Bed_Single.glb",Vector3(14,0.1,119),0,0.56)
	world._add_prop(self,HOME+"Table_RoundSmall.glb",Vector3(10,0.1,118),0,0.64)
	world._add_prop(self,HOME+"Pot.glb",Vector3(10,0.84,118),0,0.16)
	world._add_prop(self,HOME+"Carpet_1.glb",Vector3(10,0.105,118),0,0.94)
	world._add_prop(self,HOME+"Window_Large1.glb",Vector3(10,0.85,121.2),180,1.15)
	world._add_prop(self,HOME+"Light_Floor1.glb",Vector3(12.6,0.1,120),0,0.9)
	world._add_prop(self,HOME+"Bookcase_Books.glb",Vector3(8,0.1,120.9),180,0.55)
	supper = Node3D.new()
	add_child(supper)
	for side in [-1,1]:
		world._add_prop(supper,"res://assets/kits/market/Plate.glb",Vector3(10+side*0.36,0.84,118),0,0.18)
		world._add_prop(supper,"res://assets/kits/market/Bread.glb",Vector3(10+side*0.36,0.88,118),side*15,0.15)
	world._add_prop(supper,"res://assets/kits/market/Orange.glb",Vector3(10,0.84,117.6),0,0.11)
	night_light = OmniLight3D.new()
	night_light.position = Vector3(12.6,1.58,120)
	night_light.light_color = Color("ffb777")
	night_light.omni_range = 4.6
	night_light.light_energy = 1.7
	add_child(night_light)
	world._add_prop(self,HOME+"Chair_1.glb",Vector3(9,0.1,118),90,0.62)
	world._add_prop(self,HOME+"Chair_1.glb",Vector3(11,0.1,118),-90,0.62)


func _build_shop() -> void:
	var cream := Color("e6d1aa")
	var wood := Color("78432c")
	_box(Vector3(-14,0.04,71),Vector3(7.5,0.08,9),Color("ae916d"),true)
	_box(Vector3(-17.5,1.6,71),Vector3(0.2,3.2,9),cream,true)
	for z in [66.6,75.4]:
		_box(Vector3(-14,1.6,z),Vector3(7,3.2,0.2),cream,true)
	_box(Vector3(-14,3.24,71),Vector3(8,0.18,9.4),Color("9f492f"))
	for i in 12:
		var stripe := Color("cf573b") if i % 2 == 0 else Color("f8e8ca")
		var awning := _box(Vector3(-9.7,2.72,66.9+0.74*i),Vector3(2.25,0.07,0.74),stripe)
		awning.rotation_degrees.z = -12
		_box(Vector3(-8.62,2.42,66.9+0.74*i),Vector3(0.06,0.24,0.74),stripe)
	for z in [66.8,75.2]:
		_box(Vector3(-10.4,1.55,z),Vector3(0.15,3.1,0.15),wood,true)
	_box(Vector3(-10.55,2.95,71),Vector3(0.16,0.64,5.6),Color("15504e"))
	var sign := Label3D.new()
	sign.text = "COLMADO NAVARRO"
	sign.font_size = 80
	sign.pixel_size = 0.005
	sign.modulate = Color("ffecc8")
	sign.position = Vector3(-10.45,2.95,71)
	sign.rotation_degrees.y = 90
	add_child(sign)
	_box(Vector3(-11.45,0.54,70.7),Vector3(1.1,0.9,5.5),wood,true)
	_box(Vector3(-11.45,1.01,70.7),Vector3(1.2,0.07,5.6),Color("ca985e"))
	for i in 5:
		var z := 68.5+i*1.05
		world._add_prop(self,"res://assets/props/wooden_crate_01.glb",Vector3(-11.4,1.06,z),0,0.47)
		for j in 6:
			var fruit: String = ["Orange","Apple","Avocado","Orange","Banana"][i]
			world._add_prop(self,"res://assets/kits/market/"+fruit+".glb",Vector3(-11.58+0.22*(j%3),1.13,z+0.2*(j/3)-0.1),j*30,0.19)
	for z in [68.5,72,74]:
		world._add_prop(self,HOME+"Bookcase_Books.glb",Vector3(-16.8,0.08,z),90,0.68)
	shopkeeper = _actor("shop_assistant","solis_assistant")
	shopkeeper.position = Vector3(-12.5,0.08,69)
	shopkeeper.rotation_degrees.y = -90
	shopkeeper.play_animation("Interact")


# Place the bottom of a kit prop on its support, independent of its imported pivot.
func _ward_prop(path: String, base: Vector3, yaw: float, height: float) -> void:
	var prop: Node3D = world._add_prop(self,path,base,yaw)
	if not prop:
		return
	var bounds := AABB()
	for part in prop.find_children("*","MeshInstance3D",true,false):
		var box: AABB = prop.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	if bounds.size.y > 0:
		prop.scale = Vector3.ONE * height / bounds.size.y
		prop.position -= prop.basis * Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)


func _build_hospital() -> void:
	CinematicDirector.sequence_started.connect(_stage_ward)
	var ivory := Color("e6e1ce")
	var mint := Color("759e94")
	var trim := Color("406563")
	var oak := Color("926342")
	_box(Vector3(46,0.05,163),Vector3(10,0.1,9),Color("abbcb6"),true)
	_box(Vector3(46,3.25,163),Vector3(10,0.2,9),ivory)
	for x in [41.1,50.9]:
		_box(Vector3(x,1.6,163),Vector3(0.2,3.2,9),ivory,true)
		_box(Vector3(x,0.64,163),Vector3(0.22,1.08,9),mint)
		_box(Vector3(x,1.18,163),Vector3(0.27,0.07,9),trim)
		_box(Vector3(x,0.16,163),Vector3(0.26,0.12,9),trim)
	_box(Vector3(46,1.6,158.6),Vector3(9.6,3.2,0.2),ivory,true)
	# Recessed daylight panel and louvres above the sill.
	_box(Vector3(46,0.49,167.4),Vector3(9.6,0.78,0.2),mint,true)
	for x in [42.8,49.2]:
		_box(Vector3(x,2.02,167.4),Vector3(3.2,2.28,0.2),ivory,true)
	_box(Vector3(46,3,167.4),Vector3(3.2,0.3,0.2),ivory)
	var pane := _box(Vector3(46,1.865,167.46),Vector3(3.2,1.97,0.04),Color("badeea"))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.albedo_color = Color(0.69,0.85,0.9,0.23)
	pane.material_override = glass
	for tree in [Vector3(47.1,0,172),Vector3(51.5,0,174)]:
		_ward_prop("res://assets/kits/coast/PalmTree_4.glb",tree,tree.x*13,3.6)
	_box(Vector3(49,0.46,170),Vector3(12,0.92,0.22),ivory)
	_box(Vector3(49,0.96,170),Vector3(12.1,0.08,0.32),oak)
	for x in [44.4,45.2,46.8,47.6]:
		_box(Vector3(x,1.865,167.31),Vector3(0.055,1.97,0.12),trim)
	for i in 6:
		_box(Vector3(46,2.34+i*0.09,167.22),Vector3(3.25,0.025,0.13),ivory).rotation.x = -0.45
	_box(Vector3(46,0.88,167.23),Vector3(3.45,0.07,0.37),oak)
	_ward_prop(HOME+"Houseplant_1.glb",Vector3(44.65,0.915,167.21),0,0.51)
	# The +X mattress edge sits beneath Wilhelm's hips. Keep the rails
	# below the reverse camera at y=1.27 and leave the transfer side open.
	for x in [45.15,46.07]:
		for z in [162.75,164.73]:
			_box(Vector3(x,0.49,z),Vector3(0.06,0.78,0.06),trim)
	_box(Vector3(45.61,0.79,163.74),Vector3(1.04,0.1,2.1),trim)
	_box(Vector3(45.61,0.93,163.74),Vector3(1,0.18,2.05),ivory)
	_box(Vector3(45.61,1.045,163.19),Vector3(1.02,0.05,0.97),mint)
	_box(Vector3(45.61,1.075,163.6),Vector3(1.02,0.025,0.14),ivory)
	_box(Vector3(45.61,1.08,164.52),Vector3(0.75,0.12,0.37),Color.WHITE)
	for z in [162.68,164.8]:
		_box(Vector3(45.61,0.95,z),Vector3(1.08,0.48,0.055),trim)
		_box(Vector3(45.61,1.01,z),Vector3(0.97,0.28,0.06),oak)
	# Rubber-topped step between the mattress and the visitor's chair.
	_box(Vector3(46.48,0.495,163.78),Vector3(0.48,0.05,0.61),trim)
	_box(Vector3(46.48,0.53,163.78),Vector3(0.46,0.02,0.59),Color("343936"))
	for x in [46.29,46.67]:
		for z in [163.53,164.03]:
			_box(Vector3(x,0.285,z),Vector3(0.035,0.37,0.035),trim)
	_ward_prop(HOME+"Chair_1.glb",Vector3(47.4,0.1,164),-115,0.94)
	_box(Vector3(44.55,0.55,164.4),Vector3(0.67,0.9,0.58),oak)
	_box(Vector3(44.55,1.03,164.4),Vector3(0.72,0.06,0.62),ivory)
	for y in [0.32,0.6,0.88]:
		_box(Vector3(44.55,y,164.095),Vector3(0.61,0.23,0.03),Color("bc9268"))
		_box(Vector3(44.55,y,164.06),Vector3(0.16,0.03,0.04),trim)
	_ward_prop("res://assets/kits/clinic/FirstAidKit.glb",Vector3(44.55,1.06,164.4),90,0.23)
	# Paper observation chart clipped to the footboard, facing the aisle.
	_box(Vector3(45.61,0.96,162.6425),Vector3(0.26,0.36,0.02),oak)
	_box(Vector3(45.61,0.96,162.6305),Vector3(0.23,0.33,0.004),ivory)
	_box(Vector3(45.61,1.115,162.6215),Vector3(0.11,0.04,0.014),trim)
	for row in 8:
		_box(Vector3(45.61,1.055-row*0.03,162.6275),Vector3(0.19,0.003,0.002),mint)
	var cup := MeshInstance3D.new()
	var enamel := CylinderMesh.new()
	enamel.top_radius = 0.043
	enamel.bottom_radius = 0.035
	enamel.height = 0.105
	cup.mesh = enamel
	cup.material_override = world._make_mat(ivory)
	cup.position = Vector3(44.78,1.1125,164.24)
	add_child(cup)
	# Gather the curtain beside the head of the bed, behind the final camera.
	_box(Vector3(43.85,3.1,164),Vector3(0.05,0.1,4),trim)
	for i in 22:
		var fold := _box(Vector3(43.85,1.67,163.45+i*0.085),Vector3(0.018,2.76,0.12),Color("649a95"))
		fold.rotation.y = 0.78 if i%2 else -0.78
	for i in 7:
		_box(Vector3(43.85,3,163.45+i*0.29),Vector3(0.02,0.1,0.02),trim)
	# Door across the room in Mateo's reverse.
	_box(Vector3(50.74,1.21,162.15),Vector3(0.12,2.22,1.24),trim)
	_box(Vector3(50.655,1.18,162.15),Vector3(0.05,2.16,1.12),oak)
	_box(Vector3(50.61,1.72,162.15),Vector3(0.04,0.48,0.55),mint)
	_box(Vector3(50.58,1.04,162.55),Vector3(0.1,0.05,0.19),ivory)
	# A mechanical ward clock on the upper plaster, clear of Mateo's silhouette.
	_ward_clock(Vector3(50.8,1.72,165.05),ivory,trim)
	for pos in [Vector3(46,2.18,166.25),Vector3(46.7,2.7,162)]:
		var light := OmniLight3D.new()
		light.position = pos
		light.omni_range = 6
		light.light_color = Color("e6f4ff") if pos.z > 164 else Color("ffe2bb")
		light.light_energy = 1.65
		add_child(light)


func _stage_ward(sequence: String) -> void:
	if sequence != "chapter_hospital":
		return
	var beats: Array = CinematicDirector.current_sequence.beats
	# Establish the relative heights before cutting to the speaker reverses.
	beats[0].camera = {"position":[46.65,1.53,161.45],"look_at":[46.65,1.17,164],
		"end_position":[46.65,1.53,161.7],"fov":46}
	for beat in beats.slice(1):
		if beat.actors[0].actor_id == mateo.character_id:
			beat.camera.fov = 43
			beat.camera.look_at[1] = 1.23
	for person in [world.wilhelm_rig,mateo]:
		if not person or not ("_seat" in person) or not ("_skeleton" in person):
			continue
		var seat: SkeletonModifier3D = person._seat
		var skel: Skeleton3D = person._skeleton
		if not seat or not skel:
			continue
		var fit := _fit_ward_feet.bind(skel,0.54 if person == world.wilhelm_rig else 0.1)
		seat.modification_processed.connect(fit)
		CinematicDirector.sequence_finished.connect(
			func(_id, _skipped):
				if is_instance_valid(seat) and seat.modification_processed.is_connected(fit):
					seat.modification_processed.disconnect(fit),
			CONNECT_ONE_SHOT)


# Foot bones are children of Root, so bending the knees alone leaves the
# shoes at the standing origin. Align each ankle to its seated knee.
func _fit_ward_feet(rig: Skeleton3D, surface: float) -> void:
	if not is_instance_valid(rig):
		return
	for side in [".L",".R"]:
		var knee_idx := rig.find_bone("LowerLeg"+side)
		var foot := rig.find_bone("Foot"+side)
		if knee_idx < 0 or foot < 0:
			continue
		var knee := rig.get_bone_global_pose(knee_idx).origin
		var pose := rig.get_bone_global_pose(foot)
		pose.origin = knee + Vector3(0,0,0.04)
		pose.origin.y = rig.to_local(Vector3(0,surface,0)).y + 0.023
		rig.set_bone_global_pose(foot,pose)


func _ward_clock(mount: Vector3, face: Color, rim: Color) -> void:
	# Local +Y of the cylinders points out from the east wall.
	for layer in 2:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.19 if layer == 0 else 0.17
		disc.bottom_radius = disc.top_radius
		disc.height = 0.05 if layer == 0 else 0.006
		var body := MeshInstance3D.new()
		body.mesh = disc
		body.rotation.z = PI / 2
		body.position = mount + Vector3.LEFT * (0.025 if layer == 0 else 0.053)
		body.material_override = world._make_mat(rim if layer == 0 else face)
		add_child(body)
	var center := mount + Vector3.LEFT * 0.058
	for hour in 12:
		var angle := hour * TAU / 12
		var offset := Vector3.UP.rotated(Vector3.RIGHT,angle) * 0.145
		_box(center+offset,Vector3(0.004,0.028,0.01),rim).rotation.x = angle
	for angle in [-PI/3,PI/3]:
		var length := 0.086 if angle < 0 else 0.125
		var offset := Vector3.UP.rotated(Vector3.RIGHT,angle) * length / 2
		_box(center+offset,Vector3(0.004,length,0.012),Color("243433")).rotation.x = angle
