extends Control
## North is world -Z. Map dimensions use the same metre grid as Puerto Solís.

const NavData := preload("res://scripts/ui/navigation_data.gd")

const INK := Color("122a30")
const INK_SOFT := Color(0.07, 0.16, 0.19, 0.88)
const PAPER := Color("f3e8cb")
const SAND := Color("c9be98")
const FLOOR_INTERIOR := Color("e6dac0")
const FLOOR_GARAGE := Color("b6bab3")
const WALKWAY := Color("e0d4b7")
const GOLD := Color("ffc557")
const GOLD_DIM := Color(1.0, 0.77, 0.34, 0.55)
const WATER := Color("387c80")
const TEAL := Color("8ff7e1")
const WALL := Color("5f4b3b")
const WALL_INTERIOR := Color("7d6652")
const FIXTURE := Color("a89378")
const VEHICLE_PARKED := Color("4e6469")
const ROUTE_BG := Color(0.07, 0.16, 0.19, 0.38)

var groves := PackedVector3Array()
var world: Node
var expanded := false
var area: Rect2
var focus: Vector2
var zoom: float
var ui_scale := 1.0

var last_route: Dictionary = {}
var last_pin_state: Dictionary = {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if visible and not CinematicDirector.is_playing:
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


func _label_width(caption: String, pixels: int) -> float:
	return ThemeDB.fallback_font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x


func _diamond(point: Vector2, radius: float, fill := GOLD, outline := INK) -> void:
	var shape := PackedVector2Array([Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT])
	for i in shape.size():
		shape[i] = point + shape[i] * radius
	draw_colored_polygon(shape, fill)
	shape.append(shape[0])
	draw_polyline(shape, outline, maxf(1.5, 2.0 * ui_scale * 0.85), true)
	draw_circle(point, radius * 0.30, outline)


func _edge(rect: Rect2, direction: Vector2) -> Vector2:
	var dir := direction.normalized() if direction.length_squared() > 0.0001 else Vector2.DOWN
	var ratio := dir.abs() / rect.size
	return rect.get_center() + dir * 0.5 / maxf(maxf(ratio.x, ratio.y), 0.0001)


func _safe_pin_bounds() -> Rect2:
	var pad_x := 64.0 * ui_scale
	var top_pad := 86.0 * ui_scale
	var bottom_pad := 124.0 * ui_scale
	return Rect2(pad_x, top_pad, maxf(240.0, size.x - pad_x * 2.0), maxf(200.0, size.y - top_pad - bottom_pad))


func _avoid_hud_corners(pixel: Vector2, bounds: Rect2) -> Vector2:
	var map_guard_x := (16.0 + 228.0 + 24.0) * ui_scale
	var map_guard_y := (44.0 + 152.0 + 58.0) * ui_scale
	if pixel.x < map_guard_x and pixel.y < map_guard_y:
		pixel.y = minf(bounds.end.y, map_guard_y)
	var obj_guard_x := size.x - 540.0 * ui_scale
	var obj_guard_y := 86.0 * ui_scale
	if pixel.x > obj_guard_x and pixel.y < obj_guard_y:
		pixel.y = minf(bounds.end.y, obj_guard_y)
	var status_guard_x := 272.0 * ui_scale
	var status_guard_y := size.y - 122.0 * ui_scale
	if pixel.x < status_guard_x and pixel.y > status_guard_y:
		pixel.x = minf(bounds.end.x, status_guard_x)
	return pixel


func _screen_arrow_glyph(direction: Vector2) -> String:
	var d := direction.normalized()
	if absf(d.x) > absf(d.y) * 1.4:
		return "→" if d.x > 0.0 else "←"
	if absf(d.y) > absf(d.x) * 1.4:
		return "↓" if d.y > 0.0 else "↑"
	if d.x > 0.0 and d.y < 0.0:
		return "↗"
	if d.x < 0.0 and d.y < 0.0:
		return "↖"
	if d.x > 0.0 and d.y > 0.0:
		return "↘"
	return "↙"


func _pin(target: Vector3, camera: Camera3D, caption: String, cardinal: String, is_doorway := false, avoid_rect := Rect2()) -> Dictionary:
	var anchor := target + Vector3.UP * (1.4 if is_doorway else 1.65)
	var bounds := _safe_pin_bounds()
	var local := camera.to_local(anchor)
	var behind := camera.is_position_behind(anchor) or local.z >= 0.0
	var pixel := size * 0.5
	var offscreen := behind
	var direction := Vector2.DOWN

	if not behind:
		pixel = camera.unproject_position(anchor)
		offscreen = not bounds.has_point(pixel)
		if offscreen:
			direction = (pixel - bounds.get_center()).normalized()
	else:
		# Smooth behind-camera direction using camera local X and Y so marker never snaps to 0
		var bx := local.x
		var by := maxf(0.35, absf(local.y) + 0.55)
		if absf(bx) < 0.08:
			bx = 0.0
		direction = Vector2(bx, by).normalized()

	var display_caption := caption
	if offscreen:
		pixel = _edge(bounds, direction)
		pixel = _avoid_hud_corners(pixel, bounds)
		var arrow_len := 18.0 * ui_scale
		var side := direction.orthogonal() * (6.5 * ui_scale)
		var tip := pixel + direction * arrow_len
		var base := tip - direction * (10.5 * ui_scale)
		draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), GOLD)
		var glyph := _screen_arrow_glyph(direction)
		if not cardinal.is_empty():
			display_caption = "%s %s (%s)" % [glyph, caption, cardinal]
		else:
			display_caption = "%s %s" % [glyph, caption]
		if behind:
			display_caption = "↻ " + display_caption

	var font_px := int(round(13.0 * ui_scale))
	var pad_x := 9.0 * ui_scale
	var box_h := 24.0 * ui_scale
	var width := _label_width(display_caption, font_px) + pad_x * 2.0
	var label_y := pixel.y - (38.0 * ui_scale if not is_doorway else 32.0 * ui_scale)
	if pixel.y < 130.0 * ui_scale:
		label_y = pixel.y + (16.0 * ui_scale)
	elif pixel.y > size.y - 140.0 * ui_scale:
		label_y = pixel.y - (40.0 * ui_scale)
	var origin := Vector2(clampf(pixel.x - width * 0.5, 8.0, size.x - width - 8.0), clampf(label_y, 8.0, size.y - box_h - 8.0))
	var box := Rect2(origin, Vector2(width, box_h))
	if avoid_rect.has_area() and box.intersects(avoid_rect.grow(4.0)):
		# Place doorway label cleanly below its diamond so it never overlaps the primary goal label
		var below_y := clampf(pixel.y + 14.0 * ui_scale, 8.0, size.y - box_h - 8.0)
		box.position.y = below_y
		if box.intersects(avoid_rect.grow(2.0)):
			box.position.y = clampf(avoid_rect.end.y + 6.0 * ui_scale, 8.0, size.y - box_h - 8.0)
		origin = box.position
	draw_rect(box, INK_SOFT)
	draw_rect(box, GOLD_DIM if is_doorway else GOLD, false, 1.0)
	_label(origin + Vector2(pad_x, box_h * 0.71), display_caption, PAPER, font_px)
	_diamond(pixel, (7.5 if is_doorway else 10.0) * ui_scale, PAPER if is_doorway else GOLD, INK)

	return {
		"offscreen": offscreen,
		"behind": behind,
		"pixel": pixel,
		"direction": direction,
		"caption": display_caption,
		"box": box,
	}


