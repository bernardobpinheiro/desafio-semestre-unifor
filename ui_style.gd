class_name UIStyle

static func box(bg: Color, radius := 12, pad := 16, border := Color.TRANSPARENT, border_w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.border_color = border
	s.set_border_width_all(border_w)
	return s

static func style_button(b: Button, normal: Color, hover: Color, text_color := Color.WHITE) -> void:
	b.add_theme_stylebox_override("normal", box(normal, 8, 12))
	b.add_theme_stylebox_override("hover", box(hover, 8, 12))
	b.add_theme_stylebox_override("pressed", box(hover, 8, 12))
	b.add_theme_stylebox_override("hover_pressed", box(hover, 8, 12))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_color_override("font_hover_pressed_color", text_color)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
