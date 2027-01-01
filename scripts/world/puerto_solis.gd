extends Node3D
## Shared Puerto Solís scenery and memory set construction.

const MarketFrontage := preload("res://scripts/world/market_frontage.gd")
const DestructibleWallScript := preload("res://scripts/world/destructible_wall.gd")
const PeriodCar := preload("res://scripts/vehicle/period_car.gd")
var story_rooms := preload("res://scripts/world/story_rooms.gd").new()
var details: Node3D
var street_cafe: Node3D
var use_modular_cast := false
var connected_highway := false
var _memory_wall: Node3D = null
var _memory_apc: Node3D = null
var _ocean_mat: ShaderMaterial = null


# Hold scene resources and shared materials for this district so repeated props share one import/state.
var _props: Dictionary[String, PackedScene] = {}
var _mats: Dictionary[String, StandardMaterial3D] = {}

func _prop_scene(path: String) -> PackedScene:
	if not _props.has(path):
		_props[path] = load(path)
	return _props[path]


func _make_mat(color: Color, roughness: float = 0.8, metallic: float = 0.0, pbr_slot: String = "", uv_scale: float = 0.35) -> StandardMaterial3D:
	var key := "%s|%.3f|%.3f|%s|%.3f" % [color.to_html(true), roughness, metallic, pbr_slot, uv_scale]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if not pbr_slot.is_empty():
		var base := "res://assets/textures/pbr/%s/" % pbr_slot
		if ResourceLoader.exists(base + "albedo.jpg"):
			m.albedo_texture = load(base + "albedo.jpg")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
		if ResourceLoader.exists(base + "normal.jpg"):
			m.normal_enabled = true
			m.normal_texture = load(base + "normal.jpg")
			m.normal_scale = 0.65
		if ResourceLoader.exists(base + "roughness.jpg"):
			m.roughness_texture = load(base + "roughness.jpg")
	_mats[key] = m
	return m


func _add_static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, with_collision: bool = true, surface_type: String = "concrete") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1 # Layer 1: StaticEnvironment
		sb.set_meta("surface_type", surface_type)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = sz
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _add_prop(parent: Node3D, glb_path: String, pos: Vector3, rot_y_deg: float = 0.0, scale_f: float = 1.0) -> Node3D:
	if not ResourceLoader.exists(glb_path):
		return null
	var packed := _prop_scene(glb_path)
	if not packed:
		return null
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = Vector3.ONE * scale_f
	parent.add_child(inst)
	if glb_path.ends_with("/solis_bench.glb") or glb_path.ends_with("/solis_cafe.glb"):
		if glb_path.ends_with("/solis_cafe.glb"):
			inst.add_to_group("cafe_table")
		# These single-mesh sets have no imported physics. Keep the collider
		# in prop space so rotated tables and benches use the same footprint.
		var model := inst.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var bounds := model.get_aabb()
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		collider.shape = shape
		collider.position = bounds.get_center()
		body.add_child(collider)
		model.add_child(body)
	elif glb_path.ends_with("/CommonTree_1.gltf"):
		_add_trunk(inst, 0.34, 3.2)
	elif glb_path.ends_with("/PalmTree_4.glb"):
		_add_trunk(inst, 0.12, 2.1)
	elif glb_path.ends_with("/prop_palm_realistic.glb"):
		_add_trunk(inst, 0.23, 3.6)
	return inst


