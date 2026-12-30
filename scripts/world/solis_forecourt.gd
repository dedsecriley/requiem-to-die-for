extends RefCounted
## Small workshop fixtures share a finish and draw call per batch.

static func build(world, road: Node3D, cafe: Node3D) -> void:
	var frontage = preload("res://scripts/world/market_frontage.gd")
	var jade = world._make_mat(Color("20534c"))
	var ivory = world._make_mat(Color("f8dc9b"))
	var oxide = world._make_mat(Color("a13c27"))
	var posts := []
	var paint := []
	var caps := []
	# Narrow reflector strips sit on the existing guardrail, outside the lane.
	for z in range(42,220,14):
		for end in [-5.3,5.3]:
			paint.append([Vector3(-5.88,0.84,z+end),Vector3(0.05,0.22,0.34)])
	for side in [-1,1]:
		var z: float = 137.8 + 1.35*side
		posts.append([Vector3(8.4,1.93,z),Vector3(0.11,3.78,0.11)])
		caps.append([Vector3(8.4,0.77,z),Vector3(0.23,0.13,0.23)])
		paint.append([Vector3(6.82,0.057,137.8+side*2.62),Vector3(2.38,0.009,0.094)])
	posts.append([Vector3(8.4,3.82,137.8),Vector3(3.36,0.18,4.18)])
	caps.append([Vector3(8.4,3.98,137.8),Vector3(3.4,0.16,4.22)])
	paint.append([Vector3(6.7,3.65,137.8),Vector3(0.08,0.42,4.18)])
	frontage.boards(road,jade,posts,100.0)
	frontage.boards(road,oxide,caps,100.0)
	frontage.boards(road,ivory,paint,100.0)
	var label := Label3D.new()
	label.text = "SOLÍS   •   GASOLINA"
	label.position = Vector3(6.64,3.65,137.8)
	label.rotation.y = -PI/2
	label.font_size = 84
	label.pixel_size = 0.0034
	label.modulate = Color("19413c")
	label.outline_size = 0
	label.visibility_range_end = 55
	road.add_child(label)
	# Shelf behind the service counter, clear of both workshop bays.
	if cafe:
		frontage.boards(cafe,jade,[
			[Vector3(0,1.4,3.06),Vector3(4.2,0.08,0.42)],
			[Vector3(0,2.75,3.06),Vector3(4.2,0.08,0.42)]])
		for side in [-1,1]:
			world._add_prop(cafe,"res://assets/kits/home/Houseplant_1.glb",Vector3(1.66*side,1.44,3.03),0,0.48)
		lamp(cafe,Vector3(0,3.36,0),5.2)
	for side in [-1,1]:
		world._plant(road,"Fern_1",Vector3(11.6,0.05,145+side*8.2),0.92,side*45)
	lamp(road,Vector3(8.4,3.53,137.8),5.5)
	lamp(road,Vector3(16.4,3.65,142.4),6.6)


static func lamp(parent: Node3D, at: Vector3, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color("ffdab0")
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 32
	light.distance_fade_length = 12
	light.shadow_enabled = false
	parent.add_child(light)
	var update := func(_hour, _clock):
		if is_instance_valid(light):
			light.light_energy = 2.4*(1.0-TimeWeatherManager.daylight())
			light.visible = light.light_energy > 0.02
	update.call(0,"")
	TimeWeatherManager.time_changed.connect(update)
	parent.tree_exiting.connect(func(): TimeWeatherManager.time_changed.disconnect(update),CONNECT_ONE_SHOT)
