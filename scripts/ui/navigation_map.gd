extends Control
## North is world -Z. Map dimensions use the same metre grid as Puerto Solís.

const INK := Color("122a30")
const PAPER := Color("f3e8cb")
const GOLD := Color("ffc557")
const WATER := Color("387c80")
const STREETS := [Rect2(-5.5,-5,11,240), Rect2(-5,21,54,10)]
const BLOCKS := [Rect2(-7,-5.5,14,6), Rect2(28.5,-4.2,13,8.5),
	Rect2(13,10,7,7), Rect2(14.5,33,7,5), Rect2(26.5,34.5,10,7),
	Rect2(11.5,138,11,14), Rect2(53,18,12,12), Rect2(23.5,51,15,12)]
var groves := PackedVector3Array()
var world: Node
var expanded := false
var area: Rect2
var focus: Vector2
var zoom: float


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()
	else:
		expanded = false


func _map(point: Vector2) -> Vector2:
	return area.get_center() + (point - focus) * zoom


func _patch(rect: Rect2, tint: Color) -> void:
	var clipped := area.intersection(Rect2(_map(rect.position), rect.size * zoom))
	if clipped.has_area():
		draw_rect(clipped, tint)


func _label(at: Vector2, caption: String, tint := PAPER, pixels := 14) -> void:
	draw_string(ThemeDB.fallback_font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, tint)


func _diamond(point: Vector2, radius: float) -> void:
	var shape := PackedVector2Array([Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT])
	for i in shape.size():
		shape[i] = point + shape[i] * radius
	draw_colored_polygon(shape, GOLD)
	shape.append(shape[0])
	draw_polyline(shape, INK, 2, true)
	draw_circle(point, radius * 0.32, INK)


func _pin(target: Vector3, camera: Camera3D, caption: String) -> void:
	var anchor := target + Vector3.UP * 1.65
	var bounds := Rect2(85, 115, size.x - 170, size.y - 255)
	var behind := camera.is_position_behind(anchor)
	var pixel := size * 0.5
	if not behind:
		pixel = camera.unproject_position(anchor)
	if behind or not bounds.has_point(pixel) or (pixel.x < 300 and pixel.y < 245):
		var direction := (pixel - bounds.get_center()).normalized()
		if behind:
			direction = Vector2(signf(camera.to_local(anchor).x), 0.6).normalized()
		pixel = _edge(bounds, direction)
		if pixel.x < 300 and pixel.y < 245:
			pixel.y = 255
		var side := direction.orthogonal() * 6
		var tip := pixel + direction * 22
		draw_colored_polygon([tip, tip - direction * 10 + side, tip - direction * 10 - side], GOLD)
	var width := ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18
	var origin := Vector2(clampf(pixel.x - width / 2, 8, size.x - width - 8), pixel.y - 41)
	draw_rect(Rect2(origin, Vector2(width, 24)), INK)
	_label(origin + Vector2(9,17), caption)
	_diamond(pixel, 10)


