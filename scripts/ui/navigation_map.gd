extends Control
## North is world -Z. Map dimensions use the same metre grid as Puerto Solís.

const NavData := preload("res://scripts/ui/navigation_data.gd")
const Catalog := preload("res://scripts/ui/atlas_catalog.gd")
const Roads := preload("res://scripts/ui/road_network.gd")
const Notes := preload("res://scripts/ui/atlas_notes.gd")
const Coast := preload("res://scripts/world/chapter_coast.gd")
const Geo := preload("res://scripts/world/island_geography.gd")
var notes: RefCounted
var geography: RefCounted
var relief: ImageTexture
var planned_access := 0.0
var road_network := Roads.town()
var map_profile := "town_legacy"
var atlas_scope := "town"
var show_fog := true
var _plan_driving := false
var _travel_button: Button
var _region_travel_btn: Button
var _scope_town_btn: Button
var _scope_island_btn: Button
var _atlas_title_label: Label
var _alt_catalog: RefCounted
var _alt_notes: RefCounted
var _alt_geo: RefCounted
var _alt_relief: ImageTexture
var _alt_roads: RefCounted
var _notes_elapsed := 0.0
const MAX_WAYPOINTS := 5
const CUSTOM_ROUTE_COLOR := Color("#276e79")
signal close_requested
var catalog := Catalog.new()
var atlas_center := Vector2(22, 100)
var atlas_height := 330.0
var selected_region := "all"
var selected_category := "all"
var waypoint_ids: Array[String] = []
var planned_legs: Array = []
var first_distance := 0.0
var first_walk := 0.0
var _queued_legs := {}
var arrival_name := ""
var arrival_time := 0.0
var planned_distance := 0.0
var planned_missing := false
var _plan_origin := Vector2.INF
var _plan_chapter := false
var _plan_dirty := true
var _dragging := false
var _drag_start := Vector2.ZERO
var _atlas_panel: PanelContainer
var _poi_list: VBoxContainer
var _route_label: Label
var _region_select: OptionButton
var _category_select: OptionButton
var _last_discovery := Vector2.INF
var _redraw_elapsed := 0.0


const INK := Color("101d28")
const INK_SOFT := Color(0.07, 0.16, 0.19, 0.88)
const PAPER := Color("f3e8cb")
const SAND := Color("d4c39b")
const FLOOR_INTERIOR := Color("e6dac0")
const FLOOR_GARAGE := Color("b6bab3")
const WALKWAY := Color("e0d4b7")
const GOLD := Color("f4c95d")
const GOLD_DIM := Color(1.0, 0.77, 0.34, 0.55)
const WATER := Color("16445a")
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


func configure_profile() -> void:
	if world.has_method("atlas_profile") and world.atlas_profile() == "island":
		map_profile = "island"
		geography = Geo.new()
		road_network = geography.roads
		relief = geography.relief_texture()
		catalog = Catalog.new(Geo.PATH)
		atlas_center = Vector2.ZERO
		atlas_height = 2400.0
	elif is_chapter_map():
		map_profile = "town_chapter"
		_ensure_alt_region()
		Coast.connect_roads(road_network, _alt_roads)
		Coast.extend_catalog(catalog, _alt_catalog)
	atlas_scope = "island" if _is_island() else "town"
	notes = Notes.new(map_profile)
	var saved: Variant = GameState.atlas_state.get(map_profile, {})
	if not FileAccess.file_exists(Notes.DIR + "/" + map_profile + ".json") and saved is Dictionary:
		if saved.get("route") is Array:
			for id in saved.route:
				if id is String and notes.route.size() < MAX_WAYPOINTS and not notes.route.has(id):
					notes.route.append(id)
		if saved.get("tiles") is Dictionary: notes.tiles = saved.tiles.duplicate()
		if saved.get("discovered") is Dictionary: notes.discovered = saved.discovered.duplicate()
	for id in notes.route:
		if not _stop(id, is_chapter_map()).is_empty():
			waypoint_ids.append(id)

func _is_island() -> bool:
	return map_profile == "island"

func region_name() -> String:
	if _is_island(): return "Isla Libre"
	if map_profile == "town_chapter":
		var here := live_position()
		if here.is_finite() and here.y > 260:
			return "Coastal Causeway" if here.y < Coast.END.y else "Isla Libre"
	return "Puerto Solís"


func _viewing_island() -> bool:
	return (atlas_scope == "island") if expanded else _is_island()

func _is_viewing_other_region() -> bool:
	return expanded and (_viewing_island() != _is_island())

func _ensure_alt_region() -> void:
	if _alt_catalog != null:
		return
	if _is_island():
		_alt_catalog = Catalog.new()
		_alt_notes = Notes.new("town_chapter")
		_alt_roads = Roads.town()
	else:
		_alt_geo = Geo.new()
		_alt_relief = _alt_geo.relief_texture()
		_alt_catalog = Catalog.new(Geo.PATH)
		_alt_notes = Notes.new("island")
		_alt_roads = _alt_geo.roads

func _active_catalog() -> Catalog:
	if _is_viewing_other_region():
		_ensure_alt_region()
		return _alt_catalog
	return catalog

func _active_notes() -> Notes:
	if _is_viewing_other_region():
		_ensure_alt_region()
		return _alt_notes
	return notes

func _bounds() -> Rect2:
	if _viewing_island(): return Geo.BOUNDS
	return Coast.WORLD if map_profile == "town_chapter" else Rect2(-180,-100,360,410)

func _clamp_center() -> void:
	atlas_center = atlas_center.clamp(_bounds().position,_bounds().end)

func _tile_size() -> float:
	return 128.0 if _viewing_island() else 20.0

