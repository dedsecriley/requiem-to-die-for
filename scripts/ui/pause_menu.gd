extends Control
## AAA open-world two-column Pause Hub (Far Cry 5 / RDR2 editorial restraint).
## Consolidates World & Weather, Time/Fast-Forward, Field Kit supplies, opt-in Activities,
## 1976 Car Radio, Save/Load, Settings, Controls, and Session Leave in one clean menu.
const T := preload("res://scripts/ui/menu_theme.gd")
const Pages := preload("res://scripts/ui/menu_pages.gd")

signal resume_requested
signal map_requested
signal leave_requested(destination: String)

var host: Node
var rail: VBoxContainer
var body: VBoxContainer
var heading: Label
var status: Label
var meta_badge: Label
var section := "main"
var previous := "main"
var _nav_buttons: Dictionary = {}

func _ready() -> void:
	theme = T.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Atmospheric translucent dark-teal vignette over the live frozen 3D world
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.055, 0.06, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.04, 0.045, 0.92), Color(0.03, 0.05, 0.055, 0.45), Color(0.02, 0.035, 0.04, 0.75)])
	grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	var vignette := TextureRect.new()
	vignette.texture = grad_tex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	# Left Vertical Navigation Rail (28% width)
	var left_panel := PanelContainer.new()
	left_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_panel.anchor_right = 0.29
	left_panel.offset_left = 28
	left_panel.offset_top = 28
	left_panel.offset_right = -10
	left_panel.offset_bottom = -28
	left_panel.add_theme_stylebox_override("panel", T.style(Color(0.07, 0.105, 0.105, 0.92), Color(0.45, 0.54, 0.50, 0.35)))
	add_child(left_panel)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_col)

	var brand := T.wordmark()
	brand.custom_minimum_size = Vector2(0, 72)
	left_col.add_child(brand)

	meta_badge = T.label("1976 · PUERTO SOLÍS", 15, T.COPPER)
	left_col.add_child(meta_badge)

	var sep := HSeparator.new()
	left_col.add_child(sep)

	var rail_scroll := ScrollContainer.new()
	rail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(rail_scroll)

	rail = VBoxContainer.new()
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail.add_theme_constant_override("separation", 4)
	rail_scroll.add_child(rail)

	_build_rail()

	# Right Editorial Content Panel (68% width)
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right_panel.anchor_left = 0.30
	right_panel.offset_left = 10
	right_panel.offset_top = 28
	right_panel.offset_right = -28
	right_panel.offset_bottom = -28
	right_panel.add_theme_stylebox_override("panel", T.style(Color(0.085, 0.12, 0.12, 0.88), Color(0.45, 0.54, 0.50, 0.30)))
	add_child(right_panel)

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 10)
	right_panel.add_child(right_col)

	heading = T.label("OVERVIEW", 32, T.COPPER)
	right_col.add_child(heading)
	status = T.label("", 17, T.MUTED)
	right_col.add_child(status)

	var rsep := HSeparator.new()
	right_col.add_child(rsep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	right_col.add_child(scroll)

	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	hide()


func _build_rail() -> void:
	var tabs := [
		["resume", "RESUME", func(): resume_requested.emit()],
		["main", "OVERVIEW", show_section.bind("main")],
		["world", "WORLD & WEATHER", show_section.bind("world")],
		["field_kit", "FIELD KIT & SUPPLIES", show_section.bind("field_kit")],
		["activities", "ACTIVITIES", show_section.bind("activities")],
		["radio", "1976 RADIO", show_section.bind("radio")],
		["save", "SAVE / LOAD", show_section.bind("save")],
		["settings", "SETTINGS", show_section.bind("settings")],
		["controls", "CONTROLS", show_section.bind("controls")],
		["leave", "LEAVE SESSION", func(): confirm_leave("title")],
	]
	for t in tabs:
		var b := T.button(t[1], t[2], 20)
		b.custom_minimum_size.y = 38
		rail.add_child(b)
		_nav_buttons[t[0]] = b


func _highlight_rail(active_id: String) -> void:
	for k in _nav_buttons.keys():
		var b: Button = _nav_buttons[k]
		var is_active: bool = (str(k) == active_id) or (active_id in ["load"] and str(k) == "save") or (active_id in ["journal", "inventory", "progress"] and str(k) == "activities")
		b.add_theme_stylebox_override("normal", T.style(Color(0.24, 0.25, 0.19, 0.72), T.COPPER, true) if is_active else T.style(Color(0.07, 0.12, 0.12, 0.05)))


func _region_label() -> String:
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.scene_file_path.ends_with("island_exploration.tscn"):
		return "ISLA LIBRE"
	return "PUERTO SOLÍS"


func _is_free_roam_supplies_active(scene: Node) -> bool:
	if not is_instance_valid(scene):
		return false
	if scene.scene_file_path.ends_with("island_exploration.tscn"):
		return true
	if scene.has_method("is_free_roam_active"):
		return bool(scene.call("is_free_roam_active"))
	var st: Variant = scene.get("stage")
	return str(st) == "complete"


func _get_daily_controller(scene: Node) -> Node:
	if not is_instance_valid(scene):
		return null
	if scene.has_node("SolisDailyLife"):
		return scene.get_node("SolisDailyLife")
	if scene.get("supplies") != null and scene.has_method("serve"):
		return scene
	return null


func checkpoint_available() -> bool:
	var scene := get_tree().current_scene
	if not is_instance_valid(scene) or CinematicDirector.is_playing or GameState.player_mode not in [GameState.PlayerMode.ON_FOOT, GameState.PlayerMode.IN_VEHICLE]:
		return false
	if scene.scene_file_path.ends_with("island_exploration.tscn") and bool(scene.get("campaign_integrated")):
		return true
	return scene.scene_file_path.ends_with("chapter_play.tscn") and SaveManager.valid_checkpoint(SaveManager.CHAPTER_AUTOSAVE)


func add_action(caption: String, action: Callable, enabled := true) -> Button:
	var b := T.button(caption, action, 21)
	b.disabled = not enabled
	body.add_child(b)
	return b


func _add_card(title_text: String, subtitle_text := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", T.style(Color(0.06, 0.095, 0.098, 0.85), Color(0.50, 0.58, 0.54, 0.28)))
	body.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(T.label(title_text.to_upper(), 20, T.COPPER))
	if not subtitle_text.is_empty():
		box.add_child(T.label(subtitle_text, 17, T.MUTED))
	return box


func clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()


func show_section(page := "main", message := "") -> void:
	section = page
	clear_body()
	_highlight_rail(page)
	var clock_str := TimeWeatherManager.get_formatted_clock()
	var w_name := TimeWeatherManager.get_weather_name()
	meta_badge.text = "1976 · %s\n%s · %s" % [_region_label(), clock_str, w_name]
	heading.text = "OVERVIEW" if page == "main" else page.to_upper().replace("_", " ")
	status.text = message if not message.is_empty() else ("%s  ·  %s  ·  %s" % [_region_label(), clock_str, w_name])

	var scene := get_tree().current_scene
	match page:
		"main":
			var obj := MissionManager.current_objective if not MissionManager.current_objective.is_empty() else "Free Exploration"
			var ov := _add_card("Current Situation", obj)
			ov.add_child(T.label("Health: %d / %d   ·   Stamina: %d / %d   ·   Radio: %s" % [
				roundi(HealthSystem.health), roundi(HealthSystem.max_health),
				roundi(HealthSystem.stamina), roundi(HealthSystem.max_stamina),
				AudioManager.get_radio_station_name()
			], 18, T.IVORY))
			var quick := _add_card("Quick Actions")
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			quick.add_child(row)
			var b_res := T.button("Resume Game", func(): resume_requested.emit(), 20)
			b_res.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b_res)
			var b_map := T.button("Open Atlas [M]", func(): map_requested.emit(), 20)
			b_map.disabled = not (host != null and host.has_method("_is_map_available") and host._is_map_available())
			b_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b_map)
			var b_w := T.button("Weather: " + w_name, func():
				TimeWeatherManager.cycle_weather()
				show_section("main", "Weather set to " + TimeWeatherManager.get_weather_name() + "."), 20)
			b_w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b_w)
			if is_instance_valid(scene) and scene.has_method("_replay_cut"):
				var can_rep := not str(scene.get("last_cut")).is_empty() and not CinematicDirector.is_playing and GameState.player_mode == GameState.PlayerMode.ON_FOOT
				add_action("Replay Last Cinematic", func():
					resume_requested.emit()
					scene._replay_cut(), can_rep)
			add_action("Save Checkpoint", show_section.bind("save"), checkpoint_available())
			add_action("Load Record", show_section.bind("load"), not SaveManager.latest_checkpoint().is_empty())
			add_action("Restart Checkpoint", func(): confirm_load(SaveManager.CHAPTER_AUTOSAVE), checkpoint_available())
			add_action("Quit to Desktop", func(): confirm_leave("quit"))

		"world":
			var wc := _add_card("Weather Presets", "Changes sky, clouds, rain, fog, puddles, road traction, and automatic wipers.")
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 8)
			grid.add_theme_constant_override("v_separation", 8)
			wc.add_child(grid)
			var presets := ["Clear", "Overcast", "Light Rain", "Coastal Fog", "Heavy Rain", "Windy"]
			for i in presets.size():
				var lbl: String = ("● " if TimeWeatherManager.current_weather == i else "") + str(presets[i])
				var btn := T.button(lbl, func(idx := i):
					TimeWeatherManager.set_weather(idx)
					TimeWeatherManager.forecast = 2.0
					var t := TimeWeatherManager.weather_targets(idx)
					TimeWeatherManager.climate = TimeWeatherManager.climate.lerp(t, 0.7)
					match idx:
						TimeWeatherManager.Weather.RAIN: TimeWeatherManager.wetness = maxf(TimeWeatherManager.wetness, 0.4)
						TimeWeatherManager.Weather.STORM: TimeWeatherManager.wetness = maxf(TimeWeatherManager.wetness, 0.8)
						_: TimeWeatherManager.wetness *= 0.25
					show_section("world", "Weather set to " + TimeWeatherManager.get_weather_name() + "."), 19)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(btn)

			var tc := _add_card("Time of Day & Clock Speed", "Adjusts sun angle, sky lighting, and automatic nighttime streetlamps. Physics stay 1×.")
			var hrow := HBoxContainer.new()
			hrow.add_theme_constant_override("separation", 10)
			tc.add_child(hrow)
			var tlbl := T.label("Clock: " + clock_str + " (" + TimeWeatherManager.phase_name() + ")", 19, T.IVORY)
			tlbl.custom_minimum_size.x = 220
			hrow.add_child(tlbl)
			var slider := HSlider.new()
			slider.min_value = 0.0
			slider.max_value = 23.95
			slider.step = 0.25
			slider.value = TimeWeatherManager.time_of_day_hours
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hrow.add_child(slider)
			slider.value_changed.connect(func(v: float):
				TimeWeatherManager.time_of_day_hours = v
				TimeWeatherManager.time_changed.emit(v, TimeWeatherManager.get_formatted_clock())
				tlbl.text = "Clock: " + TimeWeatherManager.get_formatted_clock() + " (" + TimeWeatherManager.phase_name() + ")"
				meta_badge.text = "1976 · %s\n%s · %s" % [_region_label(), TimeWeatherManager.get_formatted_clock(), TimeWeatherManager.get_weather_name()])

			var qrow := HBoxContainer.new()
			qrow.add_theme_constant_override("separation", 8)
			tc.add_child(qrow)
			for q in [["Dawn 06:00", 6.0], ["Midday 12:30", 12.5], ["Sunset 17:45", 17.75], ["Night 22:30", 22.5]]:
				var qb := T.button(q[0], func(hr := float(q[1])):
					TimeWeatherManager.time_of_day_hours = hr
					TimeWeatherManager.time_changed.emit(hr, TimeWeatherManager.get_formatted_clock())
					show_section("world", "Time set to " + TimeWeatherManager.get_formatted_clock() + "."), 18)
				qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				qrow.add_child(qb)

			var fast_chk := CheckButton.new()
			fast_chk.text = "24× Fast-Forward Time (also hold N in-game)"
			fast_chk.button_pressed = TimeWeatherManager.pause_fast_clock
			fast_chk.toggled.connect(func(on: bool):
				TimeWeatherManager.pause_fast_clock = on
				status.text = "24× Fast-Forward enabled (physics remain 1×)." if on else "Normal 1× clock speed restored.")
			tc.add_child(fast_chk)

		"field_kit":
			var free_roam := _is_free_roam_supplies_active(scene)
			var daily := _get_daily_controller(scene)
			var cond_card := _add_card("Field Condition", "Hunger, thirst, warmth, and provisions are managed here — never cluttering the HUD.")
			if not free_roam:
				cond_card.add_child(T.label("Survival needs activate automatically during Free Roam after Mission 1.", 18, T.MUTED))
			else:
				var h := HealthSystem
				var state_tag := "Fever" if h.fever >= 0.7 else ("Chills" if h.fever > 0.35 else ("Warm" if h.warmth > 0.0 else "Steady"))
				cond_card.add_child(T.label("Food: %d%%   ·   Hydration: %d%%   ·   Condition: %s   ·   Phase: %s" % [
					roundi(100.0 - h.hunger * 100.0), roundi(100.0 - h.thirst * 100.0), state_tag, TimeWeatherManager.phase_name()
				], 19, T.IVORY))
				if daily and daily.get("supplies") != null:
					var sup: Dictionary = daily.get("supplies")
					var sup_card := _add_card("Provisions & Remedies", "Resupply automatically at Café Solís counter or any furnished kitchen.")
					var srow := HBoxContainer.new()
					srow.add_theme_constant_override("separation", 8)
					sup_card.add_child(srow)
					for item_spec in [["Eat Food (%d)" % int(sup.get("bite", 0)), "bite"], ["Drink Tea (%d)" % int(sup.get("sip", 0)), "sip"], ["Take Medicine (%d)" % int(sup.get("medicine", 0)), "medicine"]]:
						var cnt := int(sup.get(item_spec[1], 0))
						var sb := T.button(item_spec[0], func(k := str(item_spec[1])):
							if daily.has_method("consume_from_menu"):
								var msg: String = daily.call("consume_from_menu", k)
								show_section("field_kit", msg)
							else:
								resume_requested.emit()
								daily.call("serve", k), 19)
						sb.disabled = cnt <= 0
						sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						srow.add_child(sb)
			var inv_card := _add_card("Community Gifts & Inventory")
			Pages.inventory(inv_card)

		"activities":
			var act_card := _add_card("Opt-In Sandbox Activities", "Strictly player-initiated; zero compulsory combat in peaceful missions.")
			var practice: Node = scene.get_node_or_null("Practice") if is_instance_valid(scene) else null
			var street: Node = scene.get("street") if is_instance_valid(scene) else null
			var can_sandbox := _is_free_roam_supplies_active(scene) and not CinematicDirector.is_playing and GameState.player_mode == GameState.PlayerMode.ON_FOOT
			if practice:
				var p_active := bool(practice.get("active"))
				var pb := T.button("Stop Practice Range" if p_active else "Start Opt-In Practice Range", func():
					resume_requested.emit()
					if p_active:
						practice.call("stop")
					else:
						practice.call("begin"), 20)
				pb.disabled = not can_sandbox
				act_card.add_child(pb)
			else:
				act_card.add_child(T.label("Opt-in activities unlock during Free Roam after Mission 1.", 17, T.MUTED))
			if street:
				var s_active := bool(street.get("enabled"))
				var sb := T.button("End Street Events" if s_active else "Enable Opt-In Street Events", func():
					resume_requested.emit()
					street.call("enable", not s_active), 20)
				sb.disabled = not can_sandbox
				act_card.add_child(sb)
			var nav_card := _add_card("Navigation & Records")
			var b_atlas := T.button("Open Atlas / Map [M]", func(): map_requested.emit(), 20)
			b_atlas.disabled = not (host != null and host.has_method("_is_map_available") and host._is_map_available())
			nav_card.add_child(b_atlas)
			nav_card.add_child(T.button("Journal & Missions", show_section.bind("journal"), 20))
			nav_card.add_child(T.button("Campaign Progress", show_section.bind("progress"), 20))

		"radio":
			var rc := _add_card("1976 Coastal Radio Tuner", "All broadcast tracks are CC0 Public Domain. Also press [R] while driving to cycle stations.")
			for i in AudioManager.RADIO_STATIONS.size():
				var st: Dictionary = AudioManager.RADIO_STATIONS[i]
				var active_mark := "▶ " if AudioManager.current_radio_station == i else ""
				var rb := T.button(active_mark + str(st["name"]), func(idx := i):
					var tuned := AudioManager.set_radio_station(idx)
					show_section("radio", "Tuned: " + tuned), 20)
				rc.add_child(rb)

		"settings":
			Pages.settings(body)
			body.get_child(0).custom_minimum_size.y = 420
		"controls":
			Pages.controls(body)
		"journal":
			if host and host.has_method("populate_scenic_links") and host._is_map_available() and not host.navigation.scenic_stops().is_empty():
				host.populate_scenic_links(_add_card("Scenic routes","Select a destination to preview the route in the atlas."))
			Pages.journal(body)
		"inventory":
			Pages.inventory(body)
		"progress":
			Pages.text(body, "Completed missions: %d" % MissionManager.completed_missions.size())
			Pages.text(body, "Workshop contracts: %d · Reputation: %d" % [int(GameState.business_state.get("contracts_completed", 0)), int(GameState.business_state.get("reputation", 0))])
			Pages.text(body, "Checkpoint: " + MissionManager.current_checkpoint)
		"save":
			var sc := _add_card("Save & Load Records", "Copies the last stable autosave checkpoint.")
			var sw := HBoxContainer.new()
			sw.add_theme_constant_override("separation", 8)
			sc.add_child(sw)
			sw.add_child(T.button("Save Slots", show_section.bind("save"), 19))
			var lb := T.button("Load Slots", show_section.bind("load"), 19)
			lb.disabled = SaveManager.latest_checkpoint().is_empty()
			sw.add_child(lb)
			Pages.saves(body, confirm_copy, true)
		"load":
			Pages.text(body, "Loading replaces the current session. Uncheckpointed progress will be lost.")
			Pages.saves(body, confirm_load)

	if page != "main":
		add_action("Back to Overview", show_section.bind("main"))
	visible = true
	T.focus_first(body)