func _outcode(p: Vector2, r: Rect2) -> int:
	var code := 0
	if p.x < r.position.x:
		code |= 1
	elif p.x > r.end.x:
		code |= 2
	if p.y < r.position.y:
		code |= 4
	elif p.y > r.end.y:
		code |= 8
	return code


func _clip_segment(a: Vector2, b: Vector2, r: Rect2) -> PackedVector2Array:
	var p0 := a
	var p1 := b
	var c0 := _outcode(p0, r)
	var c1 := _outcode(p1, r)
	while true:
		if (c0 | c1) == 0:
			return PackedVector2Array([p0, p1])
		if (c0 & c1) != 0:
			return PackedVector2Array()
		var out := c0 if c0 != 0 else c1
		var x := 0.0
		var y := 0.0
		var dx := p1.x - p0.x
		var dy := p1.y - p0.y
		if (out & 8) != 0:
			x = p0.x + dx * (r.end.y - p0.y) / dy if absf(dy) > 0.0001 else p0.x
			y = r.end.y
		elif (out & 4) != 0:
			x = p0.x + dx * (r.position.y - p0.y) / dy if absf(dy) > 0.0001 else p0.x
			y = r.position.y
		elif (out & 2) != 0:
			y = p0.y + dy * (r.end.x - p0.x) / dx if absf(dx) > 0.0001 else p0.y
			x = r.end.x
		else:
			y = p0.y + dy * (r.position.x - p0.x) / dx if absf(dx) > 0.0001 else p0.y
			x = r.position.x
		if out == c0:
			p0 = Vector2(x, y)
			c0 = _outcode(p0, r)
		else:
			p1 = Vector2(x, y)
			c1 = _outcode(p1, r)
	return PackedVector2Array()


