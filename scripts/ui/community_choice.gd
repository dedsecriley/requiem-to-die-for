extends Control
## A short, optional dialogue decision. Owns a temporary simulation pause.
const T := preload("res://scripts/ui/menu_theme.gd")
signal chosen(choice: String)
var _owns_pause := false
var _previous_mouse := Input.MOUSE_MODE_VISIBLE
var _open := false
var _cancel: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = T.make_theme()
	var shade := ColorRect.new()
	shade.color = Color(0.03,0.06,0.05,0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 540
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",12)
	panel.add_child(box)
	box.add_child(T.label("A QUESTION OF TRUST",30,T.COPPER))
	box.add_child(T.label("The resident is keeping watch over a crate of café supplies. Tomás has asked you to bring it to him, but the resident is unsure who sent you.",22))
	box.add_child(T.button("Explain why Tomás sent you",finish.bind("peaceful"),24))
	box.add_child(T.button("Demand the crate without listening",finish.bind("pressure"),24))
	_cancel = T.button("Leave it for now",finish.bind("cancel"),24)
	box.add_child(_cancel)
	hide()

func open() -> bool:
	if _open or get_tree().paused:
		return false
	_open = true
	_owns_pause = true
	_previous_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_cancel.grab_focus()
	return true

func finish(choice: String) -> void:
	if not _open:
		return
	_open = false
	hide()
	if _owns_pause:
		get_tree().paused = false
	_owns_pause = false
	if not OS.has_feature("web") and DisplayServer.window_is_focused():
		Input.mouse_mode = _previous_mouse
	chosen.emit(choice)

func _input(event: InputEvent) -> void:
	if _open and (event.is_action_pressed("pause_menu") or event.is_action_pressed("ui_cancel")):
		finish("cancel")
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if _owns_pause:
		get_tree().paused = false
