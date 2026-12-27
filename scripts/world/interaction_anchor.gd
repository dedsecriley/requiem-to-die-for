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