func _draw_clipped_line(a: Vector2, b: Vector2, tint: Color, width: float) -> void:
	var clipped := _clip_segment(_map(a), _map(b), area)
	if clipped.size() == 2:
		draw_line(clipped[0], clipped[1], tint, width, true)


func _draw_doorway_tick(door: Dictionary, highlight: bool) -> void:
	var p: Vector2 = door.point
	var normal: Vector2 = door.normal
	var tangent := normal.orthogonal()
	var half_w: float = float(door.width) * 0.5
	var clipped := _clip_segment(_map(p - tangent * half_w), _map(p + tangent * half_w), area)
	if clipped.size() != 2:
		return
	var a := clipped[0]
	var b := clipped[1]
	var tint := GOLD if highlight else Color("d4893b")
	draw_line(a, b, INK, (6.0 if highlight else 4.0) * ui_scale * 0.85, true)
	draw_line(a, b, tint, (3.2 if highlight else 2.2) * ui_scale * 0.85, true)
	if highlight:
		var mid := _map(p)
		if area.grow(-4.0).has_point(mid):
			var out_dir := normal * (5.5 * ui_scale)
			var wing := tangent * (3.5 * ui_scale)
			draw_colored_polygon(PackedVector2Array([mid - out_dir * 0.5, mid + out_dir + wing, mid + out_dir - wing]), GOLD)


func _draw_floorplans(is_chapter_one: bool, active_door: Vector2) -> void:
	for walk in NavData.SIDEWALKS:
		_patch(walk, WALKWAY)
	if is_chapter_one:
		_patch(NavData.BEACH_PATH, Color("e5cf9d"))
	_patch(NavData.VIEWPOINT_PLAZA, WALKWAY)

	for entry in NavData.FLOORS:
		if entry.kind == "clinic" and not is_chapter_one:
			continue
		var fill := FLOOR_GARAGE if entry.kind == "garage" else FLOOR_INTERIOR
		_patch(entry.rect, fill)
	if is_chapter_one:
		for entry in NavData.CHAPTER_EXTRA_FLOORS:
			_patch(entry.rect, FLOOR_INTERIOR)
	else:
		for block in NavData.LEGACY_BLOCKS:
			if block.position.x > 10.0 and block.position.y > 8.0 and block.position.y < 50.0:
				_patch(block, Color("94785d"))

	if not expanded and zoom >= 3.2:
		for fix in NavData.FIXTURES:
			_patch(fix.rect, VEHICLE_PARKED if fix.kind == "vehicle" else FIXTURE)

	var ext_w := clampf(zoom * 0.32, 1.8, 3.6) * ui_scale * 0.85
	var int_w := clampf(zoom * 0.22, 1.2, 2.5) * ui_scale * 0.85
	for seg in NavData.WALLS:
		_draw_clipped_line(seg[0], seg[1], WALL_INTERIOR if seg[2] else WALL, int_w if seg[2] else ext_w)
	if is_chapter_one:
		for seg in NavData.CHAPTER_EXTRA_WALLS:
			_draw_clipped_line(seg[0], seg[1], WALL, ext_w)

	for door in NavData.DOORWAYS:
		var is_active := active_door.is_finite() and active_door.distance_to(door.point) < 1.2
		_draw_doorway_tick(door, is_active)


