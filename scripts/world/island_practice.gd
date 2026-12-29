extends Node3D
## Optional survey sandbox. No scene transition or campaign save while practicing.
const FX := preload("res://scripts/world/impact_effects.gd")
var world
var gear := 0
var rounds := [0,6,4]
var shots: Array[Dictionary] = []
var cooldown := 0.0
var info := Label.new()
var sight := Label.new()
var held := Node3D.new()
var wall: Node3D
var active := false
var requested := false

func _ready() -> void:
	world = get_parent()
	world.hud.add_child(info)
	info.position = Vector2(24,138)
	info.add_theme_color_override("font_color",Color("#fff2c9"))
	info.add_theme_constant_override("outline_size",5)
	world.hud.add_child(sight)
	sight.text = "+"
	sight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sight.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sight.hide()
	world.player.camera_pivot.add_child(held)
	held.position = Vector3(0.32,-0.24,-0.55)
	held.hide()
	GameState.mode_changed.connect(_mode)

func _mode(mode: int) -> void:
	if mode != GameState.PlayerMode.ON_FOOT:
		stop()

func available() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT and world.hud._is_map_available() and not world.hud.navigation.expanded and not get_tree().paused

func begin() -> void:
	if active or not available(): return
	active = true
	GameState.combat_authorized = true
	rounds = [0,6,4]
	cooldown = 0
	if not is_instance_valid(wall):
		wall = preload("res://scripts/world/destructible_wall.gd").new()
		wall.position = world._ground(Vector2(9,77))
		world.add_child(wall)
	else:
		wall.reset_wall()
	world.player.face_destination(wall.global_position+Vector3.UP)
	equip(1)

func stop() -> void:
	if not active: return
	active = false
	requested = false
	equip(0)
	GameState.combat_authorized = false
	for shot in shots: shot.mesh.queue_free()
	shots.clear()
	if is_instance_valid(wall):
		wall.queue_free()
		wall = null

func model(kind: int) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	if kind == 1:
		var ball := SphereMesh.new()
		ball.radius = 0.09
		ball.height = 0.21
		obj.mesh = ball
	else:
		var tube := CylinderMesh.new()
		tube.top_radius = 0.075
		tube.bottom_radius = 0.1
		tube.height = 0.85
		obj.mesh = tube
		obj.rotation.x = PI/2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#747547") if kind == 1 else Color("#5f5950")
	obj.material_override = mat
	return obj

func equip(kind: int) -> void:
	gear = kind
	requested = false
	world.player.set_meta("armed",gear != 0)
	for child in held.get_children(): child.queue_free()
	held.visible = kind > 0
	if kind > 0: held.add_child(model(kind))

func _unhandled_input(event: InputEvent) -> void:
	if not available(): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_U:
			if active: stop()
			else: begin()
		elif active:
			match event.keycode:
				KEY_Z: equip(1)
				KEY_X: equip(2)
				KEY_0: equip(0)
	if active and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		requested = true

func _process(_delta: float) -> void:
	info.visible = available()
	sight.visible = info.visible and gear > 0
	info.text = "[U] Start practice" if not active else "[U] End   [Z] Grenade %d   [X] Rocket %d   [0] Holster   •   %s" % [rounds[1],rounds[2],["Unarmed","Grenade","Rocket"][gear]]

func fire() -> void:
	if not active or not GameState.combat_authorized or not available() or cooldown > 0 or gear == 0 or rounds[gear] <= 0: return
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var start: Vector3 = world.player.global_position+Vector3.UP*1.35
	var ray := cam.project_ray_normal(get_viewport().get_visible_rect().size/2)
	var aim := trace(cam.global_position,cam.global_position+ray*70)
	var target: Vector3 = aim.get("position",cam.global_position+ray*70)
	var velocity := start.direction_to(target)*(12.0 if gear == 1 else 29.0)
	if gear == 1: velocity.y += 3.9
	var mesh := model(gear)
	add_child(mesh)
	mesh.global_position = start
	if gear == 2:
		mesh.scale *= 0.55
		mesh.look_at(start+velocity)
		mesh.rotate_object_local(Vector3.RIGHT,PI/2)
	shots.append({"mesh":mesh,"v":velocity,"life":1.65 if gear == 1 else 3.0,"kind":gear})
	rounds[gear] -= 1
	cooldown = 0.6

func trace(a: Vector3,b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a,b,0xffffffff,[world.player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

func _physics_process(delta: float) -> void:
	if not active: return
	if not GameState.combat_authorized:
		stop()
		return
	cooldown = maxf(0,cooldown-delta)
	if requested:
		requested = false
		fire()
	for i in range(shots.size()-1,-1,-1):
		var s := shots[i]
		s.life -= delta
		var pos: Vector3 = s.mesh.global_position
		if s.kind == 1: s.v.y -= 10*delta
		var dest: Vector3 = pos+s.v*delta
		var hit := trace(pos,dest)
		if not hit.is_empty():
			dest = hit.position+hit.normal*0.06
			if s.kind == 1: s.v = s.v.bounce(hit.normal)*0.42
			else: s.life = 0
		s.mesh.global_position = dest
		if s.life <= 0:
			if s.kind == 1 or not hit.is_empty():
				FX.blast(world,dest,4.8 if s.kind == 1 else 6.0)
			s.mesh.queue_free()
			shots.remove_at(i)