func _valid_pin(p: Vector2) -> bool:
	if _is_island(): return Geo.is_land(p)
	if map_profile != "town_chapter": return p.x >= -60
	if p.y <= 260: return p.x >= -60 and p.x <= 110
	return (p.y <= Coast.END.y and absf(p.x) <= 3.8) or Geo.is_land(p-Coast.SHIFT)


func _stop(id: String, chapter: bool) -> Dictionary:
	if id.begins_with("pin:"):
		var parts := id.split(":")
		if parts.size() == 3 and parts[1].is_valid_int() and parts[2].is_valid_int():
			var p := Vector2(float(parts[1]),float(parts[2]))
			if _bounds().has_point(p) and _valid_pin(p):
				return {"id":id,"name":"Map pin (%d, %d)" % [int(p.x),int(p.y)],"position":[p.x,p.y],"category":"landmark"}
		return {}
	return catalog.find_poi(id,chapter)

func add_custom_pin(p: Vector2) -> bool:
	if not p.is_finite() or not _bounds().has_point(p): return false
	return add_waypoint("pin:%d:%d" % [roundi(p.x),roundi(p.y)])

func _persist_route() -> void:
	if notes:
		notes.set_route(waypoint_ids)
		GameState.atlas_state[map_profile] = {"route":waypoint_ids.duplicate(),"tiles":notes.tiles.duplicate(),"discovered":notes.discovered.duplicate()}

func _visited(id: String) -> bool:
	return (notes != null and notes.discovered.has(id)) or GameState.get_flag("atlas_discovered_" + id)

func _exit_tree() -> void:
	if notes: notes.flush()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_atlas_controls()


func is_chapter_map() -> bool:
	var node: Node = world
	while is_instance_valid(node):
		if node.scene_file_path == "res://scenes/main/chapter_play.tscn":
			return true
		node = node.get_parent()
	return false


func _driven_vehicle() -> Node3D:
	var player_node: Node = world.player
	if is_instance_valid(player_node) and is_instance_valid(player_node.get("active_vehicle")):
		return player_node.get("active_vehicle")
	return world.mateo_car


func live_position() -> Vector2:
	if not is_instance_valid(world) or not world.is_inside_tree():
		return Vector2.INF
	var actor: Node3D = _driven_vehicle() if GameState.player_mode == GameState.PlayerMode.IN_VEHICLE else world.player
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return Vector2.INF
	var p := actor.global_position
	return Vector2(p.x, p.z)


func _process(delta: float) -> void:
	if CinematicDirector.is_playing or GameState.player_mode not in [GameState.PlayerMode.ON_FOOT,GameState.PlayerMode.IN_VEHICLE]:
		return
	var here := live_position()
	if not here.is_finite():
		return
	var chapter := is_chapter_map()
	if not expanded and not CinematicDirector.is_previewing() and (not _last_discovery.is_finite() or here.distance_to(_last_discovery) >= 2.0):
		_last_discovery = here
		if notes: notes.reveal(here,_tile_size())
		for p in catalog.available(chapter):
			if here.distance_to(catalog.point(p, chapter)) <= 20.0:
				var key := "atlas_discovered_" + str(p.id)
				if notes and not notes.discovered.has(str(p.id)):
					notes.discovered[str(p.id)] = true
					notes.dirty = true
				if not GameState.get_flag(key) and not _is_island():
					GameState.set_flag(key, true)
	# Arrival is independent of fog sampling, including stationary or nearby pins.
	if not expanded and not get_tree().paused and not CinematicDirector.is_previewing():
		arrival_time = maxf(0,arrival_time-delta)
		if not waypoint_ids.is_empty():
			var dest := _stop(waypoint_ids[0], chapter)
			var radius := 12.0 if _is_island() else 3.0
			if not dest.is_empty() and here.distance_to(catalog.point(dest,chapter)) <= radius:
				arrival_name = dest.name
				arrival_time = 2.8
				waypoint_ids.pop_front()
				_persist_route()
				_plan_dirty = true
	_update_plan(here, chapter)
	_notes_elapsed += delta
	if notes and notes.dirty and _notes_elapsed >= 2.0:
		_persist_route()
		_notes_elapsed = 0.0
	if _travel_button and expanded:
		_travel_button.disabled = _is_viewing_other_region() or waypoint_ids.is_empty() or not world.can_travel_to(waypoint_ids[0], notes.discovered)
	if _region_travel_btn and expanded:
		var target_reg := "puerto_solis" if _is_island() else "isla_libre"
		_region_travel_btn.disabled = not _can_travel_region(target_reg)
	# Cartography is drawn at 20 Hz while moving, immediately on input.
	_redraw_elapsed += delta
	if visible and _redraw_elapsed >= 0.05:
		_redraw_elapsed = 0.0
		queue_redraw()


func _map(point: Vector2) -> Vector2:
	return area.get_center() + (point - focus) * zoom


func screen_to_world(point: Vector2) -> Vector2:
	return focus + (point - area.get_center()) / maxf(zoom, 0.0001)


func set_expanded(value: bool) -> void:
	expanded = value
	_dragging = false
	mouse_filter = MOUSE_FILTER_STOP if value else MOUSE_FILTER_IGNORE
	if not value:
		var native_scope := "island" if _is_island() else "town"
		if atlas_scope != native_scope:
			set_atlas_scope(native_scope)
	if _atlas_panel:
		_atlas_panel.visible = value
		if not value and notes and notes.dirty: _persist_route()
		if value:
			if map_profile == "town_chapter" and live_position().y > 260:
				recenter()
			_sync_scope_ui()
			_refresh_poi_list()
			_refresh_route_summary()
	queue_redraw()


