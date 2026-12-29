extends RefCounted
## Cartographic geometry, doorway thresholds, and grid-based A* obstacle-avoidance
## routing for 1976 Puerto Solís. World XZ metre grid: North is -Z, East is +X.

const STREETS := [
	Rect2(-5.5, -5.0, 11.0, 240.0), # Main Avenue & Coastal Highway
	Rect2(-5.0, 21.0, 54.0, 10.0),  # Calle de las Palmas
]

const SIDEWALKS := [
	Rect2(5.5, 18.4, 39.5, 3.2),    # North sidewalk along Calle de las Palmas
	Rect2(5.5, 30.4, 39.5, 3.2),    # South sidewalk along Calle de las Palmas
	Rect2(37.45, 7.75, 2.1, 11.5),  # Walkway from sidewalk to bungalow porch
	Rect2(32.7, 4.15, 4.6, 2.1),    # Bungalow front porch
	Rect2(5.5, 134.0, 19.0, 22.0),  # Warsaw Motor Works apron
]

const BEACH_PATH := Rect2(-16.0, 67.0, 8.0, 60.0)
const VIEWPOINT_PLAZA := Rect2(-9.0, 216.0, 18.0, 16.0)

## Building footprints (solid blocks / floors) for overview map
const LEGACY_BLOCKS := [
	Rect2(-7.0, -5.5, 14.0, 6.0),   # Coastal Terminal pavilion
	Rect2(28.5, -4.2, 13.0, 8.5),   # Wilhelm's Bungalow
	Rect2(11.0, 9.5, 11.0, 8.0),    # Neighborhood Clinic frontage
	Rect2(26.5, 10.0, 10.0, 7.0),   # Opposite Café/House
	Rect2(14.5, 33.0, 7.0, 5.0),    # Open-air market
	Rect2(26.5, 34.5, 10.0, 7.0),   # Café Solís
	Rect2(11.5, 138.0, 11.0, 14.0), # Warsaw Motor Works garage
	Rect2(53.0, 18.0, 12.0, 12.0),  # Legacy block
]

## Detailed floor rects (drawn under walls so interiors read cleanly when zoomed)
const FLOORS := [
	{"rect": Rect2(-7.0, -5.5, 14.0, 6.0), "kind": "airport"},
	{"rect": Rect2(28.5, -4.25, 13.0, 8.5), "kind": "bungalow"},
	{"rect": Rect2(65.5, -4.0, 9.0, 8.0), "kind": "clinic"},
	{"rect": Rect2(11.5, 138.0, 11.0, 14.0), "kind": "garage"},
]

const CHAPTER_EXTRA_FLOORS := [
	{"rect": Rect2(-17.75, 66.5, 7.5, 9.0), "kind": "shop"},
	{"rect": Rect2(7.0, 112.5, 10.0, 9.0), "kind": "spare"},
	{"rect": Rect2(41.0, 158.5, 10.0, 9.0), "kind": "hospital"},
]

## Exact wall segments [start_xz, end_xz, is_interior] matching scripts/world/puerto_solis.gd
const WALLS := [
	# Airport terminal back glass wall & wings
	[Vector2(-17.5, -5.0), Vector2(17.5, -5.0), false],
	# Wilhelm's Bungalow exterior walls (front wall has doorway gap X in [34.5, 35.5])
	[Vector2(28.5, -4.2), Vector2(41.5, -4.2), false],
	[Vector2(28.5, -4.2), Vector2(28.5, 4.15), false],
	[Vector2(41.5, -4.2), Vector2(41.5, 4.15), false],
	[Vector2(28.5, 4.15), Vector2(34.5, 4.15), false],
	[Vector2(35.5, 4.15), Vector2(41.5, 4.15), false],
	# Bungalow interior room dividers (doorway gaps south of Z = -0.2)
	[Vector2(32.0, -4.2), Vector2(32.0, -0.2), true],
	[Vector2(37.6, -4.2), Vector2(37.6, -0.2), true],
	# Dr. Elena Ruiz's Clinic (open south entrance at Z = 4.0)
	[Vector2(65.5, -4.0), Vector2(74.5, -4.0), false],
	[Vector2(65.5, -4.0), Vector2(65.5, 4.0), false],
	[Vector2(74.5, -4.0), Vector2(74.5, 4.0), false],
	# Warsaw Motor Works garage (open west bays separated by center pier at X=13.65, Z=145)
	[Vector2(22.4, 138.0), Vector2(22.4, 152.0), false],
	[Vector2(13.5, 138.0), Vector2(22.4, 138.0), false],
	[Vector2(13.5, 152.0), Vector2(22.4, 152.0), false],
	[Vector2(13.65, 144.75), Vector2(13.65, 145.25), false],
]

