extends Node3D
## Optional survey sandbox. No scene transition or campaign save while practicing.
const FX := preload("res://scripts/world/impact_effects.gd")
var world
var gear := 0
var targets: Array[Node3D] = []
var rounds := [0,6,4]
var shots: Array[Dictionary] = []
var cooldown := 0.0
var info := Label.new()
var sight := Label.new()
var held := Node3D.new()
var wall: Node3D
var pad: RigidBody3D
var strikes := 0
var swing := 0.0
var active := false
var requested := false

func _ready() -> void:
	world = get_parent()
	world.hud.context_label(info)
	info.add_theme_color_override("font_color",Color("#fff2c9"))
	info.add_theme_constant_override("outline_size",5)
	world.hud.add_child(sight)
	sight.text = "+"
	sight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sight.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sight.hide()
	add_child(held)
	held.position = Vector3(0.32,-0.24,-0.55)
	held.hide()
	GameState.mode_changed.connect(_mode)

func _mode(mode: int) -> void:
	if mode != GameState.PlayerMode.ON_FOOT:
		stop()

func available() -> bool:
	return not world.village.inside and not world.player.boarding and GameState.player_mode == GameState.PlayerMode.ON_FOOT and world.hud._is_map_available() and not world.hud.navigation.expanded and not get_tree().paused

func begin() -> void:
	if world.street.enabled: world.street.enable(false)
	if active or not available() or world.player._active_anchor: return
	active = true
	targets.clear()
	for npc in world.get_children():
		if npc.has_method("take_impact"): targets.append(npc)
	GameState.combat_authorized = true
	rounds = [0,6,4]
	cooldown = 0
	if not is_instance_valid(wall):
		wall = preload("res://scripts/world/destructible_wall.gd").new()
		wall.position = world._ground(Vector2(9,77))
		world.add_child(wall)
	else:
		wall.reset_wall()
	pad = preload("res://scripts/world/movable_prop.gd").new()
	pad.position = world._ground(Vector2(11,87),0.42)
	pad.prop_mass_kg = 9.0
	pad.prop_color = Color("#98593f")
	world.add_child(pad)
	strikes = 0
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
	if is_instance_valid(pad): pad.queue_free()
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
	if active and gear==1 and cooldown>0.31: return
	if swing > 0: reset_swing()
	gear = kind
	if world.player.rig.field_pose:
		var pose = world.player.rig.field_pose
		pose.armed = gear==2
		pose.aiming = gear==2
		pose.throwing = gear==1
		pose.toss = 0
		pose.recoil = 0
	requested = false
	world.player.set_meta("armed",gear != 0)
	for child in held.get_children(): child.queue_free()
	held.visible = kind > 0
	if kind > 0:
		var item := model(kind)
		held.add_child(item)
		var decor = preload("res://scripts/world/station_outdoors.gd")
		if kind==1:
			decor.part(held,Vector3(0,0.096,0),Vector3(0.045,0.048,0.08),Color("#40443a"))
		else:
			item.position.y = 0.095
			for z in [-0.35,0.34]:
				decor.part(held,Vector3(0,0.095,z),Vector3(0.17,0.17,0.065),Color("#323836"))
			for z in [0,-0.27]:
				decor.part(held,Vector3(0,0,z),Vector3(0.06,0.16,0.07),Color("#463629"))
			decor.part(held,Vector3(0,0.21,-0.18),Vector3(0.035,0.09,0.03),Color("#292924"))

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
	if gear>0:
		var player = world.player
		var pose = player.rig.field_pose
		pose.toss = clampf(1-cooldown/0.6,0,1) if cooldown>0 else 0.0
		pose.recoil = clampf((cooldown-0.36)*4,0,1)
		player.rig.rotation.y = player.camera_pivot.rotation.y
		var sk: Skeleton3D = player.rig._skeleton
		held.global_basis = player.camera_pivot.global_basis
		held.global_position = sk.to_global(sk.get_bone_global_pose(sk.find_bone("Wrist.R")).origin)
		if player.is_first_person:
			held.global_position = player.camera_pivot.to_global(Vector3(0.24,-0.25,-0.56+pose.recoil*0.06))
		held.visible = (gear==2 or rounds[gear]>0 and cooldown<0.12 or cooldown>0.31)
		sight.modulate = Color("#ee935b") if rounds[gear]<=0 else Color.WHITE
	info.visible = available() and not world.street.enabled
	sight.visible = info.visible and gear > 0
	info.text = "U  Weapons     I  Street events     5  Eat     6  Tea     7  Medicine" if not active else "[U] End   [Z] Grenade %d   [X] Rocket %d   [0] Holster   •   %s" % [rounds[1],rounds[2],["Unarmed","Grenade" if rounds[1]>0 else "Empty · X switch","Launcher" if rounds[2]>0 else "Empty · Z switch"][gear]]

func reset_swing() -> void:
	swing = 0
	world.player.rig.field_pose.gesture = ""
	world.player.rig.field_pose.amount = 0
	world.player.rig.field_pose.swing = 0.0