func set_atlas_scope(scope: String) -> void:
	if scope == "island" and not _is_island() and not GameState.is_isla_libre_unlocked():
		return
	if scope not in ["town", "island"] or scope == atlas_scope:
		return
	atlas_scope = scope
	if _is_viewing_other_region():
		_ensure_alt_region()
	selected_region = "all"
	selected_category = "all"
	var cat := _active_catalog()
	if not cat.regions.is_empty():
		var r: Dictionary = cat.regions[0]
		atlas_center = Vector2(r.center[0], r.center[1])
		atlas_height = float(r.height)
	_sync_scope_ui()
	_refresh_poi_list()
	_refresh_route_summary()
	queue_redraw()


func _sync_scope_ui() -> void:
	var isla_open := _is_island() or GameState.is_isla_libre_unlocked()
	if not isla_open and atlas_scope == "island":
		atlas_scope = "town"
	var cat := _active_catalog()
	if _atlas_title_label:
		_atlas_title_label.text = "ISLA LIBRE ATLAS" if _viewing_island() else "PUERTO SOLÍS ATLAS"
	if _scope_town_btn and _scope_island_btn:
		_scope_town_btn.disabled = (atlas_scope == "town")
		_scope_island_btn.visible = isla_open
		_scope_island_btn.disabled = (atlas_scope == "island")
	if _region_select:
		_region_select.clear()
		for r in cat.regions:
			if str(r.id) == "isla_libre" and not isla_open:
				continue
			_region_select.add_item(r.name)
		_region_select.select(0)
	if _category_select:
		_category_select.clear()
		_category_select.add_item("All places")
		for category in cat.categories:
			_category_select.add_item(cat.categories[category].label)
		_category_select.select(0)
	if _region_travel_btn:
		var target_reg := "puerto_solis" if _is_island() else "isla_libre"
		_region_travel_btn.visible = isla_open
		_region_travel_btn.text = "Board Bus/Train to Puerto Solís" if _is_island() else "Board Bus/Train to Isla Libre"
		_region_travel_btn.disabled = not _can_travel_region(target_reg)


func _build_atlas_controls() -> void:
	_atlas_panel = PanelContainer.new()
	_atlas_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_atlas_panel.offset_left = -298
	_atlas_panel.offset_right = -20
	_atlas_panel.offset_top = 77
	_atlas_panel.offset_bottom = -67
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.border_color = GOLD_DIM
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, 12)
	_atlas_panel.add_theme_stylebox_override("panel", style)
	add_child(_atlas_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	_atlas_panel.add_child(box)
	_atlas_title_label = Label.new()
	_atlas_title_label.text = "ISLA LIBRE ATLAS" if _is_island() else "PUERTO SOLÍS ATLAS"
	_atlas_title_label.add_theme_font_size_override("font_size", 18)
	_atlas_title_label.modulate = GOLD
	box.add_child(_atlas_title_label)
	var scope_row := HBoxContainer.new()
	scope_row.add_theme_constant_override("separation", 6)
	box.add_child(scope_row)
	_scope_town_btn = Button.new()
	_scope_town_btn.text = "Puerto Solís"
	_scope_town_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scope_town_btn.pressed.connect(func(): set_atlas_scope("town"))
	scope_row.add_child(_scope_town_btn)
	_scope_island_btn = Button.new()
	_scope_island_btn.text = "Isla Libre"
	_scope_island_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scope_island_btn.pressed.connect(func(): set_atlas_scope("island"))
	scope_row.add_child(_scope_island_btn)
	_region_select = OptionButton.new()
	for r in catalog.regions:
		_region_select.add_item(r.name)
	_region_select.item_selected.connect(func(i: int) -> void:
		var cat := _active_catalog()
		if i >= 0 and i < cat.regions.size():
			select_region(str(cat.regions[i].id))
	)
	box.add_child(_region_select)
	_category_select = OptionButton.new()
	_category_select.add_item("All places")
	for category in catalog.categories:
		_category_select.add_item(catalog.categories[category].label)
	_category_select.item_selected.connect(func(i: int) -> void:
		var cat := _active_catalog()
		selected_category = "all" if i == 0 else str(cat.categories.keys()[i - 1])
		_refresh_poi_list()
		queue_redraw()
	)
	box.add_child(_category_select)
	var controls := HBoxContainer.new()
	box.add_child(controls)
	_add_button(controls, "−", func(): change_zoom(1.3))
	_add_button(controls, "+", func(): change_zoom(1.0 / 1.3))
	_add_button(controls, "Recenter", recenter)
	var hint := Label.new()
	hint.text = "Click to route · Shift-click to append"
	hint.tooltip_text = "Right-click to pin. Drag or use WASD to pan. Scroll or +/− to zoom. Home to recenter. Backspace removes the last stop."
	hint.add_theme_font_size_override("font_size", 13)
	box.add_child(hint)
	var fog := CheckButton.new()
	fog.text = "Exploration fog"
	fog.button_pressed = show_fog
	fog.toggled.connect(func(v: bool): show_fog = v; queue_redraw())
	box.add_child(fog)
	var scroller := ScrollContainer.new()
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroller)
	_poi_list = VBoxContainer.new()
	_poi_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(_poi_list)
	_route_label = Label.new()
	_route_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route_label.add_theme_font_size_override("font_size", 13)
	box.add_child(_route_label)
	_add_button(box, "Remove last stop", remove_last_waypoint)
	_add_button(box, "Clear route", clear_waypoints)
	if _is_island():
		_travel_button = Button.new()
		_travel_button.text = "Coach to next stop"
		_travel_button.disabled = true
		_travel_button.tooltip_text = "On foot at a visited coach stop; destination must also be visited."
		_travel_button.pressed.connect(_travel_next)
		box.add_child(_travel_button)
	_region_travel_btn = Button.new()
	_region_travel_btn.text = "Board Coach to Puerto Solís" if _is_island() else "Board Coach to Isla Libre"
	_region_travel_btn.tooltip_text = "Travel seamlessly by 1976 coastal coach between Puerto Solís and Isla Libre."
	_region_travel_btn.pressed.connect(_travel_region)
	box.add_child(_region_travel_btn)
	_add_button(box, "Close map [M / Esc]", func(): close_requested.emit())
	_atlas_panel.hide()