const CHAPTER_EXTRA_WALLS := [
	# Colmado Navarro (open east frontage)
	[Vector2(-17.5, 66.6), Vector2(-10.5, 66.6), false],
	[Vector2(-17.5, 75.4), Vector2(-10.5, 75.4), false],
	[Vector2(-17.5, 66.6), Vector2(-17.5, 75.4), false],
	# Mateo's spare room
	[Vector2(7.1, 121.4), Vector2(16.9, 121.4), false],
	[Vector2(16.9, 112.5), Vector2(16.9, 121.4), false],
	[Vector2(7.1, 112.5), Vector2(7.1, 121.4), false],
	# Hospital room
	[Vector2(41.1, 167.4), Vector2(50.9, 167.4), false],
	[Vector2(41.1, 158.5), Vector2(41.1, 167.4), false],
	[Vector2(50.9, 158.5), Vector2(50.9, 167.4), false],
]

## Key interior furniture / parked vehicle footprints for spatial orientation & collision
const FIXTURES := [
	{"rect": Rect2(2.55, -1.25, 1.8, 4.5), "kind": "vehicle"},   # Arrival taxi curb zone (Airport)
	{"rect": Rect2(38.6, -2.5, 1.6, 1.9), "kind": "furniture"},  # Bungalow bed
	{"rect": Rect2(34.45, -3.55, 1.5, 0.75), "kind": "furniture"}, # Bungalow desk (photo/radio)
	{"rect": Rect2(33.7, 0.75, 2.2, 0.88), "kind": "furniture"}, # Living room sofa
	{"rect": Rect2(28.7, -3.15, 2.2, 0.75), "kind": "furniture"},# Kitchen counter
	{"rect": Rect2(14.3, 145.85, 5.0, 1.9), "kind": "vehicle"},  # 1972 delivery truck (South bay)
	{"rect": Rect2(21.1, 143.8, 1.0, 2.4), "kind": "furniture"}, # Mechanic workbench
]

## Named doorway thresholds used for both drawing and crossing detection
const DOORWAYS := [
	{"id": "bungalow_front", "point": Vector2(35.0, 4.15), "normal": Vector2(0, 1), "width": 1.3, "label": "Front door"},
	{"id": "bungalow_kitchen", "point": Vector2(32.0, 0.9), "normal": Vector2(1, 0), "width": 2.0, "label": "Kitchen opening"},
	{"id": "bungalow_bedroom", "point": Vector2(37.6, 0.9), "normal": Vector2(-1, 0), "width": 2.0, "label": "Bedroom opening"},
	{"id": "clinic_entry", "point": Vector2(70.0, 4.0), "normal": Vector2(0, 1), "width": 3.4, "label": "Clinic doorway"},
	{"id": "garage_north_bay", "point": Vector2(13.5, 141.6), "normal": Vector2(-1, 0), "width": 4.2, "label": "North bay"},
	{"id": "garage_south_bay", "point": Vector2(13.5, 148.4), "normal": Vector2(-1, 0), "width": 4.2, "label": "South bay"},
]

const ROOM_LABELS := [
	{"at": Vector2(30.2, -1.8), "text": "Kitchen", "min_zoom": 6.5},
	{"at": Vector2(34.8, -1.1), "text": "Living", "min_zoom": 6.5},
	{"at": Vector2(39.4, -0.3), "text": "Bedroom", "min_zoom": 6.5},
	{"at": Vector2(35.0, 5.4), "text": "Porch", "min_zoom": 5.5},
	{"at": Vector2(70.0, -1.8), "text": "Clinic", "min_zoom": 4.5},
	{"at": Vector2(17.5, 141.4), "text": "North Bay", "min_zoom": 4.5},
	{"at": Vector2(17.5, 148.8), "text": "South Bay", "min_zoom": 4.5},
	{"at": Vector2(-2.5, -2.5), "text": "Arrivals", "min_zoom": 5.0},
	{"at": Vector2(4.2, -2.2), "text": "Taxi", "min_zoom": 5.0},
]

