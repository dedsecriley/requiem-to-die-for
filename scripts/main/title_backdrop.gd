extends Node3D
## Isolated, decorative diorama; never loads gameplay or mutates campaign state.
var camera: Camera3D
var elapsed := 0.0
var sun: DirectionalLight3D

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#455e60")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#9bb6ad")
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var slot := SaveManager.latest_checkpoint()
	var record := SaveManager.read_payload(slot) if not slot.is_empty() else {}
	var complete := str(record.get("world_state",{}).get("stage","")) == "complete"
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28,-60,0)
	sun.light_color = Color("#eaca9a") if complete else Color("#efab73")
	sun.light_energy = 1.25 if complete else 0.65
	sun.shadow_enabled = true
	add_child(sun)
	box(Vector3(0,-0.18,0),Vector3(100,0.3,100),Color("#4b5750"),0.65)
	box(Vector3(4.5,1.65,-4),Vector3(8,3.3,0.25),Color("#67746a"))
	box(Vector3(8.5,1.65,-1.5),Vector3(0.25,3.3,5),Color("#55665c"))
	box(Vector3(4.5,3.4,-1.5),Vector3(8.5,0.3,5.6),Color("#826650"))
	for x in [0.6,8.3]:
		box(Vector3(x,1.65,1.3),Vector3(0.2,3.3,0.2),Color("#bd9b67"))
	box(Vector3(6.7,1.0,-3.65),Vector3(2.8,0.2,0.55),Color("#695344"))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(4.8,2.7,-1)
	lamp.light_color = Color("#ffbf72")
	lamp.light_energy = 4
	lamp.omni_range = 8
	add_child(lamp)
	model("res://assets/vehicles/mateo_sedan_1974.glb",Vector3(4,0,2.3),-18)
	# A workshop clock shows the saved hour, independent of campaign simulation.
	var dial := MeshInstance3D.new()
	var face := CylinderMesh.new()
	face.top_radius = 0.38
	face.bottom_radius = 0.38
	face.height = 0.055
	dial.mesh = face
	dial.position = Vector3(6.7,2.36,-3.80)
	dial.rotation.x = PI/2
	add_child(dial)
	for tick in 12:
		var spoke := Vector3.UP.rotated(Vector3.FORWARD,TAU*tick/12.0)
		box(dial.position+spoke*0.31+Vector3.BACK*0.04,Vector3(0.031,0.031,0.012),Color("252a24"))
	var hour := float(record.get("world_state",{}).get("hour",17.0))
	for angle in [hour*TAU/12.0,fmod(hour,1.0)*TAU]:
		var length := 0.19 if angle == hour*TAU/12.0 else 0.28
		box(dial.position+Vector3.UP.rotated(Vector3.FORWARD,angle)*length*0.5+Vector3.BACK*0.05,Vector3(0.024,length,0.014),Color("242920"))
		get_child(-1).rotation.z = -angle
	for i in 7:
		box(Vector3(1.5+i*0.63,2.46,-3.72),Vector3(0.48,0.81,0.24),Color("677875"))
		box(Vector3(1.5+i*0.63,2.34,-3.58),Vector3(0.18,0.025,0.04),Color("bbab80"),0.5)
	for i in 4:
		box(Vector3(6.2+i*0.23,1.25,-3.64),Vector3(0.14,0.3,0.14),Color("975631") if i%2 else Color("374f4b"))
	for p in [Vector3(-4,0,-6),Vector3(11,0,-5),Vector3(10,0,6)]:
		model("res://assets/props/palm_tree.glb",p,0)
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(-0.9,2.6,12)
	camera.look_at(Vector3(0.8,1.5,-1))
	camera.fov = 49
	camera.current = true

func box(pos: Vector3, size: Vector3, color: Color, metallic := 0.0) -> void:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.45 if metallic > 0.0 else 0.9
	mesh.material = mat
	m.mesh = mesh
	m.position = pos
	add_child(m)

func model(path: String, pos: Vector3, angle: float) -> void:
	var scene := load(path) as PackedScene
	if scene:
		var node := scene.instantiate() as Node3D
		if node:
			add_child(node)
			node.position = pos
			node.rotation_degrees.y = angle

func _process(delta: float) -> void:
	if not AccessibilityManager.reduced_motion and is_instance_valid(camera):
		elapsed += delta
		camera.position.x = -0.9 + sin(elapsed * 0.12) * 0.18
		camera.look_at(Vector3(0.8,1.5,-1))
