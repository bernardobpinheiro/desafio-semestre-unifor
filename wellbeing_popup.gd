extends CanvasLayer
class_name WellbeingPopup

signal go_to_nami
signal breathe

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona com o jogo pausado

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(Color("#f6f4ee"), 14, 22))
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.offset_left = -400
	panel.offset_right = -24
	panel.offset_top = -80
	panel.offset_bottom = 80
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var title := Label.new()
	title.text = "Ei, tá tudo bem?"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#1c2340"))
	v.add_child(title)

	var body := Label.new()
	body.text = "O jogo está pausado. Respire ou vá ao NAMI."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD
	body.add_theme_color_override("font_color", Color("#444a66"))
	v.add_child(body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	var b1 := Button.new()
	b1.text = "Ir ao NAMI"
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.style_button(b1, Color("#2a9d8f"), Color("#34b8a8"))
	b1.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b1.pressed.connect(func(): _close(); go_to_nami.emit())
	row.add_child(b1)

	var b2 := Button.new()
	b2.text = "Respirar agora"
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.style_button(b2, Color("#1f2540"), Color("#34407a"))
	b2.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b2.pressed.connect(func(): _close(); breathe.emit())
	row.add_child(b2)

	hide()

func open() -> void:
	get_tree().paused = true
	Som.efeito("notificacao")
	show()

func _close() -> void:
	get_tree().paused = false
	hide()
