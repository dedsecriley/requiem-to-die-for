extends RefCounted
## Cartographic geometry, doorway thresholds, and next-turn routing for 1976 Puerto Solís.
## All coordinates use the world XZ metre grid where North is -Z and East is +X.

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

## Key interior furniture / parked vehicle footprints for spatial orientation
const FIXTURES := [
	{"rect": Rect2(2.55, -1.25, 1.8, 4.5), "kind": "vehicle"},   # Arrival taxi curb zone (Airport)
	{"rect": Rect2(38.6, -2.5, 1.6, 1.9), "kind": "furniture"},  # Bungalow bed
	{"rect": Rect2(34.45, -3.55, 1.5, 0.75), "kind": "furniture"}, # Bungalow desk (photo/radio)
	{"rect": Rect2(33.7, 0.75, 2.2, 0.88), "kind": "furniture"}, # Living room sofa
	{"rect": Rect2(28.7, -3.15, 2.2, 0.75), "kind": "furniture"},# Kitchen counter
	{"rect": Rect2(14.3, 145.85, 5.0, 1.9), "kind": "vehicle"},  # 1972 delivery truck (South bay)
	{"rect": Rect2(21.1, 143.8, 1.0, 2.4), "kind": "furniture"}, # Mechanic workbench
]

## Named doorway thresholds used for both drawing and routing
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


static func _bungalow_room(p: Vector2) -> int:
	if p.x < 32.0:
		return 0 # Kitchen
	if p.x > 37.6:
		return 2 # Bedroom
	return 1 # Living room


