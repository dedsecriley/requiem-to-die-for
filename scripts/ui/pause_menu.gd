extends Control
const T := preload("res://scripts/ui/menu_theme.gd")
const Pages := preload("res://scripts/ui/menu_pages.gd")
signal resume_requested
signal map_requested
signal leave_requested(destination: String)
var host: Node
var body: VBoxContainer
var heading: Label
var section := "main"
var status: Label
var previous := "main"

func _ready() -> void:
	theme = T.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.055,0.085,0.08,0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var slab := PanelContainer.new()
	slab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slab.anchor_right = 0.59
	slab.offset_left = 24
	slab.offset_top = 24
	slab.offset_right = -12
	slab.offset_bottom = -24
	add_child(slab)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	slab.add_child(col)
	var brand := T.wordmark()
	brand.custom_minimum_size = Vector2(0,84)
	col.add_child(brand)
	heading = T.label("PAUSED",32,T.COPPER)
	col.add_child(heading)
	status = T.label("",17,T.MUTED)
	col.add_child(status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 3)
	scroll.add_child(body)
	hide()

func checkpoint_available() -> bool:
	var scene := get_tree().current_scene
	if not is_instance_valid(scene) or CinematicDirector.is_playing or GameState.player_mode not in [GameState.PlayerMode.ON_FOOT, GameState.PlayerMode.IN_VEHICLE]:
		return false
	if scene.scene_file_path.ends_with("island_exploration.tscn") and bool(scene.get("campaign_integrated")):
		return true
	return scene.scene_file_path.ends_with("chapter_play.tscn") and SaveManager.valid_checkpoint(SaveManager.CHAPTER_AUTOSAVE)

func add_action(caption: String, action: Callable, enabled := true) -> Button:
	var b := T.button(caption,action,22)
	b.disabled = not enabled
	body.add_child(b)
	return b

func clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()

func show_section(page := "main", message := "") -> void:
	section = page
	clear_body()
	heading.text = "PAUSED" if page == "main" else page.to_upper().replace("_"," ")
	status.text = message if not message.is_empty() else ("1976 · Isla Libre" if is_instance_valid(get_tree().current_scene) and get_tree().current_scene.scene_file_path.ends_with("island_exploration.tscn") else "1976 · Puerto Solís")
	match page:
		"main":
			add_action("Resume",func(): resume_requested.emit())
			add_action("Atlas / Map",func(): map_requested.emit(),host != null and host.has_method("_is_map_available") and host._is_map_available())
			add_action("Journal & missions",show_section.bind("journal"))
			add_action("Inventory & provisions",show_section.bind("inventory"))
			add_action("Progress",show_section.bind("progress"))
			var scene := get_tree().current_scene
			if is_instance_valid(scene) and scene.has_method("_replay_cut"):
				add_action("Replay last cinematic",func():
					resume_requested.emit()
					scene._replay_cut(),not str(scene.get("last_cut")).is_empty() and not CinematicDirector.is_playing and GameState.player_mode == GameState.PlayerMode.ON_FOOT)
			add_action("Save checkpoint",show_section.bind("save"),checkpoint_available())
			add_action("Load record",show_section.bind("load"),not SaveManager.latest_checkpoint().is_empty())
			add_action("Restart checkpoint",func(): confirm_load(SaveManager.CHAPTER_AUTOSAVE),checkpoint_available())
			add_action("Settings",show_section.bind("settings"))
			add_action("Controls",show_section.bind("controls"))
			add_action("Return to title",func(): confirm_leave("title"))
			add_action("Quit game",func(): confirm_leave("quit"))
		"settings":
			Pages.settings(body)
			# Settings owns an inner scrolling region; constrain its height.
			body.get_child(0).custom_minimum_size.y = 360
		"controls": Pages.controls(body)
		"journal": Pages.journal(body)
		"inventory": Pages.inventory(body)
		"progress":
			Pages.text(body,"Completed missions: %d" % MissionManager.completed_missions.size())
			Pages.text(body,"Workshop contracts: %d · Reputation: %d" % [int(GameState.business_state.get("contracts_completed",0)),int(GameState.business_state.get("reputation",0))])
			Pages.text(body,"Checkpoint: " + MissionManager.current_checkpoint)
		"save":
			Pages.text(body,"Copies the last stable autosave, not your exact paused position.")
			Pages.saves(body,confirm_copy,true)
		"load":
			Pages.text(body,"Loading replaces the current session. Uncheckpointed progress will be lost.")
			Pages.saves(body,confirm_load)
	if page != "main":
		add_action("Back",show_section.bind("main"))
	visible = true
	T.focus_first(body)

func confirm_copy(slot: String) -> void:
	previous = "save"
	confirmation("Save " + SaveManager.slot_name(slot) + "?", "This replaces that record with the last stable campaign checkpoint.",func():
		var scene := get_tree().current_scene
		if is_instance_valid(scene) and scene.has_method("save_coast_checkpoint"):
			scene.save_coast_checkpoint()
		elif is_instance_valid(scene) and scene.has_method("save_island_checkpoint") and bool(scene.get("campaign_integrated")):
			scene.call("save_island_checkpoint")
		var ok := SaveManager.copy_checkpoint(slot) if checkpoint_available() else false
		show_section("save","Checkpoint copied." if ok else "Save failed. The previous record has not been replaced."))

func confirm_load(slot: String) -> void:
	previous = section
	confirmation("Load " + SaveManager.slot_name(slot) + "?", "Any progress since the last checkpoint will be lost.",func():
		if SaveManager.request_resume(slot):
			leave_requested.emit("load")
		else:
			show_section("load","Record could not be read."))

func confirm_leave(destination: String) -> void:
	previous = "main"
	section = "confirm"
	clear_body()
	heading.text = "LEAVE SESSION?"
	Pages.text(body,"Uncheckpointed progress will be lost. Existing records are preserved.")
	add_action("Cancel",show_section.bind("main"))
	add_action("Exit without saving",func(): leave_requested.emit(destination))
	if checkpoint_available():
		add_action("Copy checkpoint & exit",func():
			var scene := get_tree().current_scene
			if is_instance_valid(scene) and scene.has_method("save_coast_checkpoint"):
				scene.save_coast_checkpoint()
			elif is_instance_valid(scene) and scene.has_method("save_island_checkpoint") and bool(scene.get("campaign_integrated")):
				scene.call("save_island_checkpoint")
			if SaveManager.copy_checkpoint(SaveManager.EXIT_SLOT):
				leave_requested.emit(destination)
			else:
				show_section("main","Exit backup failed. Your game is still paused."))
		Pages.text(body,"Copies the last autosave to Exit backup, replacing the previous exit backup.")
	T.focus_first(body)

func confirmation(title_text: String, message: String, action: Callable) -> void:
	section = "confirm"
	heading.text = title_text
	clear_body()
	Pages.text(body,message)
	add_action("Cancel",func(): show_section(previous))
	add_action("Confirm",action)
	T.focus_first(body)

func back() -> void:
	if section == "main":
		resume_requested.emit()
	else:
		show_section(previous if section == "confirm" else "main")

static func leave(tree: SceneTree, destination: String) -> void:
	CinematicDirector.abort_for_scene_change()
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