func _draw_route(pts: Array, _here: Vector2, is_goal_visible_on_map: bool) -> void:
	if pts.size() < 2:
		return
	var mapped := PackedVector2Array()
	for i in pts.size():
		var mp := _map(pts[i])
		if not area.grow(-6.0).has_point(mp) and i == pts.size() - 1 and not is_goal_visible_on_map:
			mp = _edge(area.grow(-9.0), (mp - area.get_center()).normalized())
		mapped.append(mp)
	for i in range(mapped.size() - 1):
		var a := mapped[i]
		var b := mapped[i + 1]
		if a.distance_to(b) < 2.0:
			continue
		draw_line(a, b, ROUTE_BG, 4.2 * ui_scale * 0.85, true)
		draw_dashed_line(a, b, GOLD if i == 0 else INK, 2.2 * ui_scale * 0.85, 6.0 * ui_scale * 0.85, true)
	for i in range(1, mapped.size() - 1):
		var wp := mapped[i]
		if area.grow(-6.0).has_point(wp):
			draw_circle(wp, 4.2 * ui_scale, INK)
			draw_circle(wp, 2.6 * ui_scale, GOLD)


func _compute_minimap_zoom(here: Vector2, target: Vector2, driving: bool, has_goal: bool) -> float:
	if driving:
		return 1.2
	var near_bungalow := NavData.BUNGALOW_RECT.grow(10.0).has_point(here)
	var near_clinic := NavData.CLINIC_RECT.grow(9.0).has_point(here)
	var near_garage := NavData.GARAGE_RECT.grow(9.0).has_point(here)
	var near_airport := Rect2(-10.0, -7.0, 20.0, 14.0).has_point(here)
	if near_bungalow or near_clinic or near_garage or near_airport:
		return 7.8 if not has_goal or here.distance_to(target) > 10.0 else 9.2
	if has_goal and here.distance_to(target) < 12.0:
		return 7.5
	return 3.8


