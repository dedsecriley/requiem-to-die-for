extends Node3D
## Authored climbing path. Local +Z points away from the wall/ladder.
## Distances are metres. Geometry and movement use the same rung spacing.
@export var route_name := "Ladder"
@export var route_kind := "ladder"
@export var height := 3.2
@export var bottom_y := 0.08
@export var stand_off := 0.58
@export var landing_z := -0.98
@export var rung_spacing := 0.28
const REACH := 1.45
var occupant: CharacterBody3D

func length() -> float:
	return height + 0.06 - bottom_y + stand_off - landing_z

func climb_length() -> float:
	return height + 0.06 - bottom_y

func point_at(distance: float) -> Vector3:
	var d := clampf(distance, 0.0, length())
	if d <= climb_length():
		return to_global(Vector3(0, bottom_y+d, stand_off))
	return to_global(Vector3(0, height+0.06, stand_off-(d-climb_length())))

func nearest_end(point: Vector3) -> float:
	return 0.0 if point.distance_to(point_at(0.0)) <= point.distance_to(point_at(length())) else length()

func interaction_distance(actor: CharacterBody3D) -> float:
	var end := point_at(nearest_end(actor.global_position))
	var distance := actor.global_position.distance_to(end)
	if distance > REACH or absf(actor.global_position.y-end.y) > 0.45:
		return INF
	var ray := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP*1.15,end+Vector3.UP*1.15,1|4|16)
	ray.exclude = [actor.get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return INF
	return distance

func can_interact() -> bool:
	return not is_instance_valid(occupant)

func get_interaction_prompt() -> String:
	return "[E] Climb " + route_name

func interact(actor: CharacterBody3D) -> void:
	if can_interact() and interaction_distance(actor) < INF and actor.has_method("begin_climb"):
		actor.begin_climb(self)

func claim(actor: CharacterBody3D) -> bool:
	if not can_interact() or interaction_distance(actor) == INF:
		return false
	occupant = actor
	return true

func release(actor: CharacterBody3D) -> void:
	if occupant == actor: occupant = null


## Alternating contacts follow fixed rungs. The moving limb arcs away from the
## rail and settles onto the next rung; stationary contacts stay world-locked.
func ik_targets(distance: float) -> Dictionary:
	var targets := {}
	for side in [".L",".R"]:
		var sign_x := -1.0 if side == ".L" else 1.0
		var offset := 0.0 if side == ".L" else 0.5
		for limb in ["Wrist", "Foot"]:
			var cycle := distance/(2.0*rung_spacing) + offset
			var phase := fposmod(cycle,1.0)
			var swing := smoothstep(0.52,1.0,phase)
			var first_rung := (5.0 if limb == "Wrist" else 1.0) + floorf(cycle)*2.0 - offset*2.0
			var y := clampf(bottom_y + (first_rung + 2.0*swing)*rung_spacing, bottom_y+rung_spacing, height-0.04)
			var arc := sin(swing*PI)*0.12
			var x := sign_x*(0.07 if route_kind == "rope" else 0.23)
			if limb == "Foot": x = sign_x*(0.13 if route_kind == "rope" else 0.20)
			targets[limb+side] = to_global(Vector3(x,y+(0.055 if limb=="Foot" else 0.0),0.12+arc))
	return targets
