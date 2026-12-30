extends Node3D
## A bounded, scene-owned water surface. No collision plane at the surface.
## Surface height and flow can be shared with future watercraft.
@export var extent := Vector2(100, 100)
@export var flow := Vector3.ZERO

func _ready() -> void:
	add_to_group("water_volumes")

func contains_horizontal(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= extent.x * 0.5 and absf(local.z) <= extent.y * 0.5

func surface_at(point: Vector3) -> float:
	return global_position.y if contains_horizontal(point) else -INF

func flow_at(_point: Vector3) -> Vector3:
	return flow

static func at(tree: SceneTree, point: Vector3) -> Node3D:
	var best: Node3D = null
	var height := -INF
	for volume in tree.get_nodes_in_group("water_volumes"):
		if not is_instance_valid(volume) or not volume.is_inside_tree():
			continue
		var surface: float = volume.surface_at(point)
		if surface > height:
			best = volume
			height = surface
	return best
