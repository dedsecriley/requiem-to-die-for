extends Node3D
## Local -Z is the driver's end. All dimensions in metres.
const Rig := preload("res://scripts/character/character_rig.gd")
var fabrics := {}
var doors := []
var passengers: Array[Node3D] = []
var lamp: SpotLight3D
var rail := false
var crew: Node3D
var cabin_light: OmniLight3D
var half := 0.0
var floor_y := 0.0
var wheel_hubs: Array[Node3D] = []
var wheel_angle := 0.0
var hull := AnimatableBody3D.new()
var volume := BoxShape3D.new()
var center := Vector3.ZERO

func set_service_active(active: bool) -> void:
	hull.collision_layer = 4 if active else 0
	if active and passengers.is_empty():
		occupy()
		vacate()

func clear_to(target: Transform3D, excluded: Array[RID], seek := false) -> bool:
	# Sweep the actual shell through pedestrians and vehicles. Ground and
	# platform support belong to layer 1 and must not stop a route.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = volume
	q.collision_mask = 2 | 4
	q.margin = 0.08
	q.exclude = excluded + [hull.get_rid()]
	var space := get_world_3d().direct_space_state
	q.transform = target.translated_local(center)
	if not space.intersect_shape(q,1).is_empty():
		return false
	if seek:
		return true
	var end := q.transform.origin
	q.transform = global_transform.translated_local(center)
	q.motion = end - q.transform.origin
	return q.motion.length_squared() < 0.000001 or space.cast_motion(q)[0] >= 1.0


func material(key: String) -> StandardMaterial3D:
	if fabrics.has(key):
		return fabrics[key]
	var mat := StandardMaterial3D.new()
	if key in ["brown_leather","rubber_tiles","metal_plate_02"]:
		var base := "res://assets/textures/transit/"+key
		mat.albedo_texture = load(base+"_Diffuse.jpg")
		mat.normal_enabled = true
		mat.normal_texture = load(base+"_nor_gl.jpg")
		mat.normal_scale = 0.48
		mat.roughness_texture = load(base+"_Rough.jpg")
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * (1.7 if key=="brown_leather" else 0.8)
		mat.metallic = 0.55 if key=="metal_plate_02" else 0.0
	else:
		mat.albedo_color = Color(key)
		mat.roughness = 0.48
		if key == "8cb7bc":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.46,0.68,0.74,0.14)
			mat.roughness = 0.14
		if key == "ffdf9a":
			mat.emission_enabled = true
			mat.emission = Color(key)
			mat.emission_energy_multiplier = 1.6
		if key == "b2a27b":
			mat.metallic = 0.68
	fabrics[key] = mat
	return mat

func part(pos: Vector3, size: Vector3, key: String, interior := false) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	item.mesh = shape
	item.material_override = material(key)
	item.position = pos
	item.visibility_range_end = 55 if interior else 180
	add_child(item)
	return item

func wheel(pos: Vector3) -> void:
	var hub := Node3D.new()
	hub.position = pos
	add_child(hub)
	wheel_hubs.append(hub)
	for i in 2:
		var item := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.radial_segments = 24
		shape.top_radius = 0.43 if i==0 else 0.235
		shape.bottom_radius = shape.top_radius
		shape.height = 0.22 if i==0 else 0.24
		item.mesh = shape
		item.rotation.z = PI/2
		item.material_override = material("222326" if i==0 else "metal_plate_02")
		hub.add_child(item)

func roll_wheels(distance: float) -> void:
	wheel_angle = fposmod(wheel_angle - distance/0.43,TAU)
	for hub in wheel_hubs:
		hub.rotation.x = wheel_angle

