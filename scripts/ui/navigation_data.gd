extends RefCounted
## Cartographic geometry, doorway thresholds, and grid-based A* obstacle-avoidance
## routing for 1976 Puerto Solís. World XZ metre grid: North is -Z, East is +X.

const Flores := preload("res://scripts/world/las_flores.gd")
static var district := Flores.layout()

const Rooms := preload("res://scripts/world/story_rooms.gd")

static func _furniture(rects: Array) -> Array:
	var result := []
	for rect in rects:
		result.append({"rect":rect,"kind":"furniture"})
	return result

const STREETS := [
	Flores.STREET,
	Rect2(-5.5, -5.0, 11.0, 240.0), # Main Avenue & Coastal Highway
	Rect2(-5.0, 21.0, 91.0, 10.0),  # Calle de las Palmas
]

const PALMAS_CORNER := Rect2(53,35,12,12)
const CLINIC_WALK := Rect2(68.5,5.5,3,12.9)
const CLINIC_COURT := Rect2(64,5.5,12,7)
const CLINIC_BLOCK := [Rect2(49,4,10,7),Rect2(81,4,10,7)]
const SIDEWALKS := [
	CLINIC_WALK, CLINIC_COURT, Rect2(52.5,11,3,7.4), Rect2(84.5,11,3,7.4),
	Flores.WALK,
	Rect2(5.5, 18.4, 80.5, 3.2),    # North sidewalk along Calle de las Palmas
	Rect2(5.5, 30.4, 80.5, 3.2),    # South sidewalk along Calle de las Palmas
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
]