func _travel_owner() -> Node:
	var node: Node = world
	while is_instance_valid(node):
		if node.has_method("can_travel_to_region") and node.has_method("travel_to_region"):
			return node
		node = node.get_parent()
	return null


func _can_travel_region(target: String) -> bool:
	var owner_node := _travel_owner()
	return is_instance_valid(owner_node) and owner_node.can_travel_to_region(target)


func _travel_region() -> void:
	var target_reg := "puerto_solis" if _is_island() else "isla_libre"
	if world != null and _can_travel_region(target_reg):
		close_requested.emit()
		_travel_owner().travel_to_region.call_deferred(target_reg)


func _travel_next() -> void:
	if waypoint_ids.is_empty() or not world.can_travel_to(waypoint_ids[0], notes.discovered):
		return
	var id := waypoint_ids[0]
	close_requested.emit()
	world.travel_to.call_deferred(id, notes.discovered)

func _add_button(parent: Container, caption: String, action: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)


func select_region(id: String) -> void:
	var cat := _active_catalog()
	for i in cat.regions.size():
		var r: Dictionary = cat.regions[i]
		if r.id == id:
			selected_region = id
			atlas_center = Vector2(r.center[0], r.center[1])
			atlas_height = float(r.height)
			if _region_select:
				_region_select.select(i)
			_refresh_poi_list()
			queue_redraw()
			return


func recenter() -> void:
	if _is_viewing_other_region():
		select_region("all")
		return
	var here := live_position()
	if here.is_finite():
		atlas_center = here
		atlas_height = 740.0 if _viewing_island() else 170.0
	queue_redraw()


func change_zoom(factor: float) -> void:
	atlas_height = clampf(atlas_height * factor, 100.0 if _viewing_island() else 32.0, 3000.0 if _viewing_island() or map_profile == "town_chapter" else 480.0)
	queue_redraw()


func filtered_pois(chapter: bool) -> Array:
	return _active_catalog().available(chapter or _is_viewing_other_region()).filter(func(p: Dictionary) -> bool:
		return (p.region != "isla_libre" or GameState.is_isla_libre_unlocked()) and (selected_region == "all" or p.region == selected_region) and (selected_category == "all" or p.category == selected_category))


func _refresh_poi_list() -> void:
	if not _poi_list:
		return
	for child in _poi_list.get_children():
		_poi_list.remove_child(child)
		child.queue_free()
	for p in filtered_pois(is_chapter_map()):
		var id := str(p.id)
		var mark := "•" if _visited(id) else "○"
		var index := waypoint_ids.find(id)
		var prefix := "%d." % (index + 1) if index >= 0 else mark
		_add_button(_poi_list, "%s %s" % [prefix, p.name], _select_stop.bind(id))


func scenic_stops() -> Array:
	if not is_instance_valid(world):
		return []
	return catalog.available(is_chapter_map()).filter(func(p: Dictionary) -> bool:
		return p.category == "nature" and (p.region != "isla_libre" or GameState.is_isla_libre_unlocked()))


func _select_stop(id: String) -> void:
	if Input.is_key_pressed(KEY_SHIFT):
		add_waypoint(id)
	else:
		navigate_to(id)


func navigate_to(id: String) -> bool:
	if _is_viewing_other_region() or _stop(id,is_chapter_map()).is_empty():
		return false
	if not waypoint_ids.has(id) and waypoint_ids.size() >= MAX_WAYPOINTS:
		_route_label.text = "Five stops selected. Remove a stop first."
		return false
	arrival_time = 0
	waypoint_ids.erase(id)
	waypoint_ids.push_front(id)
	_persist_route()
	_plan_dirty = true
	var here := live_position()
	_update_plan(here,is_chapter_map())
	_refresh_poi_list()
	if here.is_finite():
		var bounds := Rect2(here,Vector2.ZERO).expand(catalog.point(_stop(id,is_chapter_map()),is_chapter_map()))
		if not planned_legs.is_empty():
			for p in planned_legs[0]:
				bounds = bounds.expand(p)
		atlas_center = bounds.get_center()
		var aspect := maxf(0.3,(size.x-344.0)/maxf(160,size.y-145.0))
		atlas_height = maxf(48,1.25*maxf(bounds.size.y,bounds.size.x/aspect))
	queue_redraw()
	return true


func guidance() -> String:
	if arrival_time > 0:
		return "Arrived · " + arrival_name
	if waypoint_ids.is_empty():
		return ""
	var dest := _stop(waypoint_ids[0],is_chapter_map())
	if planned_legs.is_empty():
		return "No route · " + str(dest.get("name",""))
	var direction := ""
	var here := live_position()
	if _plan_driving and first_walk > 3.0 and here.distance_to(planned_legs[0][-1]) <= 4.0:
		return "Park · Walk %d m %s" % [ceili(first_walk),NavData.compass(catalog.point(dest,is_chapter_map())-here)]
	for p: Vector2 in planned_legs[0]:
		if p.distance_to(here) > 1.5:
			direction = NavData.compass(p-here)
			break
	return "%d m %s · %s" % [ceili(first_distance),direction,dest.get("name","")]


func add_waypoint(id: String) -> bool:
	if waypoint_ids.has(id) or waypoint_ids.size() >= MAX_WAYPOINTS or _stop(id, is_chapter_map()).is_empty():
		return false
	arrival_time = 0
	waypoint_ids.append(id)
	_persist_route()
	_plan_dirty = true
	_update_plan(live_position(), is_chapter_map())
	_refresh_poi_list()
	_refresh_route_summary()
	queue_redraw()
	return true