const BUNGALOW_RECT := Rect2(28.5, -4.25, 13.0, 8.4)
const CLINIC_RECT := Rect2(65.5, -4.0, 9.0, 8.0)
const GARAGE_RECT := Rect2(13.5, 138.0, 9.0, 14.0)

const WALL_PAD := 0.36
const FIXTURE_PAD := 0.28
const GRID_STEP := 0.75
const MAX_ASTAR_DIST := 42.0
const NEIGHBORS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

static var _route_cache_key := ""
static var _route_cache_val: Dictionary = {}


static func compass(delta: Vector2) -> String:
	if delta.length() < 0.2:
		return ""
	# World -Z (delta.y < 0) is North, +X (delta.x > 0) is East.
	var angle := rad_to_deg(atan2(delta.x, -delta.y))
	if angle < 0.0:
		angle += 360.0
	var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var idx := int(floor((angle + 22.5) / 45.0)) % 8
	return dirs[idx]


static func _append_unique(points: Array[Vector2], p: Vector2) -> void:
	if points.is_empty() or points[-1].distance_to(p) > 0.35:
		points.append(p)


static func _inside_bungalow(p: Vector2) -> bool:
	return BUNGALOW_RECT.grow(0.15).has_point(p)


static func _inside_clinic(p: Vector2) -> bool:
	return CLINIC_RECT.grow(0.15).has_point(p)


static func _inside_garage(p: Vector2) -> bool:
	return GARAGE_RECT.grow(0.15).has_point(p)


