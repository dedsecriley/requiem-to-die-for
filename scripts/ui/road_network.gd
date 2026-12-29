extends RefCounted
## Weighted, undirected road centerline graph. Access segments never masquerade as roads.
var nodes: Array[Vector2] = []
var edges: Array = []
var max_access := 35.0

func _init(points: Array = [], links: Array = [], access := 35.0) -> void:
	for p in points:
		nodes.append(Vector2(float(p[0]), float(p[1])))
	edges = links
	max_access = access

static func town() -> RefCounted:
	return load("res://scripts/ui/road_network.gd").new([[0,-5],[0,26],[0,235],[-5,26],[49,26]], [[0,1],[1,2],[1,3],[1,4]])

func snap(p: Vector2) -> Dictionary:
	var best := {"distance": INF}
	for i in edges.size():
		var e: Array = edges[i]
		var q := Geometry2D.get_closest_point_to_segment(p, nodes[e[0]], nodes[e[1]])
		var d := p.distance_to(q)
		if d < best.distance:
			best = {"edge": i, "point": q, "distance": d}
	return best

func route(start: Vector2, finish: Vector2) -> Dictionary:
	var missing := {"points": [], "distance": 0.0, "turn_hint": "No road access", "access_distance": 0.0}
	if not start.is_finite() or not finish.is_finite():
		return missing
	var a := snap(start)
	var b := snap(finish)
	if a.distance > max_access or b.distance > max_access:
		return missing
	var graph := AStar2D.new()
	for i in nodes.size():
		graph.add_point(i, nodes[i])
	for e in edges:
		graph.connect_points(e[0], e[1])
	var s := nodes.size()
	var t := s + 1
	graph.add_point(s, a.point)
	graph.add_point(t, b.point)
	for id in edges[a.edge]:
		graph.connect_points(s, id)
	for id in edges[b.edge]:
		graph.connect_points(t, id)
	if a.edge == b.edge:
		graph.connect_points(s, t)
	var points := Array(graph.get_point_path(s, t))
	if points.is_empty():
		return missing
	var distance := 0.0
	for i in range(1, points.size()):
		distance += points[i-1].distance_to(points[i])
	return {"points": points, "distance": distance, "turn_hint": "Follow road to nearest access", "access_distance": a.distance + b.distance}