func build(is_train: bool) -> void:
	rail = is_train
	half = 6.3 if rail else 4.7
	floor_y = 0.96 if rail else 0.83
	var w := 1.43 if rail else 1.22
	var paint := "90392d" if rail else "185559"
	var top := floor_y+2.14
	hull.name = "ServiceHull"
	hull.sync_to_physics = false
	hull.collision_layer = 0
	hull.collision_mask = 0
	add_child(hull)
	center.y = (top + 0.18 + 0.10) / 2
	volume.size = Vector3(2*w + 0.12, top + 0.18 - 0.10, half*2 + 0.24)
	var shape := CollisionShape3D.new()
	shape.shape = volume
	shape.position = center
	hull.add_child(shape)
	part(Vector3(0,floor_y-0.23,0),Vector3(w*1.96,0.42,half*2),"303537")
	part(Vector3(0,floor_y,0),Vector3(w*2,0.06,half*2),"rubber_tiles")
	part(Vector3(0,top,0),Vector3(w*2+0.08,0.12,half*2+0.1),"ebdbbe")
	part(Vector3(0,top+0.11,0),Vector3(w*1.86,0.12,half*1.98),"626563")
	var bays := 9 if rail else 7
	for side in [-1,1]:
		var x: float = side*w
		part(Vector3(x,floor_y+0.19,-0.71),Vector3(0.09,1.19,half*2-1.42),paint)
		part(Vector3(x,floor_y+0.70,-0.71),Vector3(0.11,0.09,half*2-1.42),"dbac5b")
		part(Vector3(x,floor_y+1.98,0),Vector3(0.1,0.28,half*2),"f0dfbd")
		part(Vector3(x*0.96,floor_y+0.81,-0.71),Vector3(0.13,0.055,half*2-1.42),"b2a27b")
		for i in bays+1:
			part(Vector3(x,floor_y+1.3,lerpf(-half,half,float(i)/bays)),Vector3(0.11,1.1,0.085),"463e34")
		for z in [-half,half]:
			part(Vector3(side*0.72,0.72,z),Vector3(0.24,0.18,0.11),"ffdf9a" if z<0 else "a73121")
		for z in [-half+1.24,half-1.24]:
			wheel(Vector3(side*(0.73 if rail else 1.01),0.44,z))
		part(Vector3(side*0.45,top-0.18,0),Vector3(0.036,0.036,half*1.65),"b2a27b",true)
		for i in (8 if rail else 5):
			var z := -half+2.25+i*1.16
			var sx: float = side*(w-0.51)
			part(Vector3(sx,floor_y+0.22,z),Vector3(0.42,0.4,0.33),"metal_plate_02",true)
			part(Vector3(sx,floor_y+0.46,z),Vector3(0.78,0.13,0.55),"brown_leather",true)
			var back := part(Vector3(sx,floor_y+0.82,z+0.27),Vector3(0.78,0.82,0.105),"brown_leather",true)
			back.rotation.x = 0.09
			part(Vector3(sx,floor_y+1.23,z+0.305),Vector3(0.69,0.045,0.11),"b2a27b",true)
	for z in [-half,half]:
		part(Vector3(0,floor_y+0.19,z),Vector3(w*2,1.19,0.08),paint)
		part(Vector3(0,floor_y+1.32,z),Vector3(0.06,1.12,0.09),"423b32")
		part(Vector3(0,floor_y+1.99,z),Vector3(w*2,0.28,0.08),"e8d6b7")
		part(Vector3(0,0.48,z),Vector3(w*2,0.14,0.19),"metal_plate_02")
	# Twin sliding vestibule leaves, brushed-metal kick strips and recessed glazing.
	for side in [-1,1]:
		var x: float = side*w
		for i in [-1,1]:
			var center: float = half-0.77+i*0.31
			var leaf := Node3D.new()
			add_child(leaf)
			leaf.position = Vector3(x+0.08*side,0,center)
			doors.append([leaf,center,i])
			for item in [
				[0.0,floor_y+0.36,0.59,0.87,paint],
				[0.0,floor_y+1.86,0.59,0.2,paint],
				[0.0,floor_y+1.28,0.59,0.96,"8cb7bc"],
				[0.0,floor_y+0.03,0.58,0.095,"b2a27b"],
				[-0.285,floor_y+0.97,0.04,2.0,"302e29"],
				[0.285,floor_y+0.97,0.04,2.0,"302e29"]]:
				var face := part(Vector3(0,item[1],item[0]),Vector3(0.07,item[3],item[2]),item[4])
				face.reparent(leaf,false)
		part(Vector3(x*1.02,floor_y-0.22,half-0.77),Vector3(0.26,0.1,1.34),"metal_plate_02")
		part(Vector3(x*1.045,floor_y-0.39,half-0.77),Vector3(0.31,0.09,1.34),"metal_plate_02")
		part(Vector3(x*1.04,floor_y+0.54,-0.78),Vector3(0.026,0.028,half*2-1.56),"dbac5b")
		part(Vector3(x*1.04,floor_y-0.14,-0.78),Vector3(0.026,0.048,half*2-1.56),"b2a27b")
		for i in bays-1:
			var z := -half+(i+0.5)*2*half/bays
			part(Vector3(x,floor_y+1.31,z),Vector3(0.015,1.04,half*2/bays-0.08),"8cb7bc")
		for i in 7:
			part(Vector3(x*1.04,floor_y+0.045+i*0.053,-half+0.77),Vector3(0.055,0.021,0.94),"393e3b")
		for z in [-half,half]:
			part(Vector3(side*w*0.50,floor_y+1.32,z),Vector3(w-0.05,1.08,0.02),"8cb7bc")
			part(Vector3(side*w*0.90,floor_y+0.21,z+signf(z)*0.045),Vector3(0.067,0.87,0.025),"b2a27b")
	part(Vector3(0,floor_y+0.21,-half-0.07),Vector3(1.05,0.43,0.07),"252d2c")
	for j in 6:
		part(Vector3(0,floor_y+0.05+j*0.06,-half-0.12),Vector3(1.02,0.028,0.045),"b2a27b")
	part(Vector3(0,floor_y+0.66,-half-0.05),Vector3(w*2,0.1,0.055),"dbac5b")
	part(Vector3(0,top-0.16,-half-0.05),Vector3(1.84,0.24,0.055),"152423")
	var destination := Label3D.new()
	destination.position = Vector3(0,top-0.16,-half-0.084)
	destination.rotation.y = PI
	destination.font_size = 34
	destination.pixel_size = 0.004
	destination.text = "COSTERO   07" if rail else "SOLÍS   03"
	destination.modulate = Color("ffe6ac")
	add_child(destination)
	for i in 4:
		part(Vector3(0,top+0.21,-half+2.0+i*1.85),Vector3(0.96,0.12,0.8),"metal_plate_02")
	for z in [-2.9,0.0,2.9]:
		part(Vector3(0,top-0.085,z),Vector3(0.22,0.05,1.35),"ffdf9a")
	part(Vector3(-0.55,floor_y+0.63,-half+0.32),Vector3(1.28,0.46,0.53),"474539")
	lamp = SpotLight3D.new()
	add_child(lamp)
	lamp.position = Vector3(0,1.1,-half-0.12)
	lamp.spot_range = 34
	lamp.light_energy = 4
	lamp.light_color = Color("ffdfa8")
	cabin_light = OmniLight3D.new()
	add_child(cabin_light)
	cabin_light.position = Vector3(0,top-0.21,0)
	cabin_light.light_color = Color("ffd8a0")
	cabin_light.light_energy = 1.4
	cabin_light.omni_range = 6
	cabin_light.hide()

