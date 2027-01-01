extends RefCounted
## Sierra del Viento. Coordinates are shared by atlas, terrain and survey posts.
const DETAIL: Image = preload("res://assets/environment/isla/viento_detail.png")
const START := 40.0
const END := 440.0
const RISE := 226.0

static func trail_z(x: float) -> float:
	var t := clampf((x-START)/(END-START),0,1)
	return -624.0-80.0*t-24.0*sin(TAU*t)

static func distance_to_trail(p: Vector2) -> float:
	var x := clampf(p.x,START,END)
	return p.distance_to(Vector2(x,trail_z(x)))

static func relief(p: Vector2) -> float:
	if p.y > -500 or p.y < -920 or p.x < -200 or p.x > 850: return 0.0
	var x := p.x
	var z := p.y
	var inland := smoothstep(-920,-780,z)*(1.0-smoothstep(-674,-492,z+18*sin(x*.037)+12*cos(x*.084)))
	# Fade out before the road between the coach stop and Cloud Hill.
	var toe := -620.0+clampf(x,0,310)*140.0/310.0
	inland *= 1.0-smoothstep(toe-68.0,toe-18.0,z)
	var fold := sin(x*.041+sin(z*.053)*1.3)*cos(z*.058)+.44*sin(x*.112+z*.079)
	var ridge := 1.0-smoothstep(0,1,Vector2((x-418)/365,(z+707)/241).length())
	var spur := 1.0-smoothstep(0,1,Vector2((x-606)/228,(z+624)/199).length())
	var west := 1.0-smoothstep(0,1,Vector2((x-92)/243,(z+765)/142).length())
	var natural := inland * maxf(maxf(245*ridge,147*spur),102*west) * (1.0+0.145*fold)
	var distance := distance_to_trail(p)
	# Band-limited gullies fade out before the path, road and coast.
	var uv := (p + Vector2(192,960)) / 4.0
	if natural > 1.0 and distance > 18.0 and uv.x >= 0 and uv.x < 256 and uv.y >= 0 and uv.y < 128:
		var ix := floori(uv.x)
		var iz := floori(uv.y)
		var u := uv.x - ix
		var a := lerpf(DETAIL.get_pixel(ix,iz).r, DETAIL.get_pixel(ix+1,iz).r, u)
		var b := lerpf(DETAIL.get_pixel(ix,iz+1).r, DETAIL.get_pixel(ix+1,iz+1).r, u)
		var detail := lerpf(a,b,uv.y-iz) - 128.0/255.0
		natural += detail * 28.0 * smoothstep(1,48,natural) * smoothstep(18,56,distance)
	if distance >= 66.0: return natural
	var t := clampf((x-START)/(END-START),0,1)
	var profile := RISE * (0.8*t+0.2*smoothstep(0,1,t))
	return lerpf(profile,natural,smoothstep(12,66,distance)) * (1.0-smoothstep(toe-18.0,toe-8.0,z))

static func mark_trail(parent: Node3D, geography: RefCounted) -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color("664736")
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ffb339")
	for i in 21:
		var x := START+i*20.0
		var p := Vector2(x,trail_z(x)+2.6)
		var post := Node3D.new()
		post.name = "VientoPost%d" % i
		post.position = Vector3(x,geography.height(p),p.y)
		parent.add_child(post)
		for band in 2:
			var part := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(.15,1.85,.15) if band == 0 else Vector3(.16,.24,.16)
			box.material = timber if band == 0 else paint
			part.mesh = box
			part.position.y = .34 if band == 0 else 1.07
			post.add_child(part)
		if i in [0,10,20]:
			var label := Label3D.new()
			label.text = ["Sierra del Viento  ·  Summit trail","Saddle  ·  Halfway","Mirador del Viento"][i/10]
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.position.y = 1.65
			label.visibility_range_end = 42
			label.pixel_size = .005
			post.add_child(label)
