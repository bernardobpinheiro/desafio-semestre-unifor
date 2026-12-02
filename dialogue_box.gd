extends CanvasLayer
class_name DialogueBox

signal line_finished
signal typing_started(speaker: String)
signal typing_ended

var panel: PanelContainer
var name_tag: PanelContainer
var name_label: Label
var text_label: RichTextLabel
var arrow: Label
var tween: Tween
var typing := false
var waiting := false

func _ready() -> void:
	layer = 10

	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE   # clicar na caixa também avança a fala
	panel.add_theme_stylebox_override("panel", UIStyle.box(Color("#1f2540"), 14, 20))
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = -130
	panel.offset_bottom = -20
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)

	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE   # o clique no texto passa para a caixa e avança a fala
	text_label.add_theme_font_size_override("normal_font_size", 18)
	text_label.add_theme_font_size_override("italics_font_size", 18)
	text_label.add_theme_color_override("default_color", Color("#e8ecff"))
	panel.add_child(text_label)

	arrow = Label.new()
	arrow.text = "▼"
	arrow.visible = false
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.add_theme_color_override("font_color", Color("#aab3e0"))
	add_child(arrow)
	arrow.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	arrow.position += Vector2(-50, -50)

	name_tag = PanelContainer.new()
	name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_tag.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	name_tag.offset_left = 40
	name_tag.offset_top = -154
	name_tag.offset_bottom = -126
	name_tag.grow_horizontal = Control.GROW_DIRECTION_END
	add_child(name_tag)

	name_label = Label.new()
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	name_tag.add_child(name_label)

	hide()

# Uso: await dialogue.say("Rafa", "Tu é calouro(a), né?...", Color("#2a9d8f"))
# A caixa continua visível entre as falas; chame close() para escondê-la.
func say(speaker: String, text: String, tag_color := Color("#2a9d8f"), italic := false) -> void:
	name_tag.add_theme_stylebox_override("panel", UIStyle.box(tag_color, 6, 8))
	name_label.text = speaker
	text_label.text = ("[i]%s[/i]" % text) if italic else text
	text_label.visible_ratio = 0.0
	arrow.visible = false
	show()

	typing = true
	waiting = true
	typing_started.emit(speaker)
	tween = create_tween()
	tween.tween_property(text_label, "visible_ratio", 1.0, max(text.length() * 0.025, 0.1))
	tween.finished.connect(_on_typing_done)

	await line_finished

func close() -> void:
	hide()
	typing = false
	waiting = false

func _on_typing_done() -> void:
	typing = false
	arrow.visible = true
	typing_ended.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not waiting:
		return
	var pressed := event.is_action_pressed("ui_accept")
	var mb := event as InputEventMouseButton
	if mb != null:
		pressed = pressed or mb.pressed
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if typing:                      # 1º clique: completa o texto
		tween.kill()
		text_label.visible_ratio = 1.0
		typing = false
		arrow.visible = true
		typing_ended.emit()
	else:                           # 2º clique: próxima fala
		waiting = false
		line_finished.emit()