func remove_last_waypoint() -> void:
	if not waypoint_ids.is_empty():
		waypoint_ids.pop_back()
		_persist_route()
		_plan_dirty = true
		_update_plan(live_position(), is_chapter_map())
		_refresh_poi_list()
		_refresh_route_summary()
		queue_redraw()


func clear_waypoints() -> void:
	arrival_time = 0
	waypoint_ids.clear()
	_persist_route()
	_plan_dirty = true
	_update_plan(live_position(), is_chapter_map())
	_refresh_poi_list()
	_refresh_route_summary()
	queue_redraw()


func _update_plan(here: Vector2, chapter: bool) -> void:
	if not here.is_finite():
		return
	var driving := GameState.player_mode == GameState.PlayerMode.IN_VEHICLE
	if not _plan_dirty and _plan_driving == driving and _plan_chapter == chapter and here.distance_to(_plan_origin) < (3.0 if driving else 1.0):
		return
	# Only the first leg changes while moving. Rebuild the tail on edits and mode switches.
	if _plan_dirty or _plan_driving != driving or _plan_chapter != chapter:
		_queued_legs.clear()
	_plan_dirty = false
	_plan_origin = here
	_plan_chapter = chapter
	_plan_driving = driving
	planned_legs.clear()
	first_distance = 0
	first_walk = 0
	planned_distance = 0.0
	planned_access = 0.0
	planned_missing = false
	var from := here
	for id in waypoint_ids:
		var p := _stop(id, chapter)
		if p.is_empty():
			planned_missing = true
			break
		var destination := catalog.point(p, chapter)
		var leg: Dictionary
		if not planned_legs.is_empty() and _queued_legs.has(id):
			leg = _queued_legs[id]
		elif driving or (map_profile == "town_chapter" and maxf(from.y, destination.y) > Coast.START.y):
			leg = road_network.route(from,destination)
		elif _is_island():
			leg = geography.walking_route(from,destination)
		else:
			leg = _town_walk(from,destination,chapter)
		if leg.points.is_empty():
			planned_missing = true
			break
		if planned_legs.is_empty():
			first_distance = float(leg.distance) + float(leg.get("access_distance",0.0))
			if driving:
				first_walk = destination.distance_to(leg.points[-1])
		else:
			_queued_legs[id] = leg
		planned_legs.append(leg.points)
		planned_distance += float(leg.distance)
		planned_access += float(leg.get("access_distance",0.0))
		from = destination
	_refresh_route_summary()


func _refresh_route_summary() -> void:
	if not _route_label:
		return
	if waypoint_ids.is_empty():
		_route_label.text = "No planned route"
		return
	var names := PackedStringArray()
	for id in waypoint_ids:
		var p := _stop(id, is_chapter_map())
		names.append(str(p.get("name", id)))
	var summary := "%d m walking estimate" % ceili(planned_distance)
	if planned_missing:
		summary = "Route incomplete"
	elif _plan_driving or planned_access > 0:
		summary = "%d m road + %d m access" % [ceili(planned_distance),ceili(planned_access)]
		if _plan_driving and first_walk > 3:
			summary += "\nFirst stop · Walk %d m from road" % ceili(first_walk)
	elif _is_island():
		summary = "%d m cross-country estimate" % ceili(planned_distance)
	_route_label.text = "%s\n%s" % [" → ".join(names),summary]


func _gui_input(event: InputEvent) -> void:
	if not expanded:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			change_zoom(1.0 / 1.2)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			change_zoom(1.2)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and area.has_point(event.position):
			add_custom_pin(screen_to_world(event.position))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = area.has_point(event.position)
				_drag_start = event.position
			else:
				if _dragging and _drag_start.distance_to(event.position) < 5.0:
					for p in filtered_pois(is_chapter_map()):
						if _map(catalog.point(p, is_chapter_map())).distance_to(event.position) <= 12.0:
							_select_stop(str(p.id))
							break
				_dragging = false
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		atlas_center -= event.relative / maxf(zoom, 0.0001)
		_clamp_center()
		queue_redraw()
		accept_event()


func handle_atlas_key(event: InputEventKey) -> bool:
	if not expanded or not event.pressed:
		return false
	match event.keycode:
		KEY_TAB: set_atlas_scope("town" if atlas_scope == "island" else "island")
		KEY_EQUAL, KEY_KP_ADD: change_zoom(1.0 / 1.2)
		KEY_MINUS, KEY_KP_SUBTRACT: change_zoom(1.2)
		KEY_HOME: recenter()
		KEY_BACKSPACE: remove_last_waypoint()
		KEY_W: atlas_center.y -= atlas_height * 0.05
		KEY_S: atlas_center.y += atlas_height * 0.05
		KEY_A: atlas_center.x -= atlas_height * 0.05
		KEY_D: atlas_center.x += atlas_height * 0.05
		_: return false
	_clamp_center()
	queue_redraw()
	return true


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
	var status_guard_y := size.y - 190.0 * ui_scale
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

	for entry in NavData.floorplan_floors(is_chapter_one):
		var fill := FLOOR_GARAGE if entry.kind == "garage" else FLOOR_INTERIOR
		_patch(entry.rect, fill)
	for block in NavData.CLINIC_BLOCK:
		_patch(block, Color("94785d"))
	if not is_chapter_one:
		for block in NavData.LEGACY_BLOCKS:
			if block.position.x > 10.0 and block.position.y > 8.0 and block.position.y < 50.0:
				_patch(block, Color("94785d"))

	if not expanded and zoom >= 3.2:
		for fix in NavData.fixtures(is_chapter_one):
			_patch(fix.rect, VEHICLE_PARKED if fix.kind == "vehicle" else FIXTURE)

	var ext_w := clampf(zoom * 0.32, 1.8, 3.6) * ui_scale * 0.85
	var int_w := clampf(zoom * 0.22, 1.2, 2.5) * ui_scale * 0.85
	for seg in NavData.floorplan_walls(is_chapter_one):
		_draw_clipped_line(seg[0], seg[1], WALL_INTERIOR if seg[2] else WALL, int_w if seg[2] else ext_w)

	for door in NavData.DOORWAYS:
		var is_active := active_door.is_finite() and active_door.distance_to(door.point) < 1.2
		_draw_doorway_tick(door, is_active)