## Returns a multi-segment route in world XZ from `here` to `target`,
## routing cleanly along roads, walkways, open doorways, and garage bays.
static func compute_route(here: Vector2, target: Vector2) -> Dictionary:
	var pts: Array[Vector2] = [here]
	var next_doorway := ""
	var focus_doorway := Vector2.INF

	# Long cross-town trip: follow Main Ave / Coastal Highway and Calle de las Palmas
	if absf(target.y - here.y) > 48.0:
		var road_x := 0.0
		if absf(here.x - road_x) > 6.5:
			var enter_z := 26.0 if here.y < 52.0 else here.y
			_append_unique(pts, Vector2(road_x, enter_z))
		var exit_z := 26.0 if target.y < 52.0 else target.y
		_append_unique(pts, Vector2(road_x, exit_z))
		_append_unique(pts, target)
	# Airport arrival -> taxi pickup (avoid stepping through terminal back wall/cart)
	elif here.y < 4.0 and target.y < 4.0 and here.x < 8.0 and target.x < 8.0:
		if here.x < -0.5 and target.x > 0.2 and here.y < -0.8:
			_append_unique(pts, Vector2(0.0, 0.8))
		_append_unique(pts, target)
	# Bungalow approach or exit through front doorway (35.0, 4.15)
	elif not _inside_bungalow(here) and (_inside_bungalow(target) or (target.x > 29.0 and target.x < 41.0 and target.y >= 4.0 and target.y < 6.0)):
		# If starting near Calle de las Palmas sidewalk east of walkway, step up walkway first
		if here.y > 14.0 and here.x > 36.2:
			_append_unique(pts, Vector2(38.5, 18.8))
			_append_unique(pts, Vector2(38.5, 7.2))
		_append_unique(pts, Vector2(35.0, 6.2))
		_append_unique(pts, Vector2(35.0, 4.15))
		next_doorway = "Front door"
		focus_doorway = Vector2(35.0, 4.15)
		if _inside_bungalow(target):
			var r := _bungalow_room(target)
			if r == 0 and target.y < -0.2:
				_append_unique(pts, Vector2(32.0, 0.9))
			elif r == 2 and target.y < -0.2:
				_append_unique(pts, Vector2(37.6, 0.9))
		_append_unique(pts, target)
	# Inside bungalow navigating between rooms around interior divider walls
	elif _inside_bungalow(here) and _inside_bungalow(target):
		var hr := _bungalow_room(here)
		var tr := _bungalow_room(target)
		if hr != tr:
			var crossing_z := maxf(0.85, minf(here.y, target.y))
			if crossing_z < 0.85:
				crossing_z = 0.85
			if (hr == 0 and tr >= 1) or (tr == 0 and hr >= 1):
				_append_unique(pts, Vector2(32.0, crossing_z))
				if next_doorway.is_empty():
					next_doorway = "Kitchen opening"
					focus_doorway = Vector2(32.0, 0.9)
			if (hr <= 1 and tr == 2) or (tr <= 1 and hr == 2):
				_append_unique(pts, Vector2(37.6, crossing_z))
				if next_doorway.is_empty():
					next_doorway = "Bedroom opening"
					focus_doorway = Vector2(37.6, 0.9)
		_append_unique(pts, target)
	# Inside bungalow exiting south through front door
	elif _inside_bungalow(here) and not _inside_bungalow(target):
		_append_unique(pts, Vector2(35.0, 4.15))
		next_doorway = "Front door"
		focus_doorway = Vector2(35.0, 4.15)
		_append_unique(pts, target)
	# Clinic approach or exit through open south doorway (70.0, 4.0)
	elif (_inside_clinic(target) and not _inside_clinic(here)) or (_inside_clinic(here) and not _inside_clinic(target)) or (not _inside_clinic(here) and target.distance_to(Vector2(70.0, 4.0)) < 1.8 and here.distance_to(Vector2(70.0, 4.0)) < 18.0):
		_append_unique(pts, Vector2(70.0, 4.0))
		next_doorway = "Clinic doorway"
		focus_doorway = Vector2(70.0, 4.0)
		_append_unique(pts, target)
	# Garage approach / between bays around center pier at (13.65, 145)
	elif (here.y > 132.0 and here.y < 158.0 and target.y > 132.0 and target.y < 158.0):
		var target_inside := _inside_garage(target)
		var here_inside := _inside_garage(here)
		if target_inside and not here_inside:
			var bay_z := 141.6 if target.y < 145.0 else 148.4
			var bay_name := "North bay" if target.y < 145.0 else "South bay"
			_append_unique(pts, Vector2(12.2, bay_z))
			_append_unique(pts, Vector2(13.5, bay_z))
			next_doorway = bay_name
			focus_doorway = Vector2(13.5, bay_z)
		elif here_inside and not target_inside:
			var bay_z := 141.6 if here.y < 145.0 else 148.4
			var bay_name := "North bay" if here.y < 145.0 else "South bay"
			_append_unique(pts, Vector2(13.5, bay_z))
			_append_unique(pts, Vector2(12.0, bay_z))
			next_doorway = bay_name
			focus_doorway = Vector2(13.5, bay_z)
		elif here_inside and target_inside and ((here.y < 145.0) != (target.y < 145.0)):
			_append_unique(pts, Vector2(12.0, 141.6 if here.y < 145.0 else 148.4))
			_append_unique(pts, Vector2(12.0, 148.4 if here.y < 145.0 else 141.6))
			next_doorway = "South bay" if target.y >= 145.0 else "North bay"
			focus_doorway = Vector2(13.5, 148.4 if target.y >= 145.0 else 141.6)
		# Returning north on highway toward garage
		elif target.x < 4.0 and here.x < 4.0 and absf(here.y - target.y) > 8.0:
			_append_unique(pts, Vector2(0.0, here.y))
			_append_unique(pts, Vector2(0.0, target.y))
		_append_unique(pts, target)
	else:
		_append_unique(pts, target)

	var total_dist := 0.0
	for i in range(pts.size() - 1):
		total_dist += pts[i].distance_to(pts[i + 1])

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

	return {
		"points": pts,
		"next_waypoint": next_wp,
		"doorway_label": next_doorway,
		"doorway_point": focus_doorway,
		"turn_hint": turn_hint,
		"distance": total_dist,
	}


static func active_doorway_highlight(route: Dictionary, target: Vector2) -> Vector2:
	var dp: Vector2 = route.get("doorway_point", Vector2.INF)
	if dp.is_finite():
		return dp
	# Also highlight doorway nearest to the goal if goal is right on a threshold
	for door in DOORWAYS:
		if target.distance_to(door.point) < 1.8:
			return door.point
	return Vector2.INF
