extends RefCounted
## Four equal displaced volumes. Local sample points are keel heights.
## The caller supplies effective sealed volume in m³ and the draft in m.
const Water := preload("res://scripts/world/water_volume.gd")

static func apply(body: RigidBody3D, points: Array[Vector3], draft: float, volume: float) -> float:
	var wet := 0.0
	for local in points:
		var offset := body.global_basis*local
		var p := body.global_position+offset
		var water := Water.at(body.get_tree(),p)
		if water == null: continue
		var depth: float = water.surface_at(p)-p.y
		if depth <= 0.0: continue
		var fraction := clampf(depth/draft,0,1)
		var portion := fraction/points.size()
		var velocity := body.linear_velocity+body.angular_velocity.cross(offset-body.global_basis*body.center_of_mass)
		var relative: Vector3 = velocity-water.flow_at(p)
		var lift := Vector3.UP*1000.0*body.get_gravity().length()*volume
		# Limit drag acceleration during fast entry so it cannot reverse the hull in one tick.
		var drag := (-relative*(1.5+.25*relative.length())).limit_length(48.0)*body.mass
		body.apply_force((lift+drag)*portion,offset)
		wet += portion
	return wet
