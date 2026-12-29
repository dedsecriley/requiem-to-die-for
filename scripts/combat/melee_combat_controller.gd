extends RefCounted
## Simulation-driven, bounded procedural poses. This owns only the combat overlay.
const DATA := "res://data/combat/melee_moveset_data.json"
enum State { NEUTRAL, ATTACK, GUARD, DODGE, STAGGER }
var actor: CharacterBody3D
var moves: Dictionary = {}
var state: int = State.NEUTRAL
var current: Dictionary = {}
var elapsed := 0.0
var guard_time := 0.0
var guarding := false
var buffered := ""
var buffer_time := 0.0
var idle_time := 0.0
var attack_serial := 0
var hitstop := 0.0
var chain: Dictionary = {}
var landed: Dictionary = {}
var previous_point := Vector3.INF
var weight := 0.0
var pose: Dictionary = {}
var lock_target: Node3D
var counter_ready := false

func _init(owner: CharacterBody3D) -> void:
	actor = owner
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for move: Dictionary in data.get("moves", []):
		moves[move.id] = move

func cancel() -> void:
	state = State.NEUTRAL
	current = {}
	buffered = ""
	buffer_time = 0
	guarding = false
	guard_time = 0
	hitstop = 0
	weight = 0
	pose = {}
	lock_target = null
	chain.clear()
	counter_ready = false
	if is_instance_valid(actor.rig) and actor.rig.field_pose:
		actor.rig.field_pose.combat_pose = {}

func request(group: String, weapon: Dictionary = {}) -> bool:
	if state in [State.ATTACK, State.DODGE] and elapsed < float(current.get("duration", 1)):
		if elapsed >= float(current.duration)*.48:
			buffered = group
			buffer_time = maxf(.26,float(current.duration)-elapsed+.05)
		return false
	var options: Array = []
	if group=="grapple" and weapon.get("kind") not in ["unarmed",null]: return false
	if group in ["light","heavy"] and weapon.get("kind") == "melee":
		options = weapon.get("moves", [])
	else:
		for id: String in moves:
			if moves[id].group == group and id != "counter_cross":
				options.append(id)
	if options.is_empty():
		return false
	var index := int(chain.get(group, 0)) % options.size()
	var id: String = options[index]
	if group == "light" and counter_ready:
		id = "counter_cross"
		counter_ready = false
	if start(id):
		chain[group] = index + 1
		return true
	return false

func start(id: String) -> bool:
	if not moves.has(id) or state in [State.ATTACK, State.DODGE, State.STAGGER] or not actor.is_on_floor():
		return false
	var move: Dictionary = moves[id]
	var cost := float(move.stamina)
	# Grapples commit only if a valid partner is in reach, not through a wall.
	if id in ["collar_clinch","judo_hip_throw","non_lethal_subdue"]:
		if not is_instance_valid(lock_target) or lock_target.get("target_kind") != "partner" or lock_target.global_position.distance_to(actor.global_position)>1.3:
			return false
		var ray := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP,lock_target.global_position+Vector3.UP,1|4,[actor.get_rid(),lock_target.get_rid()])
		if not actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return false
	if HealthSystem.stamina < cost:
		return false
	HealthSystem.consume_stamina(cost)
	current = move
	attack_serial += 1
	idle_time = 0
	elapsed = 0
	landed.clear()
	previous_point = Vector3.INF
	state = State.DODGE if move.group == "defense" else State.ATTACK
	return true

static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

# Cubic Hermite with symmetric tangents, bounded to the adjacent samples.
static func sample(move: Dictionary, fraction: float) -> Dictionary:
	var points: Array = move.samples
	var u := clampf(fraction, 0, 1) * (points.size()-1)
	var i := mini(floori(u), points.size()-2)
	var t := u-i
	var a: Dictionary = points[i]
	var b: Dictionary = points[i+1]
	var p: Dictionary = points[maxi(0,i-1)]
	var q: Dictionary = points[mini(points.size()-1,i+2)]
	var out: Dictionary = {}
	for name: String in a.joints:
		var v := _v(a.joints[name])
		var w := _v(b.joints[name])
		var m := (_v(b.joints[name])-_v(p.joints[name]))*.5
		var n := (_v(q.joints[name])-_v(a.joints[name]))*.5
		var value := (2*t*t*t-3*t*t+1)*v+(t*t*t-2*t*t+t)*m+(-2*t*t*t+3*t*t)*w+(t*t*t-t*t)*n
		out[name] = value.clamp(v.min(w),v.max(w))
	return {"joints":out,"yaw":lerpf(float(a.yaw),float(b.yaw),t),"drop":lerpf(float(a.drop),float(b.drop),t),"lean":lerpf(float(a.lean),float(b.lean),t)}