func _add_trunk(tree: Node3D, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Trunk"
	tree.add_child(body)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height * 0.5
	body.add_child(collider)


func street_car(parent: Node3D, body: String, pos: Vector3, yaw: float) -> Node3D:
	var car := PeriodCar.new()
	car.position = pos
	car.rotation_degrees.y = yaw
	parent.add_child(car)
	car.build(body)
	return car


func _build_terrain_and_ocean() -> void:
	var mat_sand := _make_mat(Color(0.88, 0.84, 0.72), 0.92, 0.0, "coastal_sand", 0.12)
	var mat_asphalt := _make_mat(Color(0.42, 0.43, 0.45), 0.88, 0.0, "coastal_asphalt", 0.16)
	var mat_ocean := _make_mat(Color(0.08, 0.44, 0.58), 0.16, 0.1)

	# Main coastal ground plane (sand surface)
	_add_static_box(self, Vector3(25.0, -0.5, 100.0), Vector3(170.0, 1.0, 320.0), mat_sand, true, "sand")
	# Animated tropical ocean along western coastline (subdivided plane with rolling swell & shore foam)
	var ocean_mi := MeshInstance3D.new()
	ocean_mi.name = "PuertoSolisOceanSurface"
	var ocean_plane := PlaneMesh.new()
	ocean_plane.size = Vector2(180.0, 420.0)
	ocean_plane.subdivide_width = 72
	ocean_plane.subdivide_depth = 128
	ocean_mi.mesh = ocean_plane
	ocean_mi.position = Vector3(-130.0, -0.82, 110.0)
	_ocean_mat = ShaderMaterial.new()
	_ocean_mat.shader = preload("res://scripts/world/solis_ocean.gdshader")
	ocean_mi.material_override = _ocean_mat
	add_child(ocean_mi)
	var volume := preload("res://scripts/world/water_volume.gd").new()
	volume.name = "PuertoSolisOceanVolume"
	volume.position = Vector3(-130.0, -0.8, 110.0)
	volume.extent = Vector2(180.0, 420.0)
	add_child(volume)
	# A continuous physical sand ramp from the western bank into the water.
	# Existing town geometry is preserved; use the open beach south of town.
	var beach_run := 15.0
	var beach_drop := 2.4
	var slope := atan2(beach_drop, beach_run)
	var ramp := _add_static_box(self, Vector3(-67.5, -1.36, 208.0), Vector3(Vector2(beach_run,beach_drop).length(),0.32,12.0), mat_sand, true, "sand")
	ramp.name = "WalkableBeachAccess"
	ramp.rotation.z = slope
	# Main Avenue & Scenic Coastal Highway asphalt
	_add_static_box(self, Vector3(0.0, 0.02, 115.0), Vector3(11.0, 0.06, 240.0), mat_asphalt, true, "dry_asphalt")
	# Cross street (Calle de las Palmas)
	_add_static_box(self, Vector3(40.5, 0.02, 26.0), Vector3(91.0, 0.06, 10.0), mat_asphalt, true, "dry_asphalt")


func _plant(parent: Node3D, species: String, pos: Vector3, size_factor: float, yaw: float) -> void:
	_add_prop(parent, "res://assets/kits/nature/" + species + ".gltf", pos, yaw, size_factor)


func _build_coastal_terminal() -> void:
	var root := Node3D.new()
	root.name = "CoastalTerminal"
	add_child(root)
	for side in [-1, 1]:
		_plant(root, "CommonTree_1", Vector3(side * 12.0, 0, -5.5), 1.25, side * 64)
		_plant(root, "Bush_Common", Vector3(side * 8.3, 0, -1.4), 0.95, side * 30)
		_plant(root, "Fern_1", Vector3(side * 7.6, 0, 1.2), 0.64, side * 76)
		for i in range(4):
			_plant(root, "Grass_Common_Short", Vector3(side * (7.6 + i * 0.42), 0, 2.2), 0.28, i * 47)
	var mat_stucco := _make_mat(Color(0.92, 0.87, 0.76), 0.85)
	var mat_wood := _make_mat(Color(0.45, 0.29, 0.16), 0.75)

	# Slatted arrival pavilion roof & pillars
	_add_static_box(root, Vector3(0.0, 3.6, -2.5), Vector3(14.0, 0.35, 6.0), mat_wood)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_add_static_box(root, Vector3(x, 1.8, -4.8), Vector3(0.45, 3.6, 0.45), mat_stucco)
	_add_prop(root, "res://assets/kits/coast/PalmTree_4.glb", Vector3(-8.5, 0.0, 2.0), 25.0, 1.95)
	_add_prop(root, "res://assets/kits/coast/PalmTree_4.glb", Vector3(8.5, 0.0, -3.0), 140.0, 2.2)
	_add_prop(root, "res://assets/architecture/prop_streetlamp_1976.glb", Vector3(-5.8, 0.0, 3.8), -90.0)
	_add_prop(root, "res://assets/props/solis_bench.glb", Vector3(-3.8, 0.0, -3.6), 0.0)
	if use_modular_cast:
		street_car(root,PeriodCar.TAXI,Vector3(3.45,0.05,1.0),0).name = "ArrivalTaxi"
	else:
		_add_prop(root, "res://assets/vehicles/hector_taxi_1974.glb", Vector3(4.5, 0.0, 1.0), -110.0).name = "ArrivalTaxi"


func _build_wilhelm_house() -> void:
	var root := Node3D.new()
	root.name = "WilhelmHouse"
	add_child(root)
	var mat_wall := ShaderMaterial.new()
	mat_wall.shader = preload("res://scripts/world/bungalow_plaster.gdshader")
	mat_wall.set_shader_parameter("grain",preload("res://assets/textures/pbr/workshop_concrete/albedo.jpg"))
	mat_wall.set_shader_parameter("relief",preload("res://assets/textures/pbr/workshop_concrete/normal.jpg"))
	var mat_floor := _make_mat(Color(0.68, 0.48, 0.34), 0.72, 0.0, "wood_planks", 0.45)
	var mat_roof := _make_mat(Color(0.66, 0.30, 0.20), 0.82)
	var mat_wood := _make_mat(Color(0.38, 0.24, 0.14), 0.65)
	var mat_counter := _make_mat(Color(0.84, 0.80, 0.72), 0.55)

	# Expanded 3-room 1976 coastal bungalow: Bedroom (East) + Living Room (Center) + Kitchen (West)
	_add_static_box(root, Vector3(35.0, 0.05, 0.0), Vector3(13.0, 0.1, 8.5), mat_floor, true, "concrete")
	_add_static_box(root, Vector3(35.0, 1.75, -4.2), Vector3(13.0, 3.5, 0.25), mat_wall) # Back wall
	_add_static_box(root, Vector3(28.5, 1.75, 0.0), Vector3(0.25, 3.5, 8.5), mat_wall) # West wall
	story_rooms.build(self,false,mat_wall)
	_add_static_box(root, Vector3(35.0, 3.6, 0.0), Vector3(13.8, 0.3, 9.2), mat_roof)

	if use_modular_cast:
		# Leave an actual door opening and a clear path from the sidewalk.
		for section in [[31.5,6.0],[38.5,6.0]]:
			_add_static_box(root,Vector3(section[0],1.75,4.15),Vector3(section[1],3.5,0.22),mat_wall)
		_add_static_box(root,Vector3(35,2.85,4.15),Vector3(1.1,1.3,0.22),mat_wall)
		_add_static_box(root,Vector3(35,0.045,5.2),Vector3(4.6,0.09,2.1),mat_floor)
		_add_static_box(root,Vector3(35,3.05,5.15),Vector3(5.3,0.16,2.3),mat_roof)
		for x in [32.5,37.5]:
			_add_static_box(root,Vector3(x,1.55,6.1),Vector3(0.15,3.1,0.15),mat_wood)
		for x in [30.5,39]:
			_add_prop(root,"res://assets/kits/home/Window_Large1.glb",Vector3(x,0.8,4.34),0,1.3)
		_add_static_box(root,Vector3(38.5,0.014,13.5),Vector3(2.1,0.028,11.5),mat_floor,false)
	# Interior room dividers (with wide walkable doorways)
	_add_static_box(root, Vector3(37.6, 1.75, -2.2), Vector3(0.18, 3.4, 4.0), mat_wall) # Bedroom divider
	_add_static_box(root, Vector3(32.0, 1.75, -2.2), Vector3(0.18, 3.4, 4.0), mat_wall) # Kitchen divider

	# BEDROOM: Iron bed, desk, rotary phone, transistor radio
	if use_modular_cast:
		_add_prop(root, "res://assets/kits/home/Bed_Single.glb", Vector3(39.4,0.1,-1.6),0,0.56)
		_add_prop(root, "res://assets/kits/home/Carpet_1.glb", Vector3(39.3,0.11,0.85),0,0.65)
	else:
		_add_prop(root, "res://assets/props/bed_iron_1976.glb", Vector3(39.4, 0.1, -1.6), 90.0)
	_add_static_box(root, Vector3(35.2, 0.45, -3.2), Vector3(1.5, 0.8, 0.75), mat_wood).hide()
	_add_prop(root, "res://assets/props/solis_phone.glb", Vector3(34.8, 0.85, -3.2), 15.0)
	_add_prop(root, "res://assets/props/solis_radio.glb", Vector3(35.57, 0.85, -3.15), -6.0)

	# LIVING ROOM: 1970s sofa, coffee table, bookshelf, warm interior lamp
	_add_prop(root, "res://assets/props/solis_sofa.glb", Vector3(34.8, 0.1, 1.2), 180, 1.0)
	_add_prop(root, "res://assets/kits/home/Bookcase_Books.glb", Vector3(37.2, 0.1, 2.2), -90, 0.59)
	_add_prop(root, "res://assets/kits/home/Light_Floor1.glb", Vector3(36.4, 0.1, 1.1))
	_add_prop(root, "res://assets/kits/home/Houseplant_1.glb", Vector3(33, 0.1, 1.4))
	_add_static_box(root, Vector3(34.8, 0.42, 1.2), Vector3(2.2, 0.55, 0.88), mat_wood).hide()
	_add_static_box(root, Vector3(37.2, 1.1, 2.2), Vector3(0.45, 2.0, 1.4), mat_wood).hide()
	_add_static_box(root, Vector3(34.8, 0.34, -0.91), Vector3(1.18, 0.48, 0.52), mat_wood).hide()
	_add_prop(root,"res://assets/props/solis_coffee_table.glb",Vector3(34.8,0.10,-0.91))

	# KITCHEN: Countertop, sink, dining table & glass of water
	_add_static_box(root, Vector3(29.8, 0.48, -2.8), Vector3(2.2, 0.9, 0.75), mat_counter).hide()
	_add_static_box(root, Vector3(30.2, 0.42, 1.2), Vector3(1.3, 0.78, 0.9), mat_wood).hide()

	_add_static_box(root,Vector3(39.4,0.36,-1.55),Vector3(1.6,0.52,1.9),mat_wood).hide()
	_add_prop(root,"res://assets/kits/home/wilhelm_home.glb",Vector3(35,0,0))
	# Pendant pools stay local to the house, independent of the cinematic sky preset.
	for x in [30.2,35.0,39.65]:
		var bulb := SpotLight3D.new()
		bulb.rotation_degrees.x = -90
		bulb.spot_angle = 72
		bulb.spot_angle_attenuation = 0.55
		bulb.shadow_enabled = x == 35.0
		bulb.distance_fade_shadow = 9
		bulb.position = Vector3(x,2.51,0)
		bulb.light_color = Color("ffdcaa")
		bulb.light_energy = 2.2
		bulb.spot_range = 4.8
		bulb.distance_fade_enabled = true
		bulb.distance_fade_begin = 14
		bulb.distance_fade_length = 7
		root.add_child(bulb)


func _build_memory_realm() -> void:
	var root := Node3D.new()
	root.name = "MemoryRealm"
	add_child(root)
	var mat_ground := _make_mat(Color(0.13, 0.16, 0.12), 0.96)
	_add_static_box(root, Vector3(35.0, 0.0, -45.0), Vector3(32.0, 0.1, 32.0), mat_ground, true, "mud")

	# Fictional 1970s tropical jungle settlement, damaged walls, tracked APC & pre-fractured destructible wall
	for jpos in [Vector3(28.5, 0.0, -44.0), Vector3(41.5, 0.0, -46.0), Vector3(33.0, 0.0, -54.0), Vector3(39.0, 0.0, -53.0)]:
		if use_modular_cast:
			_plant(root,"CommonTree_1",jpos,1.8,jpos.x * 13.0)
			_plant(root,"Fern_1",jpos + Vector3(1.4,0,1),1.6,jpos.z * 7.0)
			_plant(root,"Bush_Common",jpos + Vector3(-0.8,0,1.8),1.4,jpos.x * 8.0)
		else:
			_add_prop(root, "res://assets/memory/jungle_foliage_cluster.glb", jpos, jpos.x * 13.0)
	_add_prop(root, "res://assets/memory/damaged_plaster_wall.glb", Vector3(39.5, 0.0, -47.0), -25.0)
	_add_prop(root, "res://assets/memory/distant_aircraft_silhouette.glb", Vector3(42.0, 14.0, -68.0), 40.0, 1.4)

	if ResourceLoader.exists("res://assets/memory/wartime_apc_1970s.glb"):
		var apc_packed: PackedScene = load("res://assets/memory/wartime_apc_1970s.glb")
		if apc_packed:
			_memory_apc = apc_packed.instantiate()
			_memory_apc.name = "WartimeAPC1970s"
			_memory_apc.position = Vector3(31.5, 0.05, -51.5)
			_memory_apc.rotation_degrees.y = -75.0
			root.add_child(_memory_apc)

	_memory_wall = Node3D.new()
	_memory_wall.name = "DestructibleMemoryWall"
	_memory_wall.set_script(DestructibleWallScript)
	_memory_wall.position = Vector3(35.0, 0.05, -47.5)
	root.add_child(_memory_wall)


func _build_therapist_clinic() -> void:
	var root := Node3D.new()
	root.name = "TherapistClinic"
	add_child(root)
	var mat_wall := _make_mat(Color(0.88, 0.85, 0.78), 0.8)
	var mat_wood := _make_mat(Color(0.46, 0.32, 0.20), 0.65)
	_add_static_box(root, Vector3(70.0, 0.05, 0.0), Vector3(9.0, 0.1, 8.0), mat_wood)
	_add_static_box(root, Vector3(70.0, 1.7, -4.0), Vector3(9.0, 3.4, 0.25), mat_wall)
	_add_static_box(root, Vector3(65.5, 1.7, 0.0), Vector3(0.25, 3.4, 8.0), mat_wall)
	_add_static_box(root, Vector3(74.5, 1.7, 0.0), Vector3(0.25, 3.4, 8.0), mat_wall)
	_add_static_box(root, Vector3(70.0, 3.5, 0.0), Vector3(9.4, 0.25, 8.4), mat_wall)

	_add_prop(root, "res://assets/kits/clinic/FirstAidKit.glb", Vector3(70.0, 1.15, -3.72), 0, 0.31)
	_add_static_box(root, Vector3(70.0, 1.12, -3.75), Vector3(0.7, 0.06, 0.48), mat_wall)
	_add_prop(root, "res://assets/props/solis_armchair.glb", Vector3(69.0, 0.1, 0.6), 120.0 if use_modular_cast else -135.0)
	_add_prop(root, "res://assets/props/solis_armchair.glb", Vector3(71.4, 0.1, -0.6), -60.0 if use_modular_cast else 45.0)


func _clinic_street(root: Node3D) -> void:
	const Plan = preload("res://scripts/ui/navigation_data.gd")
	var paving := _make_mat(Color("b29f86"),0.93)
	var jade := _make_mat(Color("24635c"))
	var cream := _make_mat(Color("ffefcb"))
	var earth := _make_mat(Color("837342"))
	var clay := _make_mat(Color("b96543"))
	for rect in [Plan.CLINIC_COURT,Rect2(68.5,12.5,3,5.9),Rect2(52.5,11,3,7.4),Rect2(84.5,11,3,7.4)]:
		var center: Vector2 = rect.get_center()
		_add_static_box(root,Vector3(center.x,0.04,center.y),Vector3(rect.size.x,0.08,rect.size.y),paving)
	for lot in Plan.CLINIC_BLOCK:
		var center: Vector2 = lot.get_center()
		var at := Vector3(center.x,0,center.y)
		_add_prop(root,"res://assets/architecture/bldg_cafe_solis.glb",at)
		_add_static_box(root,at+Vector3.UP*2.1,Vector3(lot.size.x,4.2,lot.size.y),cream).hide()
	for x in [61.5,78.5]:
		_add_static_box(root,Vector3(x,0.025,5),Vector3(4.9,0.05,26.7),earth,false)
		for z in [-5,1,8,16]:
			_plant(root,"CommonTree_1",Vector3(x,0.05,z),1.25,x*z)
			_plant(root,"Bush_Common",Vector3(x+0.9,0.05,z+1),0.85,z*12)
	for x in [65.5,74.5]:
		_add_static_box(root,Vector3(x,0.18,5.05),Vector3(1.5,0.36,0.84),clay)
		_plant(root,"Bush_Common",Vector3(x,0.36,5.05),0.8,x)
		_add_prop(root,"res://assets/architecture/prop_palm_realistic.glb",Vector3(x,0,15.5),x*7)
		_add_prop(root,"res://assets/architecture/prop_streetlamp_1976.glb",Vector3(x,0.16,19.1))
	_add_prop(root,"res://assets/props/solis_bench.glb",Vector3(74,0.08,7.1),-90)
	# Deep painted gallery shades the waiting area and frames the entrance.
	_add_static_box(root,Vector3(70,3.07,5.17),Vector3(10.2,0.18,2.56),jade)
	_add_static_box(root,Vector3(70,2.85,6.4),Vector3(10.2,0.32,0.1),jade,false)
	for x in [65.25,74.75]:
		_add_static_box(root,Vector3(x,1.52,6.2),Vector3(0.2,3,0.2),cream)
	_street_label(root,"CONSULTORIO   •   DRA. ELENA RUIZ",Vector3(70,2.85,6.46),0.0036)
	for x in range(47,85,6):
		_add_static_box(root,Vector3(x,0.055,26),Vector3(2.8,0.008,0.11),cream,false)
	for i in 10:
		_add_static_box(root,Vector3(70,0.056,22+i*0.88),Vector3(3,0.008,0.43),cream,false)


func _build_neighborhood_and_shops() -> void:
	preload("res://scripts/world/las_flores.gd").new().build(self)
	var root := Node3D.new()
	root.name = "Neighborhood"
	add_child(root)
	for x in [12.0, 24.0, 40.0]:
		_plant(root, "CommonTree_1", Vector3(x, 0, 41.5), 1.05, x * 5)
		_plant(root, "Bush_Common", Vector3(x, 0, 34.7), 0.72, x * 3)
		_plant(root, "Fern_1", Vector3(x + 1.1, 0, 34.4), 0.43, x * 6)
	var mat_sidewalk := _make_mat(Color(0.76, 0.72, 0.65), 0.90, 0.0, "painted_concrete", 0.28)

	# Raised concrete sidewalks & curbs along Calle de las Palmas (clear pedestrian paths)
	for z in [20.0,32.0]:
		_add_static_box(root, Vector3(45.75,0.08,z), Vector3(80.5,0.16,3.2), mat_sidewalk,true,"concrete")

	_clinic_street(root)
	var crowd := AudioStreamPlayer3D.new()
	crowd.name = "MarketAmbience"
	crowd.bus = "Ambience"
	crowd.stream = load("res://assets/audio/ambience/market_square.wav")
	crowd.position = Vector3(18, 1.4, 34.2)
	crowd.unit_size = 5.0
	crowd.max_distance = 24.0
	crowd.volume_db = -6.0
	root.add_child(crowd)
	crowd.play()

	# Reconstructed 1976 Open-Air Coastal Market Pavilion (Doña Rosa) + collision bounds
	var pilot := not OS.get_cmdline_user_args().has("--legacy-storefronts")
	var market := _add_prop(root, "res://assets/architecture/bldg_market_rosa.glb", Vector3(18.0, 0.0, 35.8), 0.0 if pilot else 180.0)
	if pilot and market:
		MarketFrontage.market(self, market)
	_add_static_box(root, Vector3(18.0, 1.0, 36.2), Vector3(7.0, 2.0, 1.4), _make_mat(Color(0, 0, 0, 0)), true, "concrete").visible = false

	for x in [16.2, 17.05]:
		_add_prop(root, "res://assets/props/solis_mangoes.glb", Vector3(x, 0.16, 32.95), -7.0)

	_add_prop(root, "res://assets/kits/home/Table_RoundSmall.glb", Vector3(15.3, 0.16, 34.1), 0, 0.65)
	_add_static_box(root, Vector3(15.3, 0.53, 34.1), Vector3(1.1, 0.74, 1.1), mat_sidewalk).hide()
	for i in range(3):
		_add_prop(root, "res://assets/kits/market/Coconut.glb", Vector3(15.1 + i * 0.19, 0.905, 34.1), i * 30, 0.22)
		_add_prop(root, "res://assets/kits/market/Avocado.glb", Vector3(15.1 + i * 0.18, 0.905, 34.33), i * 60, 0.11)
	_add_prop(root, "res://assets/kits/market/Banana.glb", Vector3(15.3, 0.905, 33.88), 45, 0.15)

	# Reconstructed 1976 Corner Coastal Café (Café Solís — Tomás) + veranda seating
	var cafe := _add_prop(root, "res://assets/architecture/bldg_cafe_solis.glb", Vector3(31.5, 0.0, 38.0), 0.0 if pilot else 180.0)
	if pilot and cafe:
		MarketFrontage.cafe(self, cafe)
		street_cafe = cafe
		_add_prop(root, "res://assets/props/solis_cafe.glb", Vector3(28.45, 0.16, 33.25))
		_add_prop(root, "res://assets/props/solis_cafe.glb", Vector3(34.55, 0.16, 33.25))
	else:
		_add_static_box(root, Vector3(31.5, 2.1, 38.0), Vector3(10.0, 4.2, 7.0), _make_mat(Color(0, 0, 0, 0)), true, "concrete").visible = false
		_add_prop(root, "res://assets/props/solis_cafe.glb", Vector3(29.0, 0.16, 32.6), 0.0)
		_add_prop(root, "res://assets/props/solis_cafe.glb", Vector3(33.2, 0.16, 32.6), 35.0)
	var bench := _add_prop(root, "res://assets/props/solis_bench.glb", Vector3(24.5, 0.16, 32.6), 180.0)
	if bench:
		bench.add_to_group("cafe_bench")

	# Reconstructed 1976 Coastal Clinic & Residential Buildings across the avenue
	_add_prop(root, "res://assets/architecture/bldg_clinic_ruiz.glb", Vector3(16.5, 0.0, 13.5), 0.0)
	_add_static_box(root, Vector3(16.5, 2.2, 13.5), Vector3(11.0, 4.4, 8.0), _make_mat(Color(0, 0, 0, 0)), true, "concrete").visible = false
	_add_prop(root, "res://assets/architecture/bldg_cafe_solis.glb", Vector3(31.5, 0.0, 13.5), 0.0)
	_add_static_box(root, Vector3(31.5, 2.1, 13.5), Vector3(10.0, 4.2, 7.0), _make_mat(Color(0, 0, 0, 0)), true, "concrete").visible = false

	# Realistic curved coastal palms & 1976 gooseneck streetlamps along Calle de las Palmas
	for px in [8.0, 22.0, 37.5]:
		_add_prop(root, "res://assets/architecture/prop_palm_realistic.glb", Vector3(px, 0.0, 19.2), px * 11.0)
		_add_prop(root, "res://assets/architecture/prop_streetlamp_1976.glb", Vector3(px + 2.5, 0.16, 31.2), 180.0)


func _build_coastal_highway_and_warsaw() -> void:
	var root := Node3D.new()
	root.name = "CoastalHighway"
	add_child(root)
	var mat_stone := _make_mat(Color(0.82, 0.79, 0.72), 0.9, 0.0, "painted_concrete", 0.3)
	var mat_cinder := _make_mat(Color(0.76, 0.78, 0.76), 0.92, 0.0, "workshop_concrete", 0.28)
	var mat_floor := _make_mat(Color(0.55, 0.57, 0.56), 0.88, 0.0, "workshop_concrete", 0.25)
	var mat_apron := _make_mat(Color(0.50, 0.47, 0.39), 0.92, 0.0, "workshop_concrete", 0.19)
	_add_static_box(root, Vector3(15, 0.022, 145), Vector3(19, 0.044, 22), mat_apron)
	var paint := _make_mat(Color(0.81, 0.58, 0.21), 0.93)
	for z_line in [139.7, 144.8, 150.4]:
		_add_static_box(root, Vector3(9.0, 0.048, z_line), Vector3(4.8, 0.006, 0.085), paint, false)

	# Low coastal stone guardrail & realistic palms/streetlamps along highway
	for z in range(42, 220, 14):
		_add_static_box(root, Vector3(-6.2, 0.55, float(z)), Vector3(0.6, 1.1, 12.0), mat_stone)
		if z % 28 == 0:
			if z != 140:
				_add_prop(root, "res://assets/architecture/prop_palm_realistic.glb", Vector3(8.0, 0.0, float(z)), float(z))
			_add_prop(root, "res://assets/architecture/prop_streetlamp_1976.glb", Vector3(-5.5, 0.0, float(z)), 90.0)

	# Reconstructed 1976 2-Bay Cinderblock Warsaw Motor Works Garage (open front bays facing coastal highway)
	_add_prop(root, "res://assets/architecture/bldg_warsaw_garage.glb", Vector3(18.0, 0.0, 145.0), 90.0)
	_add_static_box(root, Vector3(17.0, 0.06, 145.0), Vector3(11.0, 0.12, 14.0), mat_floor)
	_add_static_box(root, Vector3(22.4, 2.6, 145.0), Vector3(0.3, 5.2, 14.0), mat_cinder).visible = false
	_add_static_box(root, Vector3(18.0, 2.6, 138.0), Vector3(9.0, 5.2, 0.3), mat_cinder).visible = false
	_add_static_box(root, Vector3(18.0, 2.6, 152.0), Vector3(9.0, 5.2, 0.3), mat_cinder).visible = false

	# Match the structural pier and equipment without closing the two approaches.
	for footprint in [
		[Vector3(13.65, 2.1, 145), Vector3(0.44, 4.2, 0.5)],
		[Vector3(21.6, 0.6, 145), Vector3(0.84, 0.96, 2.4)],
		[Vector3(16.8, 0.94, 146.8), Vector3(5.0, 1.64, 1.9)],
	]:
		_add_static_box(root, footprint[0], footprint[1], mat_cinder).hide()

	# Workshop interior equipment: hydraulic lift, workbench + toolbox, 1972 delivery truck
	_add_prop(root, "res://assets/props/hydraulic_lift.glb", Vector3(17.5, 0.12, 142.8), 90.0)
	_add_prop(root, "res://assets/props/mechanic_workbench.glb", Vector3(21.6, 0.12, 145.0), -90.0)
	_add_prop(root, "res://assets/props/solis_panel_truck.glb", Vector3(16.8, 0.12, 146.8), -90.0)
	_add_prop(root, "res://assets/props/wooden_crate_01.glb", Vector3(19.6, 0.16, 31.8), 15.0)

	# 3D Signboard: WARSAW MOTOR WORKS
	var sign_lbl := Label3D.new()
	sign_lbl.text = "WARSAW MOTOR WORKS"
	_add_static_box(root, Vector3(13.26, 4.35, 145), Vector3(0.08, 0.73, 7.5), _make_mat(Color("254c49")), false)
	sign_lbl.font_size = 104
	sign_lbl.modulate = Color(0.95, 0.88, 0.72)
	sign_lbl.position = Vector3(13.2, 4.35, 145.0)
	sign_lbl.rotation_degrees.y = -90.0
	root.add_child(sign_lbl)
	details = preload("res://scripts/world/solis_details.gd").new()
	details.name = "SolisDetails"
	details.prop_scene = _prop_scene
	root.add_child(details)
	if not OS.get_cmdline_user_args().has("--legacy-forecourt"):
		preload("res://scripts/world/solis_forecourt.gd").build(self,root,street_cafe)


func _build_scenic_viewpoint() -> void:
	var root := Node3D.new()
	root.name = "ScenicViewpoint"
	add_child(root)
	var mat_stone := _make_mat(Color(0.78, 0.75, 0.68), 0.88)
	var mat_pave := _make_mat(Color(0.58, 0.56, 0.52), 0.85)

	_add_static_box(root, Vector3(0.0, 0.04, 224.0), Vector3(18.0, 0.12, 16.0), mat_pave)
	if connected_highway:
		for side in [-1, 1]:
			_add_static_box(root, Vector3(side * 6.6, 0.6, 231.5), Vector3(4.8, 1.1, 0.7), mat_stone)
	else:
		_add_static_box(root, Vector3(0.0, 0.6, 231.5), Vector3(18.0, 1.1, 0.7), mat_stone)
	_add_prop(root, "res://assets/architecture/prop_palm_realistic.glb", Vector3(-7.5, 0.0, 228.0), 40.0)
	_add_prop(root, "res://assets/architecture/prop_palm_realistic.glb", Vector3(7.5, 0.0, 228.0), -60.0)
	_add_prop(root, "res://assets/props/solis_bench.glb", Vector3(-5.6 if connected_highway else -3.6, 0.10, 229.6), 180.0)


func dress_airport() -> void:
	var terminal := get_node("CoastalTerminal")
	var suitcase := _add_prop(terminal, "res://assets/props/vintage_suitcase.glb", Vector3(-0.1, 0.334, -1.4), 14.0)
	if suitcase:
		suitcase.rotation_degrees.x = 90.0
	_add_static_box(terminal, Vector3(-0.1, 0.34, -1.4), Vector3(0.69, 0.57, 0.24), _make_mat(Color.BLACK)).hide()
	_add_prop(terminal, "res://assets/props/arrivals_cart_1976.glb", Vector3(-1.1, 0.05, -1.55), -18.0)
	_add_static_box(terminal, Vector3(-1.1, 0.54, -1.55), Vector3(1.3, 1.0, 0.78), _make_mat(Color.BLACK)).hide()
	var teal := _make_mat(Color("15504e"))
	var amber := _make_mat(Color("eda843"))
	var glass := _make_mat(Color("48656a"), 0.24, 0.35)
	var cream := _make_mat(Color("eee2c5"), 0.85, 0.0, "painted_concrete", 0.35)
	_add_static_box(terminal, Vector3(0, 3.42, 0.56), Vector3(14, 0.84, 0.16), teal, false)
	_add_static_box(terminal, Vector3(0, 2.97, 0.56), Vector3(14, 0.06, 0.18), amber, false)
	# Airside concourse behind the glazed arrivals hall.
	_add_static_box(terminal, Vector3(0,3.1,-10), Vector3(32,6.2,6), cream, false)
	_add_static_box(terminal, Vector3(0,5.1,-6.95), Vector3(32,1.5,0.14), glass, false)
	_add_static_box(terminal, Vector3(0,6.1,-7), Vector3(33,0.28,2.4), teal, false)
	for x in range(-15,16,2):
		_add_static_box(terminal, Vector3(x,5.1,-6.77), Vector3(0.18,1.7,0.45), cream, false)
	_add_static_box(terminal, Vector3(0,3.94,0.18), Vector3(14.6,0.24,2.2), cream, false)
	for side in [-1,1]:
		var at: float = side*5.7
		_add_static_box(terminal, Vector3(at,2.62,-0.6), Vector3(2.15,0.48,0.08), teal, false)
		_street_label(terminal, "ADUANA" if side < 0 else "TAXIS  →", Vector3(at,2.62,-0.54),0.004)
		for post in [-0.8,0.8]:
			_add_static_box(terminal, Vector3(at+post,3.1,-0.6), Vector3(0.04,0.5,0.04), amber, false)
		for j in 3:
			_add_static_box(terminal, Vector3(side*(4.75+j*0.65),0.065,0.75),Vector3(0.57,0.025,0.16),amber,false)
	_street_label(terminal, "AEROPUERTO DE PUERTO SOLÍS", Vector3(-2, 3.42, 0.66), 0.006)
	_street_label(terminal, "LLEGADAS  /  ARRIVALS", Vector3(4.65, 3.42, 0.66), 0.004)
	for i in range(-6, 7):
		_add_static_box(terminal, Vector3(i, 1.7, -5), Vector3(0.95, 3.4, 0.1), glass)
		_add_static_box(terminal, Vector3(i + 0.5, 1.7, -5), Vector3(0.06, 3.4, 0.14), cream)
	for x in [-4, 4]:
		_add_static_box(terminal, Vector3(x * 3, 1.8, -5), Vector3(11, 3.6, 0.3), cream)
		_add_static_box(terminal, Vector3(x * 3, 3.5, -4.8), Vector3(11, 0.25, 0.25), teal)
		_add_static_box(terminal, Vector3(x, 0.38, -4.87), Vector3(5, 0.76, 0.22), cream)
		_add_static_box(terminal, Vector3(x, 1.2, -4.86), Vector3(5, 0.09, 0.1), amber)


func _street_label(parent: Node, caption: String, pos: Vector3, scale_per_pixel: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 72
	label.pixel_size = scale_per_pixel
	label.outline_size = 0
	label.position = pos
	parent.add_child(label)
