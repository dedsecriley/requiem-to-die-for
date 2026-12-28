extends RefCounted
## Completion actions always target the chapter that just finished.

var panel: PanelContainer
var title: Label
var description: Label
var next: Button
var next_chapter: String


func bind(modal: PanelContainer, advance: Callable, prologue: Callable, epilogue: Callable, home: Callable) -> void:
	panel = modal
	var box := panel.get_node("Margin/Box")
	title = box.get_child(0)
	description = Label.new()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(description)
	next = _button(box, "", func() -> void: advance.call(next_chapter))
	_button(box, "Replay Prologue", prologue)
	_button(box, "Replay Epilogue", epilogue)
	_button(box, "Return to Home Screen", home)


func _button(box: Node, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(panel.hide)
	button.pressed.connect(action)
	box.add_child(button)
	return button


func show_result(id: String, next_id: String) -> void:
	var chapter := MissionManager.definition(id)
	var following := MissionManager.definition(next_id)
	title.text = "MISSION %02d COMPLETE — %s" % [int(chapter.number), str(chapter.title).to_upper()]
	description.text = "Next chapter — " + str(following.get("title", "Credits"))
	next_chapter = next_id
	next.visible = following.has("runtime")
	next.text = "Play " + str(following.get("title", ""))
	panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
