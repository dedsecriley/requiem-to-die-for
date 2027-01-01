extends RefCounted
## Shared 1976 publication-inspired menu palette and focus styles.
const INK := Color("#161e1e")
const PANEL := Color("#202b2a")
const IVORY := Color("#e7d9b6")
const COPPER := Color("#b78353")
const MUTED := Color("#a8b7ad")
const GREEN := Color("#78988a")
const FONT := preload("res://assets/ui/fonts/BarlowCondensed_400Regular.ttf")
const BOLD_FONT := preload("res://assets/ui/fonts/BarlowCondensed_700Bold.ttf")
const WORDMARK := preload("res://assets/ui/identity/requiem_wordmark.svg")

static func style(fill: Color, edge: Color = Color.TRANSPARENT, accent := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1 if edge.a > 0.0 else 0)
	if accent:
		s.border_width_left = 4
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		s.set_content_margin(side, 13)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		s.set_content_margin(side, 7)
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 22
	t.set_color("font_color","Label",IVORY)
	for kind in ["Button","CheckButton","CheckBox","OptionButton"]:
		t.set_color("font_color",kind,IVORY)
		t.set_color("font_hover_color",kind,IVORY.lightened(0.15))
		t.set_color("font_focus_color",kind,IVORY.lightened(0.12))
		t.set_color("font_disabled_color",kind,MUTED.darkened(0.35))
	t.set_stylebox("normal","Button",style(Color(0.07,0.12,0.12,0.05)))
	t.set_stylebox("hover","Button",style(Color(0.27,0.27,0.20,0.65),COPPER,true))
	t.set_stylebox("pressed","Button",style(Color(0.32,0.29,0.20,0.88),COPPER,true))
	t.set_stylebox("focus","Button",style(Color.TRANSPARENT,COPPER,true))
	t.set_stylebox("disabled","Button",style(Color.TRANSPARENT))
	t.set_stylebox("panel","PanelContainer",style(Color("#202b2a"),Color("#52615a")))
	t.set_font("font","Button",BOLD_FONT)
	return t

static func label(caption: String, px := 23, tint := IVORY) -> Label:
	var l := Label.new()
	l.text = caption
	l.modulate = tint
	l.add_theme_font_size_override("font_size",px)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func button(caption: String, action: Callable, size_px := 25) -> Button:
	var b := Button.new()
	b.text = caption
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size",size_px)
	b.custom_minimum_size.y = 40
	b.pressed.connect(action)
	return b

static func wordmark() -> TextureRect:
	var t := TextureRect.new()
	t.texture = WORDMARK
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func focus_first(parent: Node) -> void:
	for child in parent.get_children():
		if child is Button and child.visible and not child.disabled:
			child.grab_focus()
			return
