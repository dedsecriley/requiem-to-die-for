extends RefCounted
## PhysicsCharacterBridge — Connects CharacterBody3D locomotion to real Newtonian rigid-body pushing,
## slope normal projection, and velocity-proportional landing reactions.

const WILHELM_MASS_KG: float = 76.0
const MAX_PUSH_IMPULSE: float = 28.0


static func apply_rigid_body_pushes(character: CharacterBody3D, pre_move_vel: Vector3) -> int:
	if not is_instance_valid(character):
		return 0
	var contacts := {}
	var count := character.get_slide_collision_count()
	for i in count:
		var col := character.get_slide_collision(i)
		if col == null:
			continue
		var collider := col.get_collider()
		if collider is RigidBody3D and not (collider is VehicleBody3D):
			var rb := collider as RigidBody3D
			var push_dir := -col.get_normal()
			push_dir.y = 0.0
			if push_dir.length_squared() < 0.0001:
				continue
			push_dir = push_dir.normalized()
			if rb.freeze:
				continue
			var closing := (pre_move_vel - col.get_collider_velocity()).dot(push_dir)
			if closing <= 0.01 or (contacts.has(rb) and contacts[rb].speed >= closing):
				continue
			contacts[rb] = {"speed": closing, "dir": push_dir, "point": col.get_position()}
	for body: RigidBody3D in contacts:
		var hit: Dictionary = contacts[body]
		var impulse := minf(hit.speed * minf(body.mass * 0.65, 14.0), MAX_PUSH_IMPULSE)
		body.sleeping = false
		body.apply_impulse(hit.dir * impulse, (hit.point - body.global_position) * 0.35)
		var core := character.get_node_or_null("/root/EnginePhysicsCore")
		if core:
			core.try_resolve_impact(character, body, hit.dir * hit.speed, WILHELM_MASS_KG, body.mass, hit.point, 0.15)
	return contacts.size()


static func slope_speed_factor(character: CharacterBody3D, move_dir: Vector3) -> float:
	if not is_instance_valid(character) or not character.is_on_floor():
		return 1.0
	var n := character.get_floor_normal()
	var grade := -move_dir.dot(Vector3(n.x, 0.0, n.z))
	return clampf(1.0 - grade * 0.28, 0.78, 1.12)
