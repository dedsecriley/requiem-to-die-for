extends CharacterBody3D
## Opt-in training or explicitly authorized opponents, never compulsory mission combat.
var is_sparring_target := true
var target_kind := "bag"
var title := "Heavy bag"
var health := 100.0
var poise := 50.0
var subdued := false
var player: CharacterBody3D
var training := false
var cooldown := 1.0
var telegraph := 0.0
var stagger := 0.0
var knockdown := 0.0
var rig: Node3D
var visual: Node3D
var sway := Vector3.ZERO
var reaction=preload("res://scripts/combat/impact_reaction.gd").new()

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2 | 4 | 8 | 16
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.7
	capsule.radius = .29
	col.shape = capsule
	col.position.y = .85
	add_child(col)
	if target_kind == "partner":
		rig = Node3D.new()
		rig.set_script(preload("res://scripts/character/character_rig.gd"))
		rig.character_id = "training_carlos"
		rig.model_path = "res://assets/kits/cast/solis_customer.glb"
		add_child(rig)
	else:
		visual = MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = .27
		mesh.bottom_radius = .27
		mesh.height = 1.25
		visual.mesh = mesh
		visual.position.y = 1.0
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("72513c") if target_kind=="bag" else Color("d8bb87")
		visual.material_override = material
		add_child(visual)
	add_to_group("combat_targets")

func can_interact() -> bool:
	return GameState.player_mode == GameState.PlayerMode.ON_FOOT and not CinematicDirector.is_playing and not CinematicDirector.is_previewing() and (is_sparring_target or GameState.combat_authorized)

func get_interaction_prompt() -> String:
	return "[E] Stop sparring" if training else "[E] Train with "+title

func interact(who: Node3D) -> void:
	if not can_interact() or not is_instance_valid(who) or not who.has_method("can_use_combat") or not who.can_use_combat(): return
	player = who as CharacterBody3D
	training = not training
	if training and is_sparring_target and (subdued or health < 100):
		health = 100
		poise = 50
		subdued = false
		stagger = 0
		knockdown=0
		reaction.clear()
	cooldown = 1.0
	telegraph = 0
	if player and player.melee:
		player.melee.lock_target = self if training else null

func receive_combat_hit(damage: float, impulse: float, direction: Vector3, non_lethal: bool) -> bool:
	if not can_interact() or subdued or not is_finite(damage) or damage<0 or not is_finite(impulse) or not direction.is_finite(): return false
	health = maxf(0,health-damage)
	poise = maxf(0,poise-maxf(0,impulse))
	sway += direction * minf(.2,impulse*.012)
	if target_kind == "partner":
		velocity += direction*minf(1.9,impulse*.05)
		stagger = .3 if poise>0 else .85
		telegraph = 0
		reaction.trigger(damage,direction,poise<=0 or health<=0 or non_lethal)
	if health <= 0 or non_lethal:
		subdued = true
		training = false
		stagger = 1.0
	return true

func receive_combat_move(move: Dictionary, direction: Vector3) -> void:
	if not receive_combat_hit(float(move.damage),float(move.poise),direction,bool(move.subdue)): return
	if target_kind != "partner" or (not is_sparring_target and not GameState.combat_authorized): return
	if move.id in ["judo_hip_throw","leg_sweep"] or poise <= 0:
		reaction.trigger(maxf(float(move.damage),20),direction,true)
		knockdown = 1.4
		stagger = 1.4
		velocity += direction*.45
	elif move.id == "collar_clinch":
		stagger = maxf(stagger,.65)
		velocity.x *= .2
		velocity.z *= .2


func _physics_process(delta: float) -> void:
	sway = sway.move_toward(Vector3.ZERO,delta*.7)
	if visual:
		visual.rotation.z = sway.x*.8
		visual.rotation.x = -sway.z*.8
		if subdued: visual.rotation.x = -.9
	if target_kind != "partner": return
	velocity.y -= 9.81*delta
	velocity.x = move_toward(velocity.x,0,delta*5)
	velocity.z = move_toward(velocity.z,0,delta*5)
	reaction.step(delta)
	if not can_interact(): telegraph=0
	stagger = maxf(0,stagger-delta)
	knockdown = maxf(0,knockdown-delta)
	poise = minf(50,poise+delta*7)
	if rig and rig.field_pose:
		rig.field_pose.collapse = move_toward(rig.field_pose.collapse,1.0 if subdued and not reaction.active() else 0.0,delta*1.6)
		rig.field_pose.impact_collapse=reaction.collapse_weight()
		rig.field_pose.impact_lean=reaction.lean_weight()
		var sk:Skeleton3D=rig.field_pose.get_skeleton()
		rig.field_pose.impact_direction=sk.global_basis.inverse()*reaction.direction if is_instance_valid(sk) else Vector3.ZERO
	if training and not subdued and stagger<=0 and not reaction.active() and can_interact() and is_instance_valid(player) and GameState.player_mode==GameState.PlayerMode.ON_FOOT and not CinematicDirector.is_playing and (is_sparring_target or GameState.combat_authorized):
		var direction := (player.global_position-global_position).slide(Vector3.UP)
		rig.rotation.y = lerp_angle(rig.rotation.y,atan2(-direction.x,-direction.z),1.0-exp(-delta*6))
		cooldown -= delta
		if direction.length()>3.5: training = false
		elif telegraph>0:
			telegraph -= delta
			if telegraph<=0:
				var q := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.2,player.global_position+Vector3.UP*1.2,1|4,[get_rid(),player.get_rid()])
				if player.can_use_combat() and direction.length()<1.35 and get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					if player.melee.receive_attack(7.0,direction.normalized(),is_sparring_target):
						stagger = .65
				cooldown = 1.4
		elif direction.length()>1.05:
			velocity.x = direction.normalized().x*.75
			velocity.z = direction.normalized().z*.75
		elif cooldown<=0:
			telegraph = .48
		if rig.field_pose:
			rig.field_pose.gesture = "strike" if telegraph>0 else ""
			rig.field_pose.amount = 1.0 if telegraph>0 else 0.0
			rig.field_pose.swing = 1.0-clampf(telegraph/.48,0,1)
	elif rig and rig.field_pose:
		rig.field_pose.gesture = ""
		rig.field_pose.amount = 0
	move_and_slide()
