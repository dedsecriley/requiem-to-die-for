extends RefCounted
## PhysicsCharacterBridge — Connects CharacterBody3D locomotion to real Newtonian rigid-body pushing,
## slope normal projection, and velocity-proportional landing reactions.

const WILHELM_MASS_KG: float = 76.0
const MAX_PUSH_IMPULSE: float = 28.0


static func apply_rigid_body_pushes(character: CharacterBody3D, pre_move_vel: Vector3) -> int:
	if not is_instance_valid(character):
		return 0
	var pushes := 0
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
			var approach_speed := maxf(0.45, pre_move_vel.dot(push_dir))
			var impulse_mag := clampf(approach_speed * minf(rb.mass * 0.65, 14.0), 0.35, MAX_PUSH_IMPULSE)
			rb.sleeping = false
			var offset := col.get_position() - rb.global_position
			rb.apply_impulse(push_dir * impulse_mag, offset * 0.35)
			var tree := character.get_tree()
			var core := tree.root.get_node_or_null("EnginePhysicsCore") if tree else null
			if core:
				core.try_resolve_impact(character, rb, push_dir * approach_speed, WILHELM_MASS_KG, rb.mass, col.get_position(), 0.15)
			pushes += 1
	return pushes


static func slope_speed_factor(character: CharacterBody3D, move_dir: Vector3) -> float:
	if not is_instance_valid(character) or not character.is_on_floor():
		return 1.0
	var n := character.get_floor_normal()
	var grade := -move_dir.dot(Vector3(n.x, 0.0, n.z))
	return clampf(1.0 - grade * 0.28, 0.78, 1.12)