func update(delta: float, guard_pressed: bool, weapon: Dictionary) -> void:
	if guard_pressed and not guarding:
		guard_time = 0
		if weapon.get("id") in ["kabar","machete"] and state == State.NEUTRAL:
			start("blade_check")
	guarding = guard_pressed
	if guarding:
		guard_time += delta
	if buffer_time > 0:
		buffer_time -= delta
		if buffer_time <= 0: buffered = ""
	if state == State.STAGGER:
		elapsed += delta
		if elapsed >= .35: state = State.NEUTRAL
	elif state in [State.ATTACK, State.DODGE]:
		if hitstop > 0:
			hitstop = maxf(0,hitstop-delta)
		else:
			var before := elapsed / float(current.duration)
			elapsed += delta
			var t := minf(1,elapsed / float(current.duration))
			pose = sample(current,t)
			if state == State.ATTACK:
				_contact(before,t,weapon)
			if t >= 1:
				state = State.NEUTRAL
				var next := buffered
				buffered = ""
				if not next.is_empty(): request(next,weapon)
	else:
		state = State.GUARD if guarding else State.NEUTRAL
		pose = sample(moves.guard,0)
	if state == State.NEUTRAL:
		idle_time += delta
		if idle_time > 1.0: chain.clear()
	var active := state != State.NEUTRAL
	weight = move_toward(weight, 1.0 if active else 0.0,delta*9)
	if actor.rig and actor.rig.field_pose:
		pose["weight"] = weight
		pose["plant_feet"] = state == State.ATTACK or actor.get_real_velocity().slide(Vector3.UP).length()<.25
		actor.rig.field_pose.combat_pose = pose if weight > 0 else {}

func mobility() -> float:
	if state == State.ATTACK: return .15
	if state == State.STAGGER: return .15
	if state == State.GUARD: return .52
	return 1.0

func dodge_velocity() -> Vector3:
	if state != State.DODGE or current.get("id") != "backstep": return Vector3.ZERO
	var phase := elapsed/float(current.duration)
	return actor.rig.global_basis.z * (2.0*sin(PI*clampf(phase,0,1)))

func _contact(before: float, now: float, weapon: Dictionary) -> void:
	var joint: String = current.joint
	if joint.is_empty() or not actor.rig: return
	var point: Vector3 = actor.rig.combat_contact_point(joint,pose,weapon)
	if not previous_point.is_finite(): previous_point = point
	if now >= float(current.active[0]) and before <= float(current.active[1]):
		# Sample the swept volume, ray-check obstruction from the body for each candidate.
		var space := actor.get_world_3d().direct_space_state
		var sphere := SphereShape3D.new()
		sphere.radius = .115
		var steps := clampi(ceili(previous_point.distance_to(point)/.08),1,16)
		for i in range(steps+1):
			var at := previous_point.lerp(point,float(i)/steps)
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = sphere
			query.transform = Transform3D(Basis.IDENTITY,at)
			query.exclude = [actor.get_rid()]
			query.collision_mask = 2|16
			for hit: Dictionary in space.intersect_shape(query,12):
				var target: Node3D = hit.collider
				if not is_instance_valid(target) or not target.has_method("receive_combat_hit") or landed.has(target.get_instance_id()): continue
				if not target.is_sparring_target and not GameState.combat_authorized: continue
				var ray := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*1.05,at,1|4|16,[actor.get_rid(),target.get_rid()])
				if not space.intersect_ray(ray).is_empty(): continue
				landed[target.get_instance_id()] = true
				var direction := (target.global_position-actor.global_position).slide(Vector3.UP).normalized()
				if target.has_method("receive_combat_move"):
					target.receive_combat_move(current,direction)
				else:
					target.receive_combat_hit(float(current.damage),float(current.poise),direction,bool(current.subdue))
				hitstop = .035
				AudioManager.play_sfx("res://assets/audio/sfx/valley_impact.wav",false,-17)
	previous_point = point

func receive_attack(damage: float, direction: Vector3) -> bool:
	var facing: Vector3 = -actor.rig.global_basis.z if actor.rig else -actor.global_basis.z
	var front: bool = facing.dot(-direction) > .25
	if guarding and front and guard_time <= .180:
		counter_ready = true
		if state == State.GUARD: start("parry")
		return true
	if guarding and front:
		HealthSystem.consume_stamina(damage*.8)
		damage *= .25
	if GameState.combat_authorized:
		HealthSystem.apply_damage(damage,"combat",direction)
	state = State.STAGGER
	elapsed = 0
	current = {}
	return false