func _draw() -> void:
	if CinematicDirector.is_playing:
		return
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(world) or not camera:
		return

	ui_scale = clampf(size.y / 720.0, 1.0, 1.5)
	var driving := GameState.player_mode == GameState.PlayerMode.IN_VEHICLE
	var pos: Vector3 = world.mateo_car.global_position if driving else world.player.global_position
	var here := Vector2(pos.x, pos.z)
	var goal: Dictionary = world.navigation_goal()
	var has_goal := not goal.is_empty()
	var target := Vector2.ZERO
	var route := {}
	var active_door := Vector2.INF
	var caption := "Free exploration"
	var sub_caption := "Press M to expand map"
	var is_chapter_one := MissionManager.active_mission_id.begins_with("CH01_")

	if has_goal:
		target = Vector2(goal.point.x, goal.point.z)
		route = NavData.compute_route(here, target)
		last_route = route
		active_door = NavData.active_doorway_highlight(route, target)
		var dist_m := ceili(here.distance_to(target))
		var bearing := NavData.compass(target - here)
		caption = "%s · %d m %s" % [goal.label, dist_m, bearing]
		sub_caption = str(route.turn_hint)
	else:
		last_route = {}
		last_pin_state = {}

	if expanded:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.07, 0.80))
		var map_w := clampf(size.x * 0.56, 600.0, 1120.0)
		var map_h := size.y - 168.0 * ui_scale
		area = Rect2((size.x - map_w) * 0.5, 76.0 * ui_scale, map_w, map_h)
		focus = Vector2(22.0, 100.0)
		zoom = area.size.y / 330.0
	else:
		var mini_w := 228.0 * ui_scale
		var mini_h := 152.0 * ui_scale
		area = Rect2(16.0 * ui_scale, 44.0 * ui_scale, mini_w, mini_h)
		focus = here.lerp(target, 0.18) if (has_goal and not driving and here.distance_to(target) < 16.0) else here
		zoom = _compute_minimap_zoom(here, target, driving, has_goal)

	var header_h := 26.0 * ui_scale
	var footer_h := (44.0 if (has_goal and not expanded) else 28.0) * ui_scale
	var frame := area.grow_individual(2.0 * ui_scale, header_h, 2.0 * ui_scale, footer_h)
	draw_rect(frame, INK)
	draw_rect(frame, Color(0.88, 0.62, 0.24, 0.45), false, 1.0)
	draw_rect(area, SAND)

	_patch(Rect2(-500.0, -500.0, 440.0, 1000.0), WATER)
	_patch(Rect2(-60.0, -500.0, 8.0, 1000.0), Color("eed8a2"))
	for grove in groves:
		var tree := _map(Vector2(grove.x, grove.z))
		var radius := 2.3 * zoom
		if area.grow(-radius).has_point(tree):
			draw_circle(tree, radius, Color("839570"))
	for street in NavData.STREETS:
		_patch(street, PAPER)

	_draw_floorplans(is_chapter_one, active_door)

	if expanded:
		for depth in [103.0, 120.0, 138.0]:
			var ridge := PackedVector2Array()
			for y in range(-55, 260, 5):
				var x: float = depth + sin(y * 0.04 + depth * 0.2) * 7.0 + cos(y * 0.08) * 4.0
				ridge.append(_map(Vector2(x, y)))
			draw_polyline(ridge, Color("afa681"), 1.4, true)
		var landmarks := {
			"Terminal": Vector2(-12.0, -5.0),
			"Home": Vector2(35.0, -8.5),
			"Clinic": Vector2(42.0, 13.0),
			"Market": Vector2(37.0, 36.0),
			"Garage": Vector2(24.0, 145.0),
			"Viewpoint": Vector2(7.0, 222.0),
		}
		if is_chapter_one:
			landmarks["Clinic"] = Vector2(70.0, 11.5)
			landmarks["Shop"] = Vector2(-19.5, 71.0)
			landmarks["Mateo’s"] = Vector2(12.0, 117.0)
			landmarks["Hospital"] = Vector2(46.0, 163.0)
			landmarks["Garage"] = Vector2(16.0, 145.0)
		var lm_px := int(round(13.0 * ui_scale))
		for landmark in landmarks:
			var spot: Vector2 = landmarks[landmark]
			var lp := _map(spot)
			var lw := _label_width(landmark, lm_px)
			var offset := Vector2(6.0, 4.0)
			if landmark in ["Terminal", "Shop"]:
				offset = Vector2(-lw - 10.0, 4.0)
			elif landmark == "Home" or (is_chapter_one and landmark == "Clinic"):
				offset = Vector2(-lw * 0.5, 4.0)
			_label(lp + offset, landmark, INK, lm_px)
		_label(_map(Vector2(-101.0, 94.0)), "CARIBBEAN", PAPER, int(round(12.0 * ui_scale)))
		_label(_map(Vector2(-101.0, 94.0)) + Vector2(19.0 * ui_scale, 16.0 * ui_scale), "SEA", PAPER, int(round(12.0 * ui_scale)))
		draw_line(_map(Vector2(0.0, 65.0)), _map(Vector2(0.0, 118.0)), Color("ceae69"), 2.0)
		_label(_map(Vector2(8.0, 96.0)), "Coastal Hwy", INK, int(round(11.0 * ui_scale)))
		var bar := Vector2(area.end.x - 20.0 * ui_scale, area.end.y - 16.0 * ui_scale)
		draw_line(bar - Vector2(50.0 * zoom, 0.0), bar, INK, 3.0)
		_label(bar - Vector2(46.0 * ui_scale, 6.0 * ui_scale), "50 m", INK, int(round(11.0 * ui_scale)))
	else:
		var room_px := int(round(10.0 * ui_scale))
		for rm in NavData.ROOM_LABELS:
			if zoom >= rm.min_zoom:
				var rp := _map(rm.at)
				if area.grow(-18.0).has_point(rp):
					var tw := _label_width(rm.text, room_px)
					_label(rp - Vector2(tw * 0.5, -room_px * 0.35), rm.text, Color(0.22, 0.24, 0.20, 0.85), room_px)

	# Header
	var hdr_px := int(round(13.0 * ui_scale))
	_label(area.position + Vector2(9.0 * ui_scale, -8.0 * ui_scale), "PUERTO SOLÍS   /   76" if expanded else "M  ·  Map", PAPER, hdr_px)
	var north_txt := "↑ N"
	_label(Vector2(area.end.x - _label_width(north_txt, hdr_px) - 9.0 * ui_scale, area.position.y - 8.0 * ui_scale), north_txt, GOLD, hdr_px)

	# Footer
	var ftr_px := int(round(12.0 * ui_scale))
	var max_ftr_w := area.size.x - 16.0 * ui_scale
	var clipped_caption := _ellipsize(caption, ftr_px, max_ftr_w if not expanded else max_ftr_w * 0.55)
	_label(Vector2(area.position.x + 8.0 * ui_scale, area.end.y + 17.0 * ui_scale), clipped_caption, GOLD, ftr_px)
	if expanded:
		var legend := "M Close  ·  ▲ You  ·  ◆ Goal  ·  ━ Doorway"
		var lw := _label_width(legend, ftr_px)
		_label(Vector2(area.end.x - lw - 8.0 * ui_scale, area.end.y + 17.0 * ui_scale), legend, PAPER, ftr_px)
	elif has_goal:
		var hint := _ellipsize(sub_caption, ftr_px, max_ftr_w)
		_label(Vector2(area.position.x + 8.0 * ui_scale, area.end.y + 34.0 * ui_scale), hint, PAPER, ftr_px)

	# Parked sedan marker
	var show_parking := MissionManager.active_mission_id == "mission_02" or MissionManager.active_mission_id == "CH01_M04"
	if not driving and MissionManager.current_phase == MissionManager.Phase.GAMEPLAY and show_parking:
		var car: Vector3 = world.mateo_car.global_position
		var parked := _map(Vector2(car.x, car.z))
		if area.grow(-10.0 * ui_scale).has_point(parked):
			draw_circle(parked, 8.5 * ui_scale, INK)
			_label(parked + Vector2(-4.0 * ui_scale, 4.0 * ui_scale), "P", PAPER, int(round(11.0 * ui_scale)))

	# Player chevron
	var center := _map(here)
	if area.grow(-4.0).has_point(center):
		var front := -camera.global_basis.z
		var facing := Vector2(front.x, front.z).normalized()
		var wing := facing.orthogonal() * (6.5 * ui_scale)
		draw_circle(center, 10.0 * ui_scale, INK)
		draw_colored_polygon(PackedVector2Array([
			center + facing * (8.5 * ui_scale),
			center - facing * (5.5 * ui_scale) + wing,
			center - facing * (2.5 * ui_scale),
			center - facing * (5.5 * ui_scale) - wing,
		]), TEAL)

	# Route polyline + goal diamond + world-space gold pin
	if has_goal:
		var pin := _map(target)
		var pin_in_area := area.grow(-9.0 * ui_scale).has_point(pin)
		if not pin_in_area:
			pin = _edge(area.grow(-9.0 * ui_scale), (pin - area.get_center()).normalized())
		_draw_route(route.points, here, pin_in_area)
		_diamond(pin, 6.5 * ui_scale)

		if not expanded:
			var dist_m := ceili(here.distance_to(target))
			var cardinal := NavData.compass(target - here)
			last_pin_state = _pin(goal.point, camera, "%s · %d m" % [goal.label, dist_m], cardinal, false)

			# If approaching through a named doorway distinct from the final target, show subtle doorway cue on-screen
			if active_door.is_finite() and here.distance_to(active_door) > 1.8 and active_door.distance_to(target) > 1.8:
				var door_world := Vector3(active_door.x, goal.point.y, active_door.y)
				if not camera.is_position_behind(door_world + Vector3.UP * 1.4):
					var door_px := camera.unproject_position(door_world + Vector3.UP * 1.4)
					if _safe_pin_bounds().has_point(door_px):
						var door_label := str(route.doorway_label)
						if not door_label.is_empty():
							var d_dist := ceili(here.distance_to(active_door))
							var avoid: Rect2 = last_pin_state.get("box", Rect2())
							_pin(door_world, camera, "%s · %d m" % [door_label, d_dist], "", true, avoid)


func _ellipsize(text: String, font_px: int, max_width: float) -> String:
	if _label_width(text, font_px) <= max_width:
		return text
	var trimmed := text
	while trimmed.length() > 3 and _label_width(trimmed + "…", font_px) > max_width:
		trimmed = trimmed.substr(0, trimmed.length() - 1)
	return trimmed + "…"