func _edge(rect: Rect2, direction: Vector2) -> Vector2:
	var ratio := direction.abs() / rect.size
	return rect.get_center() + direction * 0.5 / maxf(maxf(ratio.x, ratio.y), 0.0001)


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(world) or not camera:
		return
	var driving := GameState.player_mode == GameState.PlayerMode.IN_VEHICLE
	var pos: Vector3 = world.mateo_car.global_position if driving else world.player.global_position
	var here := Vector2(pos.x, pos.z)
	var goal: Dictionary = world.navigation_goal()
	var target := Vector2.ZERO
	var caption := "Free exploration"
	if not goal.is_empty():
		target = Vector2(goal.point.x, goal.point.z)
		caption = "%s  ·  %d m" % [goal.label, ceili(here.distance_to(target))]

	if expanded:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02,0.06,0.07,0.79))
		area = Rect2(size.x * 0.25, 88, size.x * 0.5, size.y - 164)
		focus = Vector2(20,100)
		zoom = area.size.y / 330.0
	else:
		area = Rect2(16,44,202,134)
		focus = here
		zoom = 1.15 if driving else 3.5
		if not driving and not goal.is_empty() and here.distance_to(target) < 8:
			zoom = 8.0
	draw_rect(area.grow_individual(2,28,2,28), INK)
	draw_rect(area, Color("c9be98"))
	_patch(Rect2(-500,-500,440,1000), WATER)
	_patch(Rect2(-60,-500,8,1000), Color("eed8a2"))
	for grove in groves:
		var tree := _map(Vector2(grove.x, grove.z))
		var radius := 2.3 * zoom
		if area.grow(-radius).has_point(tree):
			draw_circle(tree, radius, Color("839570"))
	for street in STREETS:
		_patch(street, PAPER)
	for block in BLOCKS:
		_patch(block, Color("94785d"))
	if expanded:
		for depth in [103, 120, 138]:
			var ridge := PackedVector2Array()
			for y in range(-55, 260, 5):
				var x: float = depth + sin(y * 0.04 + depth * 0.2) * 7 + cos(y * 0.08) * 4
				ridge.append(_map(Vector2(x, y)))
			draw_polyline(ridge, Color("afa681"), 1.4, true)
		var landmarks := {"Terminal":Vector2(-7,-4), "Home":Vector2(42,0),
				"Clinic":Vector2(42,13),
				"Market":Vector2(37,36), "Garage":Vector2(24,145), "Viewpoint":Vector2(7,222)}
		if MissionManager.active_mission_id.begins_with("CH01_"):
			landmarks["Clinic"] = Vector2(70,5)
			landmarks["Shop"] = Vector2(-13,71)
			landmarks["Mateo’s"] = Vector2(12,117)
			landmarks["Hospital"] = Vector2(46,163)
			landmarks["Garage"] = Vector2(16,145)
		for landmark in landmarks:
			var spot: Vector2 = landmarks[landmark]
			_label(_map(spot) + Vector2(-76 if landmark == "Terminal" else 6, 4), landmark, INK)
	_label(area.position + Vector2(9,-9), "PUERTO SOLÍS   /   76" if expanded else "M   ·   Map")
	_label(Vector2(area.end.x - 41, area.position.y - 9), "↑ N", GOLD)
	_label(Vector2(area.position.x + 8, area.end.y + 19), caption, GOLD, 13)
	var show_parking := MissionManager.active_mission_id == "mission_02" or MissionManager.active_mission_id == "CH01_M04"
	if not driving and MissionManager.current_phase == MissionManager.Phase.GAMEPLAY and show_parking:
		var car: Vector3 = world.mateo_car.global_position
		var parked := _map(Vector2(car.x, car.z))
		if area.grow(-10).has_point(parked):
			draw_circle(parked, 9, INK)
			_label(parked + Vector2(-4,4), "P", PAPER, 12)
	var center := _map(here)
	if expanded:
		_label(_map(Vector2(-101, 94)), "CARIBBEAN", PAPER, 12)
		_label(_map(Vector2(-101, 94)) + Vector2(19,16), "SEA", PAPER, 12)
		draw_line(_map(Vector2(0,65)), _map(Vector2(0,118)), Color("ceae69"), 2)
		_label(_map(Vector2(8,96)), "Coastal Hwy", INK, 12)
		var bar := Vector2(area.end.x - 20, area.end.y - 18)
		draw_line(bar - Vector2(50 * zoom,0), bar, INK, 3)
		_label(bar - Vector2(46,7), "50 m", INK, 12)
	var front := -camera.global_basis.z
	var facing := Vector2(front.x, front.z).normalized()
	var wing := facing.orthogonal() * 7
	draw_circle(center, 11, INK)
	draw_colored_polygon([center + facing * 9, center - facing * 6 + wing, center - facing * 3, center - facing * 6 - wing], Color("8ff7e1"))
	if not goal.is_empty():
		var pin := _map(target)
		if not expanded:
			_pin(goal.point, camera, caption)
		if not area.grow(-9).has_point(pin):
			pin = _edge(area.grow(-9), (pin - area.get_center()).normalized())
		if expanded and absf(target.y - here.y) > 60:
			var junction_z := 26.0 if target.y < 50 else target.y
			var road_start := _map(Vector2(0, here.y))
			var road_end := _map(Vector2(0, junction_z))
			draw_dashed_line(center, road_start, INK, 2, 5)
			draw_dashed_line(road_start, road_end, INK, 2, 5)
			draw_dashed_line(road_end, Vector2(pin.x, road_end.y), INK, 2, 5)
			draw_dashed_line(Vector2(pin.x, road_end.y), pin, INK, 2, 5)
		elif pin.distance_to(center) > 20:
			draw_dashed_line(center + (pin - center).normalized()*12, pin, INK, 2, 5)
		_diamond(pin, 7)
	if expanded:
		_label(Vector2(area.end.x - 183, area.end.y + 19), "M   Close   ·   ▲ You", PAPER, 13)