func slide(opening: float) -> void:
	for row in doors:
		row[0].position.z = row[1]+row[2]*opening*0.54

func occupy() -> void:
	cabin_light.show()
	if passengers.is_empty():
		var names := ["hector","traveler","resident","neighbor","fisherman","assistant"]
		for i in names.size():
			var actor := Rig.new()
			actor.character_id = ("rail_" if rail else "bus_")+names[i]
			actor.model_path = "res://assets/kits/cast/solis_"+names[i]+".glb"
			add_child(actor)
			passengers.append(actor)
			actor.play_animation("Idle")
			if i == 5:
				crew = actor
				actor.position = Vector3(0,floor_y+0.03,-half+2.85)
				actor.rotation.y = PI
				actor.play_animation("Interact")
			else:
				var x: float = (0.92 if rail else 0.71) * (-1 if i%2==0 else 1)
				var z: float = -half+2.25+[0,0,1,3,4][i]*1.16
				if i==0:
					z = -half+1.07
				actor.position = Vector3(x,floor_y+0.04,z)
				actor.set_seated(true,0.41)
	for actor in passengers:
		actor.show()
		actor.process_mode = Node.PROCESS_MODE_INHERIT

func perform(t: float) -> void:
	# Conductor checks the first rows, then steps back up the aisle.
	if not crew:
		return
	var progress := smoothstep(0.0,2.4,t)-smoothstep(4.2,7.0,t)
	crew.position.z = -half+2.85+1.16*progress
	crew.rotation.y = PI-0.9*progress
	var checking := t>=2.1 and t<=4.2
	if crew.field_pose:
		crew.field_pose.gesture = "reach"
		crew.field_pose.amount = smoothstep(2.1,2.6,t)-smoothstep(3.5,4.2,t)
	crew.play_animation("Interact" if checking else ("Walk" if t<2.1 else ("WalkBackward" if t>=4.2 and t<7 else "Idle")))
	if rail and passengers[1].field_pose:
		passengers[1].field_pose.gesture = "wave"
		passengers[1].field_pose.amount = smoothstep(4,4.6,t)-smoothstep(7,7.6,t)

func vacate() -> void:
	cabin_light.hide()
	# Retain the driver and riders when Wilhelm leaves. Freeze the seated
	# poses outside the ride to avoid ticking twelve additional rigs.
	perform(0.0)
	crew.play_animation("Idle")
	for actor in passengers:
		actor.process_mode = Node.PROCESS_MODE_DISABLED