func _draw_route(pts: Array) -> void:
	if pts.size() < 2:
		return
	for i in range(pts.size() - 1):
		var clipped := _clip_segment(_map(pts[i]), _map(pts[i + 1]), area.grow(-2.0))
		if clipped.size() < 2 or clipped[0].distance_to(clipped[1]) < 2.0:
			continue
		draw_line(clipped[0], clipped[1], ROUTE_BG, 4.2 * ui_scale * 0.85, true)
		draw_dashed_line(clipped[0], clipped[1], GOLD if i == 0 else INK, 2.2 * ui_scale * 0.85, 6.0 * ui_scale * 0.85, true)
	for i in range(1, pts.size() - 1):
		var wp := _map(pts[i])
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
	if Rect2(6,111,12,12).has_point(here) or Rect2(18,71,76,15).has_point(here) or near_bungalow or near_clinic or near_garage or near_airport:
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
	var pos: Vector3 = _driven_vehicle().global_position if driving else world.player.global_position
	var here := Vector2(pos.x, pos.z)
	var goal: Dictionary = world.navigation_goal()
	var has_goal := not goal.is_empty()
	var target := Vector2.ZERO
	var route := {}
	var active_door := Vector2.INF
	var caption := "Free exploration"
	var sub_caption := "Press M to expand map"
	var is_chapter_one := is_chapter_map()

	if has_goal:
		target = Vector2(goal.point.x, goal.point.z)
		route = road_network.route(here, target) if driving or (is_chapter_one and here.y > Coast.START.y) else NavData.compute_route(here, target, is_chapter_one)
		last_route = route
		var dist_m := ceili(here.distance_to(target))
		var bearing := NavData.compass(target - here)
		caption = "%s · %d m %s" % [goal.label, dist_m, bearing]
		if route.points.is_empty():
			sub_caption = "No route available"
		else:
			if not driving: active_door = NavData.active_doorway_highlight(route, target)
			sub_caption = str(route.turn_hint)
	else:
		last_route = {}
		last_pin_state = {}
		if not waypoint_ids.is_empty():
			var next := _stop(waypoint_ids[0], is_chapter_one)
			caption = "Route: %s" % next.get("name", "Destination")

	if expanded:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.07, 0.80))
		var map_w := maxf(200.0, size.x - 344.0)
		var map_h := maxf(160.0, size.y - 145.0)
		area = Rect2(22.0, 77.0, map_w, map_h)
		focus = atlas_center
		zoom = area.size.y / atlas_height
	else:
		var mini_w := 228.0 * ui_scale
		var mini_h := 152.0 * ui_scale
		area = Rect2(16.0 * ui_scale, 44.0 * ui_scale, mini_w, mini_h)
		focus = here.lerp(target, 0.18) if (has_goal and not driving and here.distance_to(target) < 16.0) else here
		zoom = (0.65 if driving else 1.4) if _is_island() or (is_chapter_one and here.y > 260) else _compute_minimap_zoom(here, target, driving, has_goal)

	var header_h := 26.0 * ui_scale
	var optional := guidance() if not expanded else ""
	var footer_h := ((44.0 if (has_goal and not expanded) else 28.0) + (18.0 if not optional.is_empty() else 0.0)) * ui_scale
	var frame := area.grow_individual(2.0 * ui_scale, header_h, 2.0 * ui_scale, footer_h)
	draw_rect(frame, INK)
	draw_rect(frame, Color(0.88, 0.62, 0.24, 0.45), false, 1.0)
	draw_rect(area, SAND)

	if _viewing_island():
		_draw_island()
	else:
		_patch(Rect2(-500.0, -500.0, 440.0, 1000.0), WATER)
		_patch(Rect2(-60.0, -500.0, 8.0, 1000.0), Color("eed8a2"))
		for grove in groves:
			var tree := _map(Vector2(grove.x, grove.z))
			var radius := 2.3 * zoom
			if area.grow(-radius).has_point(tree):
				draw_circle(tree, radius, Color("839570"))
		for street in NavData.STREETS:
			_patch(street, PAPER)

		_draw_floorplans(is_chapter_one or _is_viewing_other_region(), active_door)

		if expanded:
			for depth in [103.0, 120.0, 138.0]:
				for y in range(-55, 255, 5):
					var x: float = depth + sin(y * 0.04 + depth * 0.2) * 7.0 + cos(y * 0.08) * 4.0
					var x2: float = depth + sin((y + 5) * 0.04 + depth * 0.2) * 7.0 + cos((y + 5) * 0.08) * 4.0
					_draw_clipped_line(Vector2(x, y), Vector2(x2, y + 5), Color("afa681"), 1.2)
			var bar := area.end - Vector2(20, 17)
			var metres := 10.0 if zoom > 4.0 else 50.0
			draw_line(bar - Vector2(metres * zoom, 0), bar, INK, 3.0)
			_label(bar - Vector2(45, 6), "%d m" % int(metres), INK, 12)

		else:
			var room_px := int(round(10.0 * ui_scale))
			for rm in NavData.ROOM_LABELS:
				if zoom >= rm.min_zoom:
					var rp := _map(rm.at)
					if area.grow(-18.0).has_point(rp):
						var tw := _label_width(rm.text, room_px)
						_label(rp - Vector2(tw * 0.5, -room_px * 0.35), rm.text, Color(0.22, 0.24, 0.20, 0.85), room_px)

	if is_chapter_one and not _viewing_island() and screen_to_world(area.end).y >= Coast.START.y:
		_patch(Rect2(-2000,260,4000,2500), WATER)
		_draw_relief(_alt_relief, _alt_roads, Coast.SHIFT)
		_draw_clipped_line(Coast.START, Coast.END, PAPER, clampf(7.6*zoom,1.4,9.0))
	if show_fog and _active_notes():
		_draw_fog()

	# Header
	var hdr_px := int(round(13.0 * ui_scale))
	var isla_open_hdr := _is_island() or GameState.is_isla_libre_unlocked()
	var hdr_title := ("ISLA LIBRE   /   76   [Tab: Town]" if _viewing_island() else ("PUERTO SOLÍS   /   76   [Tab: Island]" if isla_open_hdr else "PUERTO SOLÍS   /   76")) if expanded else ("M  ·  " + region_name())
	_label(area.position + Vector2(9.0 * ui_scale, -8.0 * ui_scale), hdr_title, PAPER, hdr_px)
	var north_txt := "↑ N"
	_label(Vector2(area.end.x - _label_width(north_txt, hdr_px) - 9.0 * ui_scale, area.position.y - 8.0 * ui_scale), north_txt, GOLD, hdr_px)

	# Footer
	var ftr_px := int(round(12.0 * ui_scale))
	var max_ftr_w := area.size.x - 16.0 * ui_scale
	var clipped_caption := _ellipsize(caption, ftr_px, max_ftr_w if not expanded else max_ftr_w * 0.55)
	_label(Vector2(area.position.x + 8.0 * ui_scale, area.end.y + 17.0 * ui_scale), clipped_caption, GOLD, ftr_px)
	if expanded:
		var legend := "▲ You · ◆ Goal · ○ New · ❶ Stop"
		var lw := _label_width(legend, ftr_px)
		_label(Vector2(area.end.x - lw - 8.0 * ui_scale, area.end.y + 17.0 * ui_scale), legend, PAPER, ftr_px)
	elif has_goal:
		var hint := _ellipsize(sub_caption, ftr_px, max_ftr_w)
		_label(Vector2(area.position.x + 8.0 * ui_scale, area.end.y + 34.0 * ui_scale), hint, PAPER, ftr_px)

	if not optional.is_empty():
		_label(Vector2(area.position.x+8.0*ui_scale,area.end.y+footer_h-10.0*ui_scale),_ellipsize(optional,ftr_px,max_ftr_w),Color("#89e6da"),ftr_px)

	# Optional routes are distinct from the gold mission objective.
	var other_region := _is_viewing_other_region()
	var active_cat := _active_catalog()
	var active_notes := _active_notes()
	if not other_region:
		for leg in planned_legs:
			for i in range(leg.size() - 1):
				_draw_clipped_line(leg[i], leg[i + 1], CUSTOM_ROUTE_COLOR, 3.0)
	var poi_entries: Array = filtered_pois(is_chapter_one) if expanded else active_cat.available(is_chapter_one)
	var labels: Array[Rect2] = []
	for p in poi_entries:
		var spot: Vector2 = _map(active_cat.point(p, is_chapter_one or other_region))
		if not area.grow(-11.0).has_point(spot):
			continue
		var visited: bool = (active_notes != null and active_notes.discovered.has(str(p.id))) or (not _viewing_island() and GameState.get_flag("atlas_discovered_" + str(p.id)))
		var color: Color = active_cat.category_color(p.category)
		draw_circle(spot, 5.5, INK)
		if visited:
			match str(p.category):
				"transport": draw_rect(Rect2(spot - Vector2(3, 3), Vector2(6, 6)), color)
				"home": draw_colored_polygon(PackedVector2Array([spot + Vector2(0,-4), spot + Vector2(4,0), spot + Vector2(3,4), spot + Vector2(-3,4), spot + Vector2(-4,0)]), color)
				"nature": draw_colored_polygon(PackedVector2Array([spot + Vector2(0,-4), spot + Vector2(4,4), spot + Vector2(-4,4)]), color)
				_: draw_circle(spot, 3.2, color)
		else:
			draw_arc(spot, 3.5, 0, TAU, 16, PAPER, 1.3, true)
		if expanded:
			var label_text := str(p.name)
			var label_w := _label_width(label_text, 13)
			var origin := spot + Vector2(9, 4)
			if origin.x + label_w > area.end.x - 8:
				origin.x = spot.x - label_w - 9
			var bounds := Rect2(origin - Vector2(2, 13), Vector2(label_w + 4, 17))
			var overlaps := false
			for other in labels:
				if other.intersects(bounds):
					overlaps = true
					break
			if area.encloses(bounds) and not overlaps:
				draw_rect(bounds, Color(0.96, 0.91, 0.80, 0.90))
				_label(origin, label_text, INK, 13)
				labels.append(bounds)
	if not other_region:
		for i in waypoint_ids.size():
			var p := _stop(waypoint_ids[i], is_chapter_one)
			if p.is_empty():
				continue
			var pos_px := _map(catalog.point(p, is_chapter_one))
			var pin_bounds := area.grow(-12.0)
			if i == 0 and not expanded and not pin_bounds.has_point(pos_px):
				pos_px = _edge(pin_bounds, pos_px - area.get_center())
			if pin_bounds.grow(0.1).has_point(pos_px):
				draw_circle(pos_px, 10.0, CUSTOM_ROUTE_COLOR)
				draw_arc(pos_px, 10.0, 0, TAU, 32, PAPER, 1.5, true)
				_label(pos_px + Vector2(-4, 5), str(i + 1), PAPER, 14)


	# Parked sedan marker
	var show_parking := MissionManager.active_mission_id == "mission_02" or MissionManager.active_mission_id == "CH01_M04"
	if not other_region and not driving and (_is_island() or (is_chapter_one and GameState.get_flag("CH01_COMPLETE")) or (MissionManager.current_phase == MissionManager.Phase.GAMEPLAY and show_parking)):
		var car: Vector3 = world.mateo_car.global_position
		var parked := _map(Vector2(car.x, car.z))
		if area.grow(-10.0 * ui_scale).has_point(parked):
			draw_circle(parked, 8.5 * ui_scale, INK)
			_label(parked + Vector2(-4.0 * ui_scale, 4.0 * ui_scale), "P", PAPER, int(round(11.0 * ui_scale)))

	# Player chevron
	var center := _map(here)
	if not other_region and area.grow(-4.0).has_point(center):
		var actor: Node3D = _driven_vehicle() if driving else world.player.rig
		var front := -actor.global_basis.z if is_instance_valid(actor) else -camera.global_basis.z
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
	if has_goal and not other_region:
		var pin := _map(target)
		var pin_in_area := area.grow(-9.0 * ui_scale).has_point(pin)
		if not pin_in_area:
			pin = _edge(area.grow(-9.0 * ui_scale), (pin - area.get_center()).normalized())
		_draw_route(route.points)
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

