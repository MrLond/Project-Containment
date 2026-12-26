extends Control

const ICE := Color("e4e2d5")
const RED := Color("ff8977")
const GOLD := Color("dbbd80")
const INK := Color("17242b")

func surface(color: Color, edge = Color("35464c")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(1)
	style.set_border_width_all(1)
	style.border_color = edge
	style.content_margin_left = 9
	style.content_margin_right = 9
	return style

func place(node: Control, rect: Rect2):
	node.position = rect.position
	node.size = rect.size

func bar(parent, rect: Rect2) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",surface(INK))
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",3)
	panel.add_child(row)
	place(panel,rect)
	return row

func label(parent, caption: String, tint = Color.WHITE, font_size = 17, fill = false) -> Label:
	var node := Label.new()
	node.text = tr(caption)
	node.add_theme_font_size_override("font_size",font_size)
	node.modulate = tint
	if fill:
		node.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(node)
	return node

func button(parent, caption: String, action: Callable, accent = ICE, fill = true) -> Button:
	var btn := Button.new()
	btn.text = tr(caption)
	btn.custom_minimum_size = Vector2(54,52) if touch_ui() else Vector2(52,52)
	btn.add_theme_font_size_override("font_size",16 if touch_ui() else 15)
	btn.add_theme_color_override("font_color",accent)
	btn.add_theme_color_override("font_hover_color",Color("fff9e6"))
	for state in ["normal","hover","pressed","disabled"]:
		btn.add_theme_stylebox_override(state,surface(Color("24343c") if state in ["normal","disabled"] else Color("3a525b")))
	btn.focus_mode = FOCUS_NONE
	if fill:
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn

func touch_ui():
	return OS.has_feature("mobile") or "--touch-ui" in OS.get_cmdline_user_args()

func safe_rect() -> Rect2:
	var rect := Rect2(Vector2.ZERO,size)
	if OS.has_feature("mobile"):
		var area := Rect2(DisplayServer.get_display_safe_area())
		if area.has_area():
			rect = rect.intersection(get_viewport().get_screen_transform().affine_inverse()*area)
	return rect.grow(-4)