func step_swing(delta: float) -> void:
	var previous := swing
	swing = maxf(0,swing-delta)
	world.player.rig.field_pose.amount = sin(PI*swing/0.4)
	world.player.rig.field_pose.swing = 1.0 - smoothstep(0.2, 0.4, swing)
	# Resolve contact once, even if one physics tick spans the whole window.
	if previous > 0.2 and swing <= 0.2 and is_instance_valid(pad):
		for npc in world.get_children():
			if not npc.has_method("take_impact"): continue
			var offset: Vector3 = npc.position-world.player.position
			if offset.length()<1.65 and -world.player.rig.global_basis.z.dot(offset.normalized())>0.58 and trace(world.player.position+Vector3.UP,npc.position+Vector3.UP).is_empty():
				npc.take_impact(world.player.position,28)
				alert(world.player.position)
				break
		var hand: Vector3 = world.player.global_position+Vector3.UP*0.6
		var toward := pad.global_position-hand
		var forward: Vector3 = -world.player.rig.global_basis.z
		if toward.length() < 1.7 and forward.dot(toward.normalized()) > 0.62:
			var hit := trace(hand,pad.global_position)
			if hit.get("collider") == pad:
				strikes += 1
				pad.apply_central_impulse(forward*18+Vector3.UP*3)
				AudioManager.play_sfx("res://assets/audio/sfx/wood_door_close.wav",true,-12)
	if swing <= 0: reset_swing()


func fire() -> void:
	if not active or not GameState.combat_authorized or not available() or cooldown > 0 or (gear != 0 and rounds[gear] <= 0): return
	if gear == 0:
		if HealthSystem.stamina < 8: return
		HealthSystem.consume_stamina(8)
		swing = 0.4
		cooldown = 0.52
		world.player.rig.rotation.y = world.player.camera_pivot.rotation.y
		world.player.rig.field_pose.gesture = "strike"
		return
	var cam := get_viewport().get_camera_3d()
	if not cam: return
	var start: Vector3 = world.player.global_position+Vector3.UP*1.35
	var ray := cam.project_ray_normal(get_viewport().get_visible_rect().size/2)
	var aim := trace(cam.global_position,cam.global_position+ray*70)
	var target: Vector3 = aim.get("position",cam.global_position+ray*70)
	var best := cam.global_position.distance_to(target)
	for npc in targets:
		if not is_instance_valid(npc) or not npc.visible or npc.down>0: continue
		var center: Vector3 = npc.position+Vector3.UP
		var along := (center-cam.global_position).dot(ray)
		if along<=0 or along>=best: continue
		var offset := center-(cam.global_position+ray*along)
		if Vector2(offset.x,offset.z).length()<0.4 and absf(offset.y)<0.82:
			target = center
			best = along
	var velocity := start.direction_to(target)*(12.0 if gear == 1 else 29.0)
	if gear == 1:
		var flight := clampf(start.distance_to(target)/12,0.35,1.35)
		velocity = (target-start).limit_length(16)/flight+Vector3.UP*(5*flight)
	alert(start)
	AudioManager.play_sfx("res://assets/audio/sfx/"+("metal_drop.wav" if gear==1 else "valley_burst.wav"),true,-12)
	var mesh := model(gear)
	add_child(mesh)
	mesh.global_position = start
	if gear == 2:
		mesh.scale *= 0.55
		mesh.look_at(start+velocity)
		mesh.rotate_object_local(Vector3.RIGHT,PI/2)
	mesh.visible = gear==2
	shots.append({"delay":0.28 if gear==1 else 0.0,"mesh":mesh,"v":velocity,"life":1.65 if gear == 1 else 3.0,"kind":gear})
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
	if swing > 0: step_swing(delta)
	if requested:
		requested = false
		fire()
	for i in range(shots.size()-1,-1,-1):
		var s := shots[i]
		if s.delay>0:
			s.delay -= delta
			if s.delay>0: continue
			s.mesh.visible = true
			s.mesh.global_position = world.player.global_position+Vector3.UP*1.45
		s.life -= delta
		var pos: Vector3 = s.mesh.global_position
		if s.kind == 1: s.v.y -= 10*delta
		var dest: Vector3 = pos+s.v*delta
		var hit := trace(pos,dest)
		for npc in targets:
			if not is_instance_valid(npc) or not npc.visible or npc.down>0: continue
			var center: Vector3 = npc.position+Vector3.UP*0.95
			var closest := Geometry3D.get_closest_point_to_segment(center,pos,dest)
			var diff := closest-center
			if absf(diff.y)<0.83 and Vector2(diff.x,diff.z).length()<0.37 and hit.is_empty():
				hit = {"position":closest,"normal":-s.v.normalized()}
				break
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

func alert(source: Vector3) -> void:
	for npc in world.get_children():
		if npc.has_method("hear_danger"): npc.hear_danger(source,32)