func _draw_island() -> void:
	draw_rect(area,WATER)
	_draw_relief(_alt_relief if _is_viewing_other_region() else relief,
		_alt_roads if _is_viewing_other_region() else road_network, Vector2.ZERO)
	if expanded:
		var metres := 100.0 if zoom > 0.7 else 500.0
		var bar := area.end - Vector2(20,17)
		_label(bar-Vector2(55,6),"%d m" % int(metres),PAPER,12)
		draw_line(bar-Vector2(metres*zoom,0),bar,PAPER,3)

func _draw_relief(tex: ImageTexture, roads: RefCounted, offset: Vector2) -> void:
	var view := Rect2(screen_to_world(area.position) - offset, area.size / zoom).intersection(Geo.BOUNDS)
	if not view.has_area(): return
	var pixels := Vector2(tex.get_size())
	var src := Rect2((view.position - Geo.BOUNDS.position) / Geo.BOUNDS.size * pixels,view.size / Geo.BOUNDS.size * pixels)
	draw_texture_rect_region(tex,Rect2(_map(view.position + offset),view.size*zoom),src)
	for edge in roads.edges:
		_draw_clipped_line(roads.nodes[edge[0]] + offset, roads.nodes[edge[1]] + offset, PAPER,clampf(7.6*zoom,1.4,9.0))


