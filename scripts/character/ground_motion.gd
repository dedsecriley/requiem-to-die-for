extends RefCounted
## Probe a full capsule path before lifting over a curb. Never climb a prop or person.
const MAX_RISE := 0.22

static func step(body: CharacterBody3D, delta: float) -> void:
	if not body.is_on_floor() or body.velocity.y > 0.01:
		return
	var forward := body.velocity.slide(Vector3.UP)*delta
	if forward.length_squared() < 0.000001:
		return
	var contact := KinematicCollision3D.new()
	var start := body.global_transform
	if not body.test_move(start,forward,contact):
		return
	if not contact.get_collider() is StaticBody3D or contact.get_normal().y >= cos(body.floor_max_angle):
		return
	var up := Vector3.UP*(MAX_RISE+0.012)
	if body.test_move(start,up) or body.test_move(start.translated(up),forward):
		return
	if not body.test_move(start.translated(up+forward),-up,contact):
		return
	var rise := up.y+contact.get_travel().y
	if rise < 0.001 or rise > MAX_RISE or not contact.get_collider() is StaticBody3D:
		return
	# A round capsule first contacts the lip at a steep angle. Confirm a
	# walkable tread beyond that lip, not just the edge of a tall wall.
	var at := contact.get_position()+forward.normalized()*0.035
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x,start.origin.y+up.y,at.z),Vector3(at.x,start.origin.y,at.z),1)
	var tread := body.get_world_3d().direct_space_state.intersect_ray(ray)
	if tread.is_empty() or tread.normal.y < cos(body.floor_max_angle) or tread.position.y-start.origin.y > MAX_RISE:
		return
	body.global_position.y = tread.position.y+0.001
