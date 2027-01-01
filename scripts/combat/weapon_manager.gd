extends RefCounted
const CATALOG := "res://data/combat/weapons_catalog.json"
var actor: CharacterBody3D
var weapons: Array = []
var inventories: Dictionary = {}
var index := 0
var cooldown := 0.0
var reload_remaining := 0.0
var draw_remaining := 0.0
var aim_weight := 0.0
var recoil := 0.0
var flash_time := 0.0

func _init(owner: CharacterBody3D) -> void:
	actor = owner
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	weapons = data.weapons
	for spec: Dictionary in weapons:
		inventories[spec.id] = {"ammo":int(spec.get("capacity",0)),"reserve":int(spec.get("reserve",0))}

func equipped() -> Dictionary:
	return weapons[index]

func select(i: int) -> void:
	index = posmod(i,weapons.size())
	reload_remaining = 0
	aim_weight = 0
	recoil = 0
	var stats: Dictionary = MoralityManager.apply_combat_modifiers(equipped())
	draw_remaining = float(stats.draw_time)
	if actor.rig:
		actor.rig.equip_weapon_mesh(equipped())

func select_slot(slot: int) -> void:
	for step in range(1,weapons.size()+1):
		var candidate := (index+step)%weapons.size()
		if int(weapons[candidate].slot) == slot:
			select(candidate)
			return

func is_ranged() -> bool:
	return equipped().kind in ["firearm","launcher","throwable"]

func cancel_actions()->void:
	reload_remaining=0.0
	aim_weight=0.0
	recoil=0.0
	flash_time=0.0
	if actor.rig and is_instance_valid(actor.rig.muzzle_flash): actor.rig.muzzle_flash.hide()

func reload() -> bool:
	if not actor.can_use_combat(): return false
	var spec := equipped()
	var inv: Dictionary = inventories[spec.id]
	if not is_ranged() or reload_remaining > 0 or inv.ammo >= spec.capacity or inv.reserve <= 0:
		return false
	var stats: Dictionary = MoralityManager.apply_combat_modifiers(spec)
	reload_remaining = float(stats.reload_time)
	return true

func update(delta: float, aim: bool) -> void:
	cooldown = maxf(0,cooldown-delta)
	draw_remaining = maxf(0,draw_remaining-delta)
	recoil = move_toward(recoil,0,delta*5)
	flash_time = maxf(0,flash_time-delta)
	if actor.rig and is_instance_valid(actor.rig.muzzle_flash):
		actor.rig.muzzle_flash.visible = flash_time>0
	var stats: Dictionary = MoralityManager.apply_combat_modifiers(equipped())
	aim_weight = move_toward(aim_weight,1.0 if aim and is_ranged() else 0.0,delta/maxf(.05,float(stats.aim_time)))
	if reload_remaining > 0:
		reload_remaining = maxf(0,reload_remaining-delta)
		if reload_remaining <= 0:
			var spec := equipped()
			var inv: Dictionary = inventories[spec.id]
			var count := mini(int(spec.capacity)-int(inv.ammo),int(inv.reserve))
			inv.ammo += count
			inv.reserve -= count
	if actor.rig and actor.rig.field_pose:
		var field: SkeletonModifier3D = actor.rig.field_pose
		field.armed = is_ranged()
		field.aiming = aim_weight > .5
		field.recoil = recoil
		field.reload_blend = clampf(reload_remaining*4,0,1) if reload_remaining>0 else 0.0
		var camera: Camera3D = actor.fp_camera if actor.is_first_person else actor.player_camera
		if is_instance_valid(camera):
			field.aim_direction = (field.get_skeleton().global_basis.inverse()*-camera.global_basis.z).normalized()

func fire() -> bool:
	if not actor.can_use_combat() or not is_ranged() or draw_remaining > 0 or reload_remaining > 0 or cooldown > 0: return false
	var spec := equipped()
	var inv: Dictionary = inventories[spec.id]
	if inv.ammo <= 0: return false
	var camera: Camera3D = actor.fp_camera if actor.is_first_person else actor.player_camera
	if not is_instance_valid(camera): return false
	var space := actor.get_world_3d().direct_space_state
	var forward := -camera.global_basis.z
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position,camera.global_position+forward*70,EnginePhysicsCore.SHOT_MASK,[actor.get_rid()])
	var view_hit := space.intersect_ray(ray)
	var goal: Vector3 = view_hit.get("position",ray.to)
	var start: Vector3 = actor.global_position+Vector3.UP*1.25-actor.rig.global_basis.z*.35
	if is_instance_valid(actor.rig.weapon_mesh):
		var mesh: Node3D = actor.rig.weapon_mesh
		start = mesh.to_global(Vector3(0,.085,-float(spec.length)*.9))
	var clearance := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*1.2,start,EnginePhysicsCore.COVER_MASK,[actor.get_rid()])
	clearance.hit_from_inside = true
	if not space.intersect_ray(clearance).is_empty(): return false
	var dir: Vector3 = (goal-start).normalized()
	inv.ammo -= 1
	cooldown = .42 if spec.kind == "firearm" else .9
	recoil = 1
	flash_time = .045
	AudioManager.play_sfx(str(spec.audio),false,-17)
	if spec.kind in ["launcher","throwable"]:
		var projectile := Node3D.new()
		projectile.set_script(preload("res://scripts/combat/training_projectile.gd"))
		projectile.shooter = actor
		projectile.spec = spec
		projectile.velocity = dir*(13.0 if spec.kind=="launcher" else 7.0)+Vector3.UP*(.5 if spec.kind=="launcher" else 2.5)
		actor.get_parent().add_child(projectile)
		projectile.global_position = start
		return true
	var rng := RandomNumberGenerator.new()
	for i in int(spec.pellets):
		var spread := float(spec.spread)*(1.0 if aim_weight>.8 else 2.5)
		var shot: Vector3 = (dir+camera.global_basis.x*rng.randf_range(-spread,spread)+camera.global_basis.y*rng.randf_range(-spread,spread)).normalized()
		var physical_ray := PhysicsRayQueryParameters3D.create(start,start+shot*70,EnginePhysicsCore.SHOT_MASK,[actor.get_rid()])
		var hit := space.intersect_ray(physical_ray)
		if not hit.is_empty():
			var target: Node3D = hit.collider
			if spec.kind == "firearm" and target.has_method("receive_combat_hit") and (target.is_sparring_target or GameState.combat_authorized):
				target.receive_combat_hit(float(stats_damage(spec)),12.0,shot,false)
	return true

func stats_damage(spec: Dictionary) -> float:
	return float(spec.projectile_damage) # immutable, never changed by morality

func hud_text() -> String:
	var spec := equipped()
	if not is_ranged(): return str(spec.name)
	var inv: Dictionary = inventories[spec.id]
	return "%s  %d / %d%s" % [spec.name, inv.ammo,inv.reserve," · Reloading" if reload_remaining>0 else ""]