func _draw_fog() -> void:
	var step := _tile_size()
	var view := Rect2(screen_to_world(area.position),area.size/zoom).intersection(_bounds())
	if not view.has_area(): return
	var active_notes := _active_notes()
	if active_notes == null: return
	# Batch contiguous unexplored cells across wide chapter views.
	var first := floori(view.position.x/step)
	var end := ceili(view.end.x/step)
	for z in range(floori(view.position.y/step),ceili(view.end.y/step)):
		var start := first
		for x in range(first,end+1):
			if x == end or active_notes.tiles.has("%d:%d" % [x,z]):
				if x > start:
					_patch(Rect2(start*step,z*step,(x-start)*step,step),Color(0.09,0.15,0.19,0.56))
				start = x + 1

# Native A* on a half-metre town grid. Build once per atlas, never per draw.
# The blocked cells include the same player clearance as the mission planner.
var _walk_grid: AStarGrid2D
var _walk_boxes: Array[Rect2]
var _walk_chapter := false

func _town_walk(start: Vector2, finish: Vector2, chapter: bool) -> Dictionary:
	if not _walk_grid or chapter != _walk_chapter:
		_walk_chapter = chapter
		_walk_boxes = NavData._collider_rects(chapter)
		_walk_grid = AStarGrid2D.new()
		_walk_grid.region = Rect2i(-124,-205,350,689)
		_walk_grid.cell_size = Vector2(0.5,0.5)
		_walk_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_walk_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		_walk_grid.update()
		for box in _walk_boxes:
			var low := Vector2i((box.position*2).ceil())
			var high := Vector2i((box.end*2).floor())
			var blocked := Rect2i(low,high-low+Vector2i.ONE).intersection(_walk_grid.region)
			if blocked.has_area():
				_walk_grid.fill_solid_region(blocked)
	if NavData._line_clear(start,finish,_walk_boxes):
		return {"points":[start,finish],"distance":start.distance_to(finish)}
	var a := Vector2i((start*2).round())
	var b := Vector2i((finish*2).round())
	if _walk_grid.is_in_boundsv(a) and _walk_grid.is_in_boundsv(b) and not _walk_grid.is_point_solid(a) and not _walk_grid.is_point_solid(b):
		var raw := _walk_grid.get_point_path(a,b)
		if not raw.is_empty():
			raw.append(finish)
			var path := [start]
			var length := 0.0
			var at := start
			var i := 0
			while i < raw.size():
				# Skip visible spans, checking every retained segment for narrow walls.
				var j := mini(i+32,raw.size()-1)
				while j >= i and not NavData._line_clear(at,raw[j],_walk_boxes):
					j -= 1
				if j < i:
					break
				length += at.distance_to(raw[j])
				at = raw[j]
				path.append(at)
				i = j+1
			if i == raw.size():
				return {"points":path,"distance":length}
	return NavData.compute_route(start,finish,chapter)
