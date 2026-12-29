extends Node3D
## Reusable physically believable interaction anchor for chairs, benches, sofas, beds,
## cafe seating, hospital examination tables, and workstations.
## Prevents air-sitting, clipping through furniture, wrong orientation, or double-occupancy.

enum AnchorKind { CHAIR, BENCH, SOFA, BED }

@export var anchor_kind: int = AnchorKind.CHAIR
@export var prompt_label: String = "Chair"
@export var sit_offset: Vector3 = Vector3(0.0, 0.0, 0.22)
@export var exit_offset: Vector3 = Vector3(0.0, 0.0, 0.72)
@export var heals_on_rest: bool = false

var occupant: Node3D = null


func can_interact() -> bool:
	return occupant == null


func get_interaction_prompt() -> String:
	if occupant != null:
		return ""
	if anchor_kind == AnchorKind.BED:
		return "[E] Rest on %s (Full Recovery)" % prompt_label if heals_on_rest else "[E] Lie Down (%s)" % prompt_label
	return "[E] Sit on %s" % prompt_label


func get_seat_world_transform() -> Transform3D:
	var xform := global_transform
	xform.origin = global_transform * sit_offset
	return xform


func get_exit_world_position() -> Vector3:
	return global_transform * exit_offset


func interact(actor: Node3D) -> void:
	if occupant != null:
		return
	if actor.has_method("enter_interaction_anchor"):
		occupant = actor
		actor.call("enter_interaction_anchor", self)


func release(actor: Node3D) -> void:
	if occupant == actor:
		occupant = null


func safe_exit(actor: CharacterBody3D, collider: CollisionShape3D, previous: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.collision_mask = actor.collision_mask
	query.exclude = [actor.get_rid()]
	var candidates := [get_exit_world_position(),previous]
	for i in 8:
		candidates.append(global_position+Vector3.RIGHT.rotated(Vector3.UP,i*PI/4)*1.2)
	for point: Vector3 in candidates:
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.32,point-Vector3.UP*0.48,1))
		if floor_hit.is_empty() or absf(floor_hit.position.y-global_position.y)>0.2:
			continue
		var feet: Vector3 = floor_hit.position+Vector3.UP*0.01
		query.transform = Transform3D(Basis.IDENTITY,feet+collider.position)
		var line := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.35,feet+Vector3.UP*1.35,17)
		if space.intersect_shape(query,1).is_empty() and space.intersect_ray(line).is_empty():
			return feet
	return Vector3.INF