static func _point_to_segment_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _segments_intersect(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var r := b - a
	var s := d - c
	var denom := r.cross(s)
	if absf(denom) < 0.00001:
		return false
	var t := (c - a).cross(s) / denom
	var u := (c - a).cross(r) / denom
	return t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0


static func _wall_rects(include_extra := true) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for seg in WALLS:
		rects.append(Rect2(seg[0], Vector2.ZERO).expand(seg[1]).grow(WALL_PAD))
	if include_extra:
		for seg in CHAPTER_EXTRA_WALLS:
			rects.append(Rect2(seg[0], Vector2.ZERO).expand(seg[1]).grow(WALL_PAD))
	return rects


static func _is_blocked(p: Vector2, wall_boxes: Array[Rect2], start_p: Vector2, goal_p: Vector2) -> bool:
	# Always allow standing at the exact start/goal position (e.g. next to a desk or taxi)
	if p.distance_to(start_p) < 0.65 or p.distance_to(goal_p) < 0.65:
		return false
	for box in wall_boxes:
		if box.has_point(p):
			return true
	for fix in FIXTURES:
		var r: Rect2 = fix.rect
		if r.grow(FIXTURE_PAD).has_point(p):
			return true
	return false


static func _line_clear(a: Vector2, b: Vector2, wall_boxes: Array[Rect2], start_p: Vector2, goal_p: Vector2, respect_surface := false) -> bool:
	var dist := a.distance_to(b)
	if dist < 0.25:
		return true
	var steps := maxi(2, int(ceil(dist / 0.45)))
	var max_end_cost := maxf(_surface_cost(a), _surface_cost(b))
	for i in range(1, steps):
		var sample := a.lerp(b, float(i) / float(steps))
		if _is_blocked(sample, wall_boxes, start_p, goal_p):
			return false
		if respect_surface and max_end_cost <= 0.85 and _surface_cost(sample) > 1.0:
			return false
	return true


static func _surface_cost(p: Vector2) -> float:
	# Prefer paved walkways/sidewalks and streets over open sand when obstacle-free
	for walk in SIDEWALKS:
		if walk.has_point(p):
			return 0.55
	for street in STREETS:
		if street.has_point(p):
			return 0.72
	for fl in FLOORS:
		if fl.rect.has_point(p):
			return 0.85
	return 1.15


static func _smooth_path(raw: Array[Vector2], wall_boxes: Array[Rect2], start_p: Vector2, goal_p: Vector2) -> Array[Vector2]:
	if raw.size() <= 2:
		return raw
	var smooth: Array[Vector2] = [raw[0]]
	var idx := 0
	while idx < raw.size() - 1:
		var furthest := idx + 1
		for j in range(raw.size() - 1, idx, -1):
			if _line_clear(raw[idx], raw[j], wall_boxes, start_p, goal_p, true):
				furthest = j
				break
		_append_unique(smooth, raw[furthest])
		idx = furthest
	return smooth


## Lightweight grid-based A* obstacle-avoidance solver in world XZ coordinates.
static func _astar_local(start_p: Vector2, goal_p: Vector2) -> Array[Vector2]:
	var wall_boxes := _wall_rects(true)
	if start_p.distance_to(goal_p) <= 5.0 and _line_clear(start_p, goal_p, wall_boxes, start_p, goal_p):
		var direct: Array[Vector2] = [start_p]
		_append_unique(direct, goal_p)
		return direct

	var min_x := minf(start_p.x, goal_p.x) - 8.0
	var max_x := maxf(start_p.x, goal_p.x) + 8.0
	var min_z := minf(start_p.y, goal_p.y) - 8.0
	var max_z := maxf(start_p.y, goal_p.y) + 8.0
	var w := clampi(int(ceil((max_x - min_x) / GRID_STEP)) + 1, 4, 80)
	var h := clampi(int(ceil((max_z - min_z) / GRID_STEP)) + 1, 4, 80)

	var to_cell := func(p: Vector2) -> Vector2i:
		return Vector2i(
			clampi(int(round((p.x - min_x) / GRID_STEP)), 0, w - 1),
			clampi(int(round((p.y - min_z) / GRID_STEP)), 0, h - 1)
		)
	var to_world := func(c: Vector2i) -> Vector2:
		return Vector2(min_x + float(c.x) * GRID_STEP, min_z + float(c.y) * GRID_STEP)

	var sc: Vector2i = to_cell.call(start_p)
	var gc: Vector2i = to_cell.call(goal_p)
	var start_id := sc.y * w + sc.x
	var goal_id := gc.y * w + gc.x

	var open_ids: Array[int] = [start_id]
	var in_open := {start_id: true}
	var closed := {}
	var came_from := {}
	var g_score := {start_id: 0.0}
	var f_score := {start_id: start_p.distance_to(goal_p)}
	var max_iters := w * h * 2
	var iters := 0

	while not open_ids.is_empty() and iters < max_iters:
		iters += 1
		var best_idx := 0
		var best_f := float(f_score.get(open_ids[0], INF))
		for i in range(1, open_ids.size()):
			var f := float(f_score.get(open_ids[i], INF))
			if f < best_f:
				best_f = f
				best_idx = i
		var current_id: int = open_ids[best_idx]
		if current_id == goal_id:
			var rev: Array[Vector2] = [goal_p]
			var walk_id := current_id
			while came_from.has(walk_id):
				walk_id = int(came_from[walk_id])
				if walk_id == start_id:
					break
				rev.append(to_world.call(Vector2i(walk_id % w, walk_id / w)))
			rev.append(start_p)
			rev.reverse()
			return _smooth_path(rev, wall_boxes, start_p, goal_p)

		open_ids.remove_at(best_idx)
		in_open.erase(current_id)
		closed[current_id] = true

		var cx := current_id % w
		var cy := current_id / w
		var cp: Vector2 = to_world.call(Vector2i(cx, cy))
		var cur_g := float(g_score[current_id])

		for off: Vector2i in NEIGHBORS:
			var nx: int = cx + off.x
			var ny: int = cy + off.y
			if nx < 0 or nx >= w or ny < 0 or ny >= h:
				continue
			var nid: int = ny * w + nx
			if closed.has(nid):
				continue
			var np: Vector2 = to_world.call(Vector2i(nx, ny))
			if nid != goal_id and _is_blocked(np, wall_boxes, start_p, goal_p):
				continue
			var step_len := GRID_STEP * (1.4142135 if (off.x != 0 and off.y != 0) else 1.0)
			var tentative_g := cur_g + step_len * _surface_cost(np)
			if tentative_g < float(g_score.get(nid, INF)):
				came_from[nid] = current_id
				g_score[nid] = tentative_g
				f_score[nid] = tentative_g + np.distance_to(goal_p) * 0.9
				if not in_open.has(nid):
					open_ids.append(nid)
					in_open[nid] = true

	# Fallback if grid completely enclosed (never expected for valid doors)
	return [start_p, goal_p]


static func _detect_doorway_crossing(pts: Array[Vector2], here: Vector2, target: Vector2) -> Dictionary:
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		for door in DOORWAYS:
			var dp: Vector2 = door.point
			var tangent: Vector2 = door.normal.orthogonal()
			var half_w := float(door.width) * 0.65
			var s1 := dp - tangent * half_w
			var s2 := dp + tangent * half_w
			if _segments_intersect(a, b, s1, s2) or _point_to_segment_dist(dp, a, b) < 0.75:
				# Skip doorway if player is already standing right inside the threshold
				if here.distance_to(dp) < 0.65:
					continue
				return {"label": str(door.label), "point": dp}

	# Also highlight clinic south entrance or bungalow front door if target sits right on threshold
	if not _inside_clinic(here) and target.distance_to(Vector2(70.0, 4.0)) < 1.8 and here.distance_to(Vector2(70.0, 4.0)) < 20.0:
		return {"label": "Clinic doorway", "point": Vector2(70.0, 4.0)}
	if not _inside_bungalow(here) and target.distance_to(Vector2(35.0, 4.15)) < 1.0 and here.distance_to(Vector2(35.0, 4.15)) < 24.0:
		return {"label": "Front door", "point": Vector2(35.0, 4.15)}
	return {}


## Returns a multi-segment obstacle-avoiding route in world XZ from `here` to `target`.
static func compute_route(here: Vector2, target: Vector2) -> Dictionary:
	var cache_key := "%.1f,%.1f>%.1f,%.1f" % [here.x, here.y, target.x, target.y]
	if cache_key == _route_cache_key and not _route_cache_val.is_empty():
		return _route_cache_val

	var pts: Array[Vector2] = []
	if here.distance_to(target) > MAX_ASTAR_DIST:
		# Hierarchical cross-town route: highway corridor + local A* ends
		var road_x := 0.0
		var enter_z := 26.0 if here.y < 52.0 else here.y
		var exit_z := 26.0 if target.y < 52.0 else target.y
		var road_entry := Vector2(road_x, enter_z)
		var road_exit := Vector2(road_x, exit_z)
		if _inside_bungalow(here) or _inside_clinic(here) or _inside_garage(here):
			for p in _astar_local(here, road_entry):
				_append_unique(pts, p)
		else:
			_append_unique(pts, here)
			if absf(here.x - road_x) > 6.5:
				_append_unique(pts, road_entry)
		_append_unique(pts, road_exit)
		if _inside_bungalow(target) or _inside_clinic(target) or _inside_garage(target):
			for p in _astar_local(road_exit, target):
				_append_unique(pts, p)
		else:
			_append_unique(pts, target)
	else:
		pts = _astar_local(here, target)

	var total_dist := 0.0
	for i in range(pts.size() - 1):
		total_dist += pts[i].distance_to(pts[i + 1])

	var doorway := _detect_doorway_crossing(pts, here, target)
	var next_doorway := str(doorway.get("label", ""))
	var focus_doorway: Vector2 = doorway.get("point", Vector2.INF)
	var next_wp: Vector2 = pts[1] if pts.size() > 1 else target

	var turn_hint := ""
	if not next_doorway.is_empty() and focus_doorway.is_finite():
		var dd := ceili(here.distance_to(focus_doorway))
		turn_hint = "%s · %d m %s" % [next_doorway, dd, compass(focus_doorway - here)]
	elif pts.size() > 2:
		var seg_d := ceili(here.distance_to(next_wp))
		var next_dir := compass(pts[2] - next_wp)
		if not next_dir.is_empty():
			turn_hint = "Turn %s in %d m" % [next_dir, seg_d]
		else:
			turn_hint = "%s · %d m" % [compass(next_wp - here), seg_d]
	else:
		turn_hint = "%d m %s" % [ceili(here.distance_to(target)), compass(target - here)]

	var result := {
		"points": pts,
		"next_waypoint": next_wp,
		"doorway_label": next_doorway,
		"doorway_point": focus_doorway,
		"turn_hint": turn_hint,
		"distance": total_dist,
	}
	_route_cache_key = cache_key
	_route_cache_val = result
	return result


static func active_doorway_highlight(route: Dictionary, target: Vector2) -> Vector2:
	var dp: Vector2 = route.get("doorway_point", Vector2.INF)
	if dp.is_finite():
		return dp
	for door in DOORWAYS:
		if target.distance_to(door.point) < 1.8:
			return door.point
	return Vector2.INF