## Detailed floor rects (drawn under walls so interiors read cleanly when zoomed)
static var FLOORS: Array = district.floors + [
	{"rect":Rect2(41.5,-0.6,3.5,4.75),"kind":"bath"},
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

## Wall segments [start_xz, end_xz, is_interior, thickness] from the world sets.
static var WALLS: Array = district.walls + Rooms.WALLS + [
	# Airport terminal back glass wall & wings
	[Vector2(-17.5, -5.0), Vector2(17.5, -5.0), false, 0.30],
	# Wilhelm's Bungalow exterior walls (front wall has doorway gap X in [34.5, 35.5])
	[Vector2(28.5, -4.2), Vector2(41.5, -4.2), false, 0.25],
	[Vector2(28.5, -4.2), Vector2(28.5, 4.15), false, 0.25],
	[Vector2(28.5, 4.15), Vector2(34.5, 4.15), false, 0.22],
	[Vector2(35.5, 4.15), Vector2(41.5, 4.15), false, 0.22],
	# Bungalow interior room dividers (doorway gaps south of Z = -0.2)
	[Vector2(32.0, -4.2), Vector2(32.0, -0.2), true, 0.18],
	[Vector2(37.6, -4.2), Vector2(37.6, -0.2), true, 0.18],
	# Dr. Elena Ruiz's Clinic (open south entrance at Z = 4.0)
	[Vector2(65.5, -4.0), Vector2(74.5, -4.0), false, 0.25],
	[Vector2(65.5, -4.0), Vector2(65.5, 4.0), false, 0.25],
	[Vector2(74.5, -4.0), Vector2(74.5, 4.0), false, 0.25],
	# Warsaw Motor Works garage (open west bays separated by center pier at X=13.65, Z=145)
	[Vector2(22.4, 138.0), Vector2(22.4, 152.0), false, 0.30],
	[Vector2(13.5, 138.0), Vector2(22.4, 138.0), false, 0.30],
	[Vector2(13.5, 152.0), Vector2(22.4, 152.0), false, 0.30],
	[Vector2(13.65, 144.75), Vector2(13.65, 145.25), false, 0.44],
]

const CHAPTER_EXTRA_WALLS := Rooms.MATEO + [
	# Colmado Navarro (open east frontage)
	[Vector2(-17.5, 66.6), Vector2(-10.5, 66.6), false, 0.20],
	[Vector2(-17.5, 75.4), Vector2(-10.5, 75.4), false, 0.20],
	[Vector2(-17.5, 66.6), Vector2(-17.5, 75.4), false, 0.20],
	# Mateo's spare room
	[Vector2(7.1, 121.4), Vector2(16.9, 121.4), false, 0.20],
	[Vector2(16.9, 112.5), Vector2(16.9, 121.4), false, 0.20],
	[Vector2(7.1, 112.5), Vector2(7.1, 121.4), false, 0.20],
	# Hospital room (closed at player height)
	[Vector2(41.2, 158.6), Vector2(50.8, 158.6), false, 0.20],
	[Vector2(41.1, 167.4), Vector2(50.9, 167.4), false, 0.20],
	[Vector2(41.1, 158.5), Vector2(41.1, 167.4), false, 0.20],
	[Vector2(50.9, 158.5), Vector2(50.9, 167.4), false, 0.20],
]

## Key interior furniture / parked vehicle footprints for spatial orientation & collision
static var FIXTURES: Array = district.fixtures + _furniture(Rooms.FIXTURES) + [
	{"rect": Rect2(2.55, -1.25, 1.8, 4.5), "kind": "vehicle"},   # Arrival taxi curb zone (Airport)
	{"rect": Rect2(38.6, -2.5, 1.6, 1.9), "kind": "furniture"},  # Bungalow bed
	{"rect": Rect2(34.45, -3.575, 1.5, 0.75), "kind": "furniture"}, # Bungalow desk (photo/radio)
	{"rect": Rect2(33.7, 0.75, 2.2, 0.88), "kind": "furniture"}, # Living room sofa
	{"rect": Rect2(28.7, -3.15, 2.2, 0.75), "kind": "furniture"},# Kitchen counter
	{"rect": Rect2(14.3, 145.85, 5.0, 1.9), "kind": "vehicle"},  # 1972 delivery truck (South bay)
	{"rect": Rect2(21.18, 143.8, 0.84, 2.4), "kind": "furniture"}, # Mechanic workbench
]

## Named doorway thresholds used for both drawing and crossing detection
static var DOORWAYS: Array = district.doors + [
	{"id":"bath","point":Vector2(41.5,1.3),"normal":Vector2.RIGHT,"width":1.5,"label":"Bathroom"},
	{"id":"mateo","point":Vector2(12,112.5),"normal":Vector2.UP,"width":1.6,"label":"Mateo’s door"},
	{"id":"guest","point":Vector2(13.15,117.5),"normal":Vector2.DOWN,"width":1.6,"label":"Spare room"},
	{"id":"wash","point":Vector2(15.15,115.8),"normal":Vector2.DOWN,"width":1.5,"label":"Bathroom"},
	{"id": "bungalow_front", "point": Vector2(35.0, 4.15), "normal": Vector2(0, 1), "width": 1.3, "label": "Front door"},
	{"id": "bungalow_kitchen", "point": Vector2(32.0, 0.9), "normal": Vector2(1, 0), "width": 2.0, "label": "Kitchen opening"},
	{"id": "bungalow_bedroom", "point": Vector2(37.6, 0.9), "normal": Vector2(-1, 0), "width": 2.0, "label": "Bedroom opening"},
	{"id": "clinic_entry", "point": Vector2(70.0, 4.0), "normal": Vector2(0, 1), "width": 1.6, "label": "Clinic doorway"},
	{"id": "garage_north_bay", "point": Vector2(13.5, 141.6), "normal": Vector2(-1, 0), "width": 4.2, "label": "North bay"},
	{"id": "garage_south_bay", "point": Vector2(13.5, 148.4), "normal": Vector2(-1, 0), "width": 4.2, "label": "South bay"},
]

static var ROOM_LABELS: Array = district.labels + [
	{"at":Vector2(43.3,1.7),"text":"Bath","min_zoom":7},
	{"at":Vector2(67.4,2.8),"text":"Desk","min_zoom":7},
	{"at":Vector2(9,114.3),"text":"Kitchen","min_zoom":7},
	{"at":Vector2(15.2,114.3),"text":"Bath","min_zoom":7},
	{"at":Vector2(14.5,119),"text":"Bed","min_zoom":7},
	{"at":Vector2(9.6,118),"text":"Living","min_zoom":7},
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

const PLAYER_CLEARANCE := 0.35
const ENDPOINT_MARGIN := 0.02
const INTERACTION_REACH := 2.1
const GRID_STEP := 0.75
const MAX_ASTAR_DIST := 42.0
const NEIGHBORS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

static var _route_cache_key: Array = []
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


static func _inside_bungalow(p: Vector2) -> bool:
	return BUNGALOW_RECT.grow(0.15).has_point(p)


static func _inside_clinic(p: Vector2) -> bool:
	return CLINIC_RECT.grow(0.15).has_point(p)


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


static func floorplan_walls(include_chapter_one: bool) -> Array:
	return WALLS + CHAPTER_EXTRA_WALLS if include_chapter_one else WALLS


static func floorplan_floors(include_chapter_one: bool) -> Array:
	return FLOORS + CHAPTER_EXTRA_FLOORS if include_chapter_one else FLOORS


static var chapter_furniture := _furniture(Rooms.MATEO_FIXTURES)

static func fixtures(chapter: bool) -> Array:
	return FIXTURES + chapter_furniture if chapter else FIXTURES

static func _collider_rects(include_chapter_one: bool) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	rects.append(PALMAS_CORNER.grow(PLAYER_CLEARANCE))
	for fixture in [Rect2(73.675,6.15,0.65,1.9),Rect2(64.75,4.63,1.5,0.84),Rect2(73.75,4.63,1.5,0.84)]:
		rects.append(fixture.grow(PLAYER_CLEARANCE))
	for x in [65.25,74.75]:
		rects.append(Rect2(x-0.1,6.1,0.2,0.2).grow(PLAYER_CLEARANCE))
	for x in [61.5,78.5]:
		for z in [-5,1,8,16]:
			rects.append(Rect2(x-0.43,z-0.43,0.86,0.86).grow(PLAYER_CLEARANCE))
	for block in CLINIC_BLOCK:
		rects.append(block.grow(PLAYER_CLEARANCE))
	for seg in floorplan_walls(include_chapter_one):
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var thickness := (b - a).normalized().orthogonal().abs() * float(seg[3])
		rects.append(Rect2(a, Vector2.ZERO).expand(b).grow_individual(
			thickness.x * 0.5, thickness.y * 0.5, thickness.x * 0.5, thickness.y * 0.5
		).grow(PLAYER_CLEARANCE))
	for fixture in fixtures(include_chapter_one):
		rects.append(fixture.rect.grow(PLAYER_CLEARANCE))
	# Low guardrails leave a gap every 14 m for access to the beach.
	for z in range(42, 220, 14):
		rects.append(Rect2(-6.5, z - 6.0, 0.6, 12.0).grow(PLAYER_CLEARANCE))
	return rects


static func _segment_hits_box(a: Vector2, b: Vector2, box: Rect2) -> bool:
	# Separating axes for a segment and an axis-aligned rectangle.
	if maxf(a.x, b.x) < box.position.x or minf(a.x, b.x) > box.end.x:
		return false
	if maxf(a.y, b.y) < box.position.y or minf(a.y, b.y) > box.end.y:
		return false
	var normal := (b - a).orthogonal()
	return absf(normal.dot(a - box.get_center())) <= normal.abs().dot(box.size * 0.5)


static func _line_clear(a: Vector2, b: Vector2, obstacles: Array[Rect2]) -> bool:
	for box in obstacles:
		if _segment_hits_box(a, b, box):
			return false
	return true


static func _endpoint_positions(point: Vector2, toward: Vector2, obstacles: Array[Rect2]) -> Array[Vector2]:
	if not point.is_finite():
		return []
	if _line_clear(point, point, obstacles):
		return [point]

	# Move interaction targets inside a fixture's clearance to a nearby standing position.
	var positions: Array[Vector2] = []
	for box in obstacles:
		if not _segment_hits_box(point, point, box):
			continue
		var faces := box.grow(ENDPOINT_MARGIN)
		var solid := box.grow(-PLAYER_CLEARANCE)
		for candidate: Vector2 in [
			Vector2(faces.position.x, point.y), Vector2(faces.end.x, point.y),
			Vector2(point.x, faces.position.y), Vector2(point.x, faces.end.y),
		]:
			if point.distance_to(candidate) > INTERACTION_REACH or not _line_clear(candidate, candidate, obstacles):
				continue
			if not solid.has_point(point) and _segment_hits_box(point, candidate, solid):
				continue
			positions.append(candidate)
	positions.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		var da := a.distance_squared_to(point)
		var db := b.distance_squared_to(point)
		if is_equal_approx(da, db):
			return a.distance_squared_to(toward) < b.distance_squared_to(toward)
		return da < db
	)
	return positions


static func _respects_surface(a: Vector2, b: Vector2, floors: Array) -> bool:
	if maxf(_surface_cost(a, floors), _surface_cost(b, floors)) > 0.85:
		return true
	var steps := int(ceil(a.distance_to(b) / 0.45))
	for i in range(1, steps):
		if _surface_cost(a.lerp(b, float(i) / float(steps)), floors) > 1.0:
			return false
	return true


static func _surface_cost(p: Vector2, floors: Array) -> float:
	# Prefer paved walkways/sidewalks and streets over open sand when obstacle-free
	for walk in SIDEWALKS:
		if walk.has_point(p):
			return 0.55
	for street in STREETS:
		if street.has_point(p):
			return 0.72
	for fl in floors:
		if fl.rect.has_point(p):
			return 0.85
	return 1.15


static func _smooth_path(raw: Array[Vector2], obstacles: Array[Rect2], floors: Array) -> Array[Vector2]:
	if raw.size() <= 2:
		return raw
	var smooth: Array[Vector2] = [raw[0]]
	var idx := 0
	while idx < raw.size() - 1:
		var furthest := idx + 1
		for j in range(raw.size() - 1, idx, -1):
			if _line_clear(raw[idx], raw[j], obstacles) and _respects_surface(raw[idx], raw[j], floors):
				furthest = j
				break
		smooth.append(raw[furthest])
		idx = furthest
	return smooth


## Lightweight grid-based A* obstacle-avoidance solver in world XZ coordinates.
static func _astar_local(start_p: Vector2, goal_p: Vector2, obstacles: Array[Rect2], floors: Array, prefer_surface := true) -> Array[Vector2]:
	if start_p == goal_p:
		return [start_p]
	if start_p.distance_to(goal_p) <= 5.0 and _line_clear(start_p, goal_p, obstacles):
		return [start_p, goal_p]

	# Anchor the X grid at the bungalow door centre so its narrow gap is navigable.
	var min_x := 35.0 + floorf((minf(start_p.x, goal_p.x) - 8.0 - 35.0) / GRID_STEP) * GRID_STEP
	var max_x := maxf(start_p.x, goal_p.x) + 8.0
	var min_z := minf(start_p.y, goal_p.y) - 8.0
	var max_z := maxf(start_p.y, goal_p.y) + 8.0
	var w := int(ceil((max_x - min_x) / GRID_STEP)) + 1
	var h := int(ceil((max_z - min_z) / GRID_STEP)) + 1
	var bounds := Rect2(Vector2(min_x, min_z), Vector2(w - 1, h - 1) * GRID_STEP)
	var local_obstacles: Array[Rect2] = []
	for box in obstacles:
		if bounds.intersects(box, true):
			local_obstacles.append(box)

	var to_cell := func(p: Vector2) -> Vector2i:
		return Vector2i(round((p.x - min_x) / GRID_STEP), round((p.y - min_z) / GRID_STEP))
	var to_world := func(c: Vector2i) -> Vector2:
		return Vector2(min_x, min_z) + Vector2(c) * GRID_STEP

	# Use the exact endpoints as nodes with verified connections to the nearby grid.
	var start_id := w * h
	var goal_id := start_id + 1
	var sc: Vector2i = to_cell.call(start_p)
	var gc: Vector2i = to_cell.call(goal_p)
	var open_ids: Array[int] = [start_id]
	var in_open := {start_id: true}
	var closed := {}
	var came_from := {}
	var g_score := {start_id: 0.0}
	# Highway detours favour progress toward the exit to limit the area searched.
	var heuristic_weight := 0.9 if prefer_surface else 1.3
	var f_score := {start_id: start_p.distance_to(goal_p) * heuristic_weight}

	while not open_ids.is_empty():
		var best_idx := 0
		var best_f := float(f_score[open_ids[0]])
		for i in range(1, open_ids.size()):
			var f := float(f_score[open_ids[i]])
			if f < best_f:
				best_f = f
				best_idx = i
		var current_id: int = open_ids[best_idx]
		if current_id == goal_id:
			var rev: Array[Vector2] = [goal_p]
			var walk_id := int(came_from[goal_id])
			while walk_id != start_id:
				rev.append(to_world.call(Vector2i(walk_id % w, walk_id / w)))
				walk_id = int(came_from[walk_id])
			rev.append(start_p)
			rev.reverse()
			return _smooth_path(rev, local_obstacles, floors)

		open_ids.remove_at(best_idx)
		in_open.erase(current_id)
		closed[current_id] = true

		var cell := sc if current_id == start_id else Vector2i(current_id % w, current_id / w)
		var cp: Vector2 = start_p if current_id == start_id else to_world.call(cell)
		var neighbors: Array[int] = []
		if current_id == start_id:
			neighbors.append(sc.y * w + sc.x)
		for off: Vector2i in NEIGHBORS:
			var next := cell + off
			if next.x >= 0 and next.x < w and next.y >= 0 and next.y < h:
				neighbors.append(next.y * w + next.x)
		var goal_offset := (cell - gc).abs()
		if not prefer_surface or (goal_offset.x <= 1 and goal_offset.y <= 1):
			neighbors.append(goal_id)

		for nid in neighbors:
			if closed.has(nid):
				continue
			var np: Vector2 = goal_p if nid == goal_id else to_world.call(Vector2i(nid % w, nid / w))
			if not _line_clear(cp, np, local_obstacles):
				continue
			var step_cost := _surface_cost(np, floors) if prefer_surface else 1.0
			var tentative_g := float(g_score[current_id]) + cp.distance_to(np) * step_cost
			if tentative_g < float(g_score.get(nid, INF)):
				came_from[nid] = current_id
				g_score[nid] = tentative_g
				f_score[nid] = tentative_g + np.distance_to(goal_p) * heuristic_weight
				if not in_open.has(nid):
					open_ids.append(nid)
					in_open[nid] = true

	return []


static func _route_points(start_p: Vector2, goal_p: Vector2, obstacles: Array[Rect2], floors: Array) -> Array[Vector2]:
	if start_p.distance_to(goal_p) <= MAX_ASTAR_DIST:
		return _astar_local(start_p, goal_p, obstacles, floors)

	# Use the highway corridor, with collision checks on every leg.
	var road_entry := Vector2(0.0, 26.0 if start_p.y < 52.0 else start_p.y)
	var road_exit := Vector2(0.0, 26.0 if goal_p.y < 52.0 else goal_p.y)
	var points: Array[Vector2] = [start_p]
	for waypoint in [road_entry, road_exit, goal_p]:
		var from := points[-1]
		if from == waypoint:
			continue
		if _line_clear(from, waypoint, obstacles):
			points.append(waypoint)
			continue
		var leg := _astar_local(from, waypoint, obstacles, floors, false)
		if leg.is_empty():
			return []
		points.append_array(leg.slice(1))
	return points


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
static func compute_route(here: Vector2, target: Vector2, include_chapter_one := true) -> Dictionary:
	# A sub-decimetre position change can put a segment on the other side of a collider edge.
	var cache_key := [here, target, include_chapter_one]
	if cache_key == _route_cache_key:
		return _route_cache_val

	var obstacles := _collider_rects(include_chapter_one)
	var floors := floorplan_floors(include_chapter_one)
	var starts := _endpoint_positions(here, target, obstacles)
	var pts: Array[Vector2] = []
	if not starts.is_empty():
		for goal_p in _endpoint_positions(target, here, obstacles):
			pts = _route_points(starts[0], goal_p, obstacles, floors)
			if not pts.is_empty():
				break

	var total_dist := 0.0
	for i in range(pts.size() - 1):
		total_dist += pts[i].distance_to(pts[i + 1])

	var doorway := _detect_doorway_crossing(pts, pts[0], pts[-1]) if not pts.is_empty() else {}
	var next_doorway := str(doorway.get("label", ""))
	var focus_doorway: Vector2 = doorway.get("point", Vector2.INF)
	var next_wp := Vector2.INF
	if not pts.is_empty():
		next_wp = pts[1] if pts.size() > 1 else pts[0]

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
	elif not pts.is_empty():
		turn_hint = "%d m %s" % [ceili(here.distance_to(next_wp)), compass(next_wp - here)]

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