func confirm_copy(slot: String) -> void:
	previous = "save"
	confirmation("Save " + SaveManager.slot_name(slot) + "?", "This replaces that record with the last stable campaign checkpoint.", func():
		var scene := get_tree().current_scene
		if is_instance_valid(scene) and scene.has_method("save_coast_checkpoint"):
			scene.save_coast_checkpoint()
		elif is_instance_valid(scene) and scene.has_method("save_island_checkpoint") and bool(scene.get("campaign_integrated")):
			scene.call("save_island_checkpoint")
		var ok := SaveManager.copy_checkpoint(slot) if checkpoint_available() else false
		show_section("save", "Checkpoint copied." if ok else "Save failed. The previous record has not been replaced."))


func confirm_load(slot: String) -> void:
	previous = section
	confirmation("Load " + SaveManager.slot_name(slot) + "?", "Any progress since the last checkpoint will be lost.", func():
		if SaveManager.request_resume(slot):
			leave_requested.emit("load")
		else:
			show_section("load", "Record could not be read."))


func confirm_leave(destination: String) -> void:
	previous = "main"
	section = "confirm"
	clear_body()
	_highlight_rail("leave")
	heading.text = "LEAVE SESSION?"
	Pages.text(body, "Uncheckpointed progress will be lost. Existing records are preserved.")
	add_action("Cancel", show_section.bind("main"))
	add_action("Return to Title", func(): leave_requested.emit("title"))
	add_action("Quit to Desktop", func(): leave_requested.emit("quit"))
	if checkpoint_available():
		add_action("Copy Checkpoint & Exit", func():
			var scene := get_tree().current_scene
			if is_instance_valid(scene) and scene.has_method("save_coast_checkpoint"):
				scene.save_coast_checkpoint()
			elif is_instance_valid(scene) and scene.has_method("save_island_checkpoint") and bool(scene.get("campaign_integrated")):
				scene.call("save_island_checkpoint")
			if SaveManager.copy_checkpoint(SaveManager.EXIT_SLOT):
				leave_requested.emit(destination)
			else:
				show_section("main", "Exit backup failed. Your game is still paused."))
		Pages.text(body, "Copies the last autosave to Exit backup, replacing the previous exit backup.")
	T.focus_first(body)


func confirmation(title_text: String, message: String, action: Callable) -> void:
	section = "confirm"
	heading.text = title_text
	clear_body()
	Pages.text(body, message)
	add_action("Cancel", func(): show_section(previous))
	add_action("Confirm", action)
	T.focus_first(body)


func back() -> void:
	if section == "main":
		resume_requested.emit()
	else:
		show_section(previous if section == "confirm" else "main")


static func leave(tree: SceneTree, destination: String) -> void:
	CinematicDirector.abort_for_scene_change()
	AudioManager.exit_pause_music()
	AudioManager.stop_all()
	tree.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if destination == "quit":
		tree.quit()
	elif destination == "load":
		var target_scene := SaveManager.resume_scene_for_slot(SaveManager.requested_resume_slot)
		SaveManager.pending_island_campaign = target_scene.ends_with("island_exploration.tscn")
		tree.change_scene_to_file.call_deferred(target_scene)
	else:
		tree.change_scene_to_file.call_deferred("res://scenes/main/title_screen.tscn")


func _input(event: InputEvent) -> void:
	if host == null and visible and (event.is_action_pressed("pause_menu") or event.is_action_pressed("ui_cancel")):
		back()
		get_viewport().set_input_as_handled()
